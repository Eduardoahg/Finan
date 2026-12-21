package com.finanapp.finan_app

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.text.Collator
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Channel `finan/notifications`: access status, the apps to listen to, and
 * the queue the listener fills. Slow work runs off the main thread and every
 * answer is sent back on it. Nothing about the notifications is logged.
 */
class NotificationsChannel(context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {
    private val context = context.applicationContext
    private val channel = MethodChannel(messenger, "finan/notifications")
    private val main = Handler(Looper.getMainLooper())
    private val io: ExecutorService = Executors.newSingleThreadExecutor()

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        io.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status" -> result.success(status())
            "openAccessSettings" -> openAccessSettings(result)
            "openAppInfo" -> openAppInfo(result)
            "listLaunchableApps" -> background(result) { listLaunchableApps() }
            "setConfig" -> setConfig(call, result)
            "drain" -> background(result) { NotificationQueue.read(context).map { it.toMap() } }
            "ack" -> {
                val ids = (call.arguments as? List<*>)?.filterIsInstance<String>()?.toSet()
                if (ids == null) {
                    result.error("bad_args", null, null)
                } else {
                    background(result) { NotificationQueue.remove(context, ids) }
                }
            }
            "clear" -> background(result) { NotificationQueue.clear(context) }
            else -> result.notImplemented()
        }
    }

    /** Runs [work] on the IO thread and answers on the main thread. */
    private fun background(result: MethodChannel.Result, work: () -> Any?) {
        try {
            io.execute {
                val answer = try {
                    Result.success(work())
                } catch (e: Exception) {
                    Result.failure(e)
                }
                main.post {
                    answer.fold(
                        // Unit (from side-effect-only work) is not a codec type: send null.
                        onSuccess = { result.success(if (it is Unit) null else it) },
                        // No message: it could carry queue content.
                        onFailure = { result.error("failed", null, null) },
                    )
                }
            }
        } catch (e: Exception) {
            result.error("failed", null, null)
        }
    }

    private fun prefs() = context.getSharedPreferences(NotificationCaptureService.PREFS, Context.MODE_PRIVATE)

    private fun status(): Map<String, Any> {
        val prefs = prefs()
        return mapOf(
            "accessGranted" to accessGranted(),
            "enabled" to prefs.getBoolean(NotificationCaptureService.KEY_ENABLED, false),
            "packages" to prefs.getStringSet(NotificationCaptureService.KEY_PACKAGES, emptySet()).orEmpty().toList(),
        )
    }

    /** Whether the user gave Finan's listener notification access. */
    private fun accessGranted(): Boolean {
        val ours = ComponentName(context, NotificationCaptureService::class.java)
        val enabled = Settings.Secure.getString(context.contentResolver, "enabled_notification_listeners")
            ?: return false
        return enabled.split(':').any { ComponentName.unflattenFromString(it) == ours }
    }

    private fun openAccessSettings(result: MethodChannel.Result) {
        try {
            val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
            result.success(null)
        } catch (e: Exception) {
            result.error("unavailable", null, null)
        }
    }

    /** App info screen, where Android 13+ keeps «Permitir ajustes restringidos». */
    private fun openAppInfo(result: MethodChannel.Result) {
        try {
            val intent = Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", context.packageName, null),
            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
            result.success(null)
        } catch (e: Exception) {
            result.error("unavailable", null, null)
        }
    }

    private fun setConfig(call: MethodCall, result: MethodChannel.Result) {
        val enabled = call.argument<Any>("enabled")
        val packages = call.argument<Any>("packages")
        if (enabled !is Boolean || packages !is List<*>) {
            result.error("bad_args", null, null)
            return
        }
        val chosen = packages.filterIsInstance<String>().toSet()
        val saved = prefs().edit()
            .putBoolean(NotificationCaptureService.KEY_ENABLED, enabled)
            .putStringSet(NotificationCaptureService.KEY_PACKAGES, chosen)
            .commit()
        if (!saved) {
            result.error("failed", null, null)
            return
        }
        if (enabled) {
            result.success(null)
        } else {
            // Turning it off also drops whatever is still waiting.
            background(result) { NotificationQueue.clear(context) }
        }
    }

    /** Apps with a launcher icon (visible through `<queries>`), sorted by name. */
    private fun listLaunchableApps(): List<Map<String, Any?>> {
        val pm = context.packageManager
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val found = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(launcher, PackageManager.ResolveInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(launcher, 0)
        }
        val seen = mutableSetOf<String>()
        val apps = mutableListOf<Map<String, Any?>>()
        for (info in found) {
            val pkg = info.activityInfo?.packageName ?: continue
            if (pkg == context.packageName || !seen.add(pkg)) continue
            val label = info.loadLabel(pm)?.toString()?.takeIf { it.isNotBlank() } ?: pkg
            val icon = try {
                toPng(info.loadIcon(pm))
            } catch (e: Exception) {
                null
            }
            apps.add(mapOf("packageName" to pkg, "label" to label, "iconPng" to icon))
        }
        val collator = Collator.getInstance()
        return apps.sortedWith { a, b -> collator.compare(a["label"] as String, b["label"] as String) }
    }

    private fun toPng(drawable: Drawable?): ByteArray? {
        if (drawable == null) return null
        val bitmap = Bitmap.createBitmap(ICON_PX, ICON_PX, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        drawable.setBounds(0, 0, ICON_PX, ICON_PX)
        drawable.draw(canvas)
        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
        bitmap.recycle()
        return out.toByteArray()
    }

    private companion object {
        const val ICON_PX = 96
    }
}
