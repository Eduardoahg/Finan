package com.finanapp.finan_app

import android.app.Activity
import android.content.ClipData
import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle

/**
 * Receives text and images shared from other apps. It has no UI: it keeps
 * what was shared in [SharedHolder], brings [MainActivity] to the front (the
 * one already running, never a second copy) and closes. Nothing is logged.
 */
class ShareReceiverActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val open = Intent(this, MainActivity::class.java).addFlags(
            Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP,
        )
        try {
            keep(intent, open)
        } catch (e: Exception) {
            // A malformed share is ignored; the app still opens.
        }
        try {
            startActivity(open)
        } catch (e: Exception) {
            // Nothing else to do: the share stays pending for the next start.
        }
        finish()
    }

    private fun keep(received: Intent?, open: Intent) {
        if (received?.action != Intent.ACTION_SEND) return
        val type = received.type ?: return
        when {
            type.startsWith("image/") -> {
                val uri = streamOf(received) ?: return
                // Only content Uris: a file Uri could point inside Finan's own storage.
                if (uri.scheme != ContentResolver.SCHEME_CONTENT) return
                SharedHolder.putImage(uri)
                // Hand the read grant on to MainActivity, which outlives this one.
                open.clipData = ClipData.newRawUri("", uri)
                open.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            type == "text/plain" -> {
                val subject = received.getCharSequenceExtra(Intent.EXTRA_SUBJECT)?.toString()?.trim()
                val body = received.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()?.trim()
                val text = listOfNotNull(subject, body).filter { it.isNotEmpty() }.joinToString("\n")
                if (text.isEmpty()) return
                SharedHolder.putText(text.take(MAX_TEXT_CHARS))
            }
        }
    }

    private fun streamOf(received: Intent): Uri? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            received.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            received.getParcelableExtra(Intent.EXTRA_STREAM) as? Uri
        }

    private companion object {
        // Same cut as AlertReaders.maxInputChars in Dart.
        const val MAX_TEXT_CHARS = 10_000
    }
}
