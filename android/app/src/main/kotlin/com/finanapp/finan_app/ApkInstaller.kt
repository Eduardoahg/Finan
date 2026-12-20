package com.finanapp.finan_app

import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageInstaller
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID
import kotlin.concurrent.thread

/**
 * Installs a downloaded update over this app (channel `finan/update`).
 *
 * The session only accepts this same package, and Android requires the same
 * signature, so no other app can come in this way. The user always confirms.
 */
class ApkInstaller(private val activity: Activity, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "finan/update")
    private val main = Handler(Looper.getMainLooper())
    private var pending: MethodChannel.Result? = null
    private var receiver: BroadcastReceiver? = null

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        unregister()
        pending = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "canInstall" -> result.success(canInstall())
            "openPermissionSettings" -> {
                openPermissionSettings()
                result.success(null)
            }
            "install" -> install(call.arguments as String, result)
            else -> result.notImplemented()
        }
    }

    private fun canInstall(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            activity.packageManager.canRequestPackageInstalls()

    private fun openPermissionSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val app = Uri.parse("package:${activity.packageName}")
        activity.startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, app))
    }

    private fun install(path: String, result: MethodChannel.Result) {
        if (pending != null) {
            result.error("busy", null, null)
            return
        }
        pending = result
        thread {
            try {
                val sessionId = write(File(path))
                main.post { if (pending != null) commit(sessionId) }
            } catch (e: Exception) {
                main.post { finish { it.error("failed", null, null) } }
            }
        }
    }

    /** Copies the file into a new install session (slow: not on the main thread). */
    private fun write(file: File): Int {
        val installer = activity.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(activity.packageName)
        params.setSize(file.length())
        val sessionId = installer.createSession(params)
        try {
            installer.openSession(sessionId).use { session ->
                session.openWrite("finan", 0, file.length()).use { out ->
                    file.inputStream().use { it.copyTo(out) }
                    session.fsync(out)
                }
            }
        } catch (e: Exception) {
            installer.abandonSession(sessionId)
            throw e
        }
        return sessionId
    }

    private fun commit(sessionId: Int) {
        try {
            // Before Android 13 any app can send to this receiver: the name
            // is random so that only the system, which gets it here, knows it.
            val action = "${activity.packageName}.UPDATE_STATUS.${UUID.randomUUID()}"
            register(action)
            var flags = PendingIntent.FLAG_UPDATE_CURRENT
            // The system adds the outcome to the intent.
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) flags = flags or PendingIntent.FLAG_MUTABLE
            val status = PendingIntent.getBroadcast(
                activity,
                sessionId,
                Intent(action).setPackage(activity.packageName),
                flags,
            )
            activity.packageManager.packageInstaller.openSession(sessionId).use {
                it.commit(status.intentSender)
            }
        } catch (e: Exception) {
            finish { it.error("failed", null, null) }
        }
    }

    private fun register(action: String) {
        val created = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) = onStatus(intent)
        }
        val filter = IntentFilter(action)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            activity.registerReceiver(created, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            activity.registerReceiver(created, filter)
        }
        receiver = created
    }

    private fun unregister() {
        receiver?.let { activity.unregisterReceiver(it) }
        receiver = null
    }

    private fun onStatus(intent: Intent) {
        when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                @Suppress("DEPRECATION")
                val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
                if (confirm == null) {
                    finish { it.error("failed", null, null) }
                } else {
                    activity.startActivity(confirm)
                }
            }
            PackageInstaller.STATUS_SUCCESS -> finish { it.success(true) }
            PackageInstaller.STATUS_FAILURE_ABORTED -> finish { it.success(false) }
            PackageInstaller.STATUS_FAILURE_CONFLICT,
            PackageInstaller.STATUS_FAILURE_INCOMPATIBLE,
            PackageInstaller.STATUS_FAILURE_INVALID,
            PackageInstaller.STATUS_FAILURE_BLOCKED,
            -> finish { it.error("rejected", null, null) }
            else -> finish { it.error("failed", null, null) }
        }
    }

    private fun finish(answer: (MethodChannel.Result) -> Unit) {
        unregister()
        val result = pending ?: return
        pending = null
        answer(result)
    }
}
