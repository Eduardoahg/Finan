package com.finanapp.finan_app

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.os.Build
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Copies notifications from the apps the user chose into [NotificationQueue].
 *
 * The text is untrusted: verification codes are dropped and long numbers
 * masked before anything is written. Nothing about a notification is logged.
 */
class NotificationCaptureService : NotificationListenerService() {
    private val io: ExecutorService = Executors.newSingleThreadExecutor()

    override fun onDestroy() {
        // Pending writes still finish; no new ones are taken.
        io.shutdown()
        super.onDestroy()
    }

    override fun onListenerDisconnected() {
        // Android can unbind the listener (memory pressure, app update) and
        // does not always bind it again by itself.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            try {
                requestRebind(ComponentName(this, NotificationCaptureService::class.java))
            } catch (e: Exception) {
                // Nothing to do; no log, keep the service quiet.
            }
        }
        super.onListenerDisconnected()
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (!prefs.getBoolean(KEY_ENABLED, false)) return
        val pkg = sbn.packageName ?: return
        if (pkg == packageName) return
        if (pkg !in prefs.getStringSet(KEY_PACKAGES, emptySet()).orEmpty()) return
        val notification = sbn.notification ?: return
        val skipFlags = Notification.FLAG_ONGOING_EVENT or Notification.FLAG_GROUP_SUMMARY
        if (notification.flags and skipFlags != 0) return

        val raw = joinText(notification) ?: return
        // Check the whole joined text (bounded by clip) before the 2 000 cut,
        // so an OTP word late in a long text is not lost.
        if (NotificationFilter.isVerificationCode(raw)) return
        val text = NotificationFilter.prepare(raw)

        val entry = QueueEntry.create(
            packageName = pkg,
            appLabel = appLabel(pkg),
            postedAtMs = sbn.postTime,
            notificationKey = sbn.key ?: "",
            text = text,
        )
        try {
            io.execute {
                try {
                    // Same lock as the queue: if the user turned capture off
                    // meanwhile, the clear that follows can't miss this entry.
                    synchronized(NotificationQueue) {
                        if (prefs.getBoolean(KEY_ENABLED, false)) NotificationQueue.append(this, entry)
                    }
                } catch (e: Exception) {
                    // Dropped on purpose: no log, it could reveal the content.
                }
            }
        } catch (e: Exception) {
            // Executor already shut down: the service is going away.
        }
    }

    /** Title, text and big text joined with new lines; null when empty. */
    private fun joinText(notification: Notification): String? {
        val extras = notification.extras ?: return null
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.let(::clip)
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.let(::clip)
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.let(::clip)
        val parts = mutableListOf<String>()
        if (!title.isNullOrEmpty()) parts.add(title)
        if (!bigText.isNullOrEmpty()) {
            // The big text usually repeats the short one: keep it once.
            if (!text.isNullOrEmpty() && !bigText.contains(text)) parts.add(text)
            parts.add(bigText)
        } else if (!text.isNullOrEmpty()) {
            parts.add(text)
        }
        return if (parts.isEmpty()) null else parts.joinToString("\n")
    }

    // Bounds the work on huge untrusted text; prepare() cuts to 2 000 anyway.
    private fun clip(value: CharSequence): String =
        value.subSequence(0, minOf(value.length, NotificationFilter.MAX_CHARS)).toString().trim()

    /** Visible app name, or the package when Android does not let us see it. */
    private fun appLabel(pkg: String): String = try {
        packageManager.getApplicationLabel(packageManager.getApplicationInfo(pkg, 0)).toString().ifBlank { pkg }
    } catch (e: Exception) {
        pkg
    }

    companion object {
        const val PREFS = "finan_notifications"
        const val KEY_ENABLED = "enabled"
        const val KEY_PACKAGES = "packages"
    }
}
