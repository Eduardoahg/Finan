package com.finanapp.finan_app

import android.app.Activity
import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import java.io.ByteArrayOutputStream

/**
 * Receives text and images shared from other apps. It has no UI: it keeps
 * what was shared in [SharedHolder], brings [MainActivity] to the front (the
 * one already running, never a second copy) and closes. An image is read
 * here, while this activity still holds the sender's read grant, so nothing
 * depends on handing the grant on. Nothing is logged.
 */
class ShareReceiverActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val received = intent
        val type = received?.type
        if (received?.action == Intent.ACTION_SEND && type != null && type.startsWith("image/")) {
            val uri = try {
                streamOf(received)
            } catch (e: Exception) {
                null
            }
            val app = applicationContext
            val main = Handler(Looper.getMainLooper())
            try {
                Thread {
                    val image = readImage(app, uri)
                    main.post {
                        SharedHolder.putImage(image)
                        openMainAndFinish()
                    }
                }.start()
            } catch (e: Throwable) {
                SharedHolder.putImage(SharedHolder.SharedImage(null, "unreadable"))
                openMainAndFinish()
            }
            return
        }
        try {
            keepText(received)
        } catch (e: Exception) {
            // A malformed share is ignored; the app still opens.
        }
        openMainAndFinish()
    }

    /** Opens MainActivity (no grant flags: nothing to hand on) and closes. */
    private fun openMainAndFinish() {
        val open = Intent(this, MainActivity::class.java).addFlags(
            Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP,
        )
        try {
            startActivity(open)
        } catch (e: Exception) {
            // Nothing else to do: the share stays pending for the next start.
        }
        finish()
    }

    private fun keepText(received: Intent?) {
        if (received?.action != Intent.ACTION_SEND || received.type != "text/plain") return
        val subject = received.getCharSequenceExtra(Intent.EXTRA_SUBJECT)?.toString()?.trim()
        val body = received.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()?.trim()
        val text = listOfNotNull(subject, body).filter { it.isNotEmpty() }.joinToString("\n")
        if (text.isEmpty()) return
        SharedHolder.putText(text.take(MAX_TEXT_CHARS))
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

        /** Bytes behind [uri] (at most 10 MB), or why they can't be used. Off the main thread. */
        fun readImage(context: Context, uri: Uri?): SharedHolder.SharedImage =
            try {
                // Only content Uris: a file Uri could point inside Finan's own storage.
                if (uri == null || uri.scheme != ContentResolver.SCHEME_CONTENT) {
                    throw OcrFailure("unreadable")
                }
                SharedHolder.SharedImage(readBounded(context, uri), null)
            } catch (e: OcrFailure) {
                SharedHolder.SharedImage(null, e.code)
            } catch (e: Exception) {
                SharedHolder.SharedImage(null, "unreadable")
            } catch (e: OutOfMemoryError) {
                SharedHolder.SharedImage(null, "unreadable")
            }

        /**
         * Refuses more than 10 MB: by the size the provider reports, and again
         * while reading. A Uri that can't be opened is `unreadable`.
         */
        fun readBounded(context: Context, uri: Uri): ByteArray {
            val resolver = context.contentResolver
            try {
                val size = resolver.query(uri, arrayOf(OpenableColumns.SIZE), null, null, null)?.use {
                    if (it.moveToFirst() && !it.isNull(0)) it.getLong(0) else null
                }
                if (size != null && size > ImageOcr.MAX_BYTES) throw OcrFailure("tooLarge")
            } catch (e: OcrFailure) {
                throw e
            } catch (e: SecurityException) {
                throw OcrFailure("unreadable")
            } catch (e: Exception) {
                // Some providers don't answer queries; the bounded read below still decides.
            }
            val input = resolver.openInputStream(uri) ?: throw OcrFailure("unreadable")
            input.use { stream ->
                val out = ByteArrayOutputStream()
                val buffer = ByteArray(64 * 1024)
                while (true) {
                    val n = stream.read(buffer)
                    if (n < 0) break
                    out.write(buffer, 0, n)
                    if (out.size() > ImageOcr.MAX_BYTES) throw OcrFailure("tooLarge")
                }
                return out.toByteArray()
            }
        }
    }
}
