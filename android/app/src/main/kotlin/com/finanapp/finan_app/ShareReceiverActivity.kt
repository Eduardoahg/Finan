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
import android.os.SystemClock
import android.provider.OpenableColumns
import java.io.ByteArrayOutputStream
import java.io.Closeable
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicReference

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
            // Reserved now, on the main thread: anything shared or cleared
            // while the read runs makes this ticket stale.
            val ticket = SharedHolder.beginImage()
            val app = applicationContext
            val main = Handler(Looper.getMainLooper())
            val done = AtomicBoolean(false)
            val stream = AtomicReference<Closeable?>(null)
            // Hands over the outcome once: from the read, or from the deadline.
            fun settle(image: SharedHolder.SharedImage) {
                if (!done.compareAndSet(false, true)) return
                SharedHolder.putImage(image, ticket)
                openMainAndFinish()
            }
            val deadline = Runnable {
                if (done.get()) return@Runnable
                // A provider that never answers: give up first (the reader
                // checks this after publishing its stream), then close the
                // stream off the main thread, as closing may block too.
                settle(SharedHolder.SharedImage(null, "unreadable"))
                stream.get()?.let { open -> Thread { closeQuietly(open) }.start() }
            }
            try {
                main.postDelayed(deadline, READ_TIMEOUT_MS)
                Thread {
                    val image = readImage(app, uri, stream, done)
                    main.post {
                        main.removeCallbacks(deadline)
                        settle(image)
                    }
                }.start()
            } catch (e: Throwable) {
                main.removeCallbacks(deadline)
                settle(SharedHolder.SharedImage(null, "unreadable"))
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

        // Longest a shared image may take to read before it counts as unreadable.
        const val READ_TIMEOUT_MS = 15_000L

        fun closeQuietly(closeable: Closeable) {
            try {
                closeable.close()
            } catch (e: Exception) {
                // Already broken: nothing to do.
            }
        }

        /** Bytes behind [uri] (at most 10 MB), or why they can't be used. Off the main thread. */
        fun readImage(
            context: Context,
            uri: Uri?,
            stream: AtomicReference<Closeable?>,
            givenUp: AtomicBoolean,
        ): SharedHolder.SharedImage =
            try {
                // Only content Uris: a file Uri could point inside Finan's own storage.
                if (uri == null || uri.scheme != ContentResolver.SCHEME_CONTENT) {
                    throw OcrFailure("unreadable")
                }
                SharedHolder.SharedImage(readBounded(context, uri, stream, givenUp), null)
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
        fun readBounded(
            context: Context,
            uri: Uri,
            stream: AtomicReference<Closeable?>,
            givenUp: AtomicBoolean,
        ): ByteArray {
            val started = SystemClock.elapsedRealtime()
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
            // Lets the deadline close it if the provider stops answering.
            stream.set(input)
            if (givenUp.get()) {
                // The deadline passed while opening: nobody will close it for us.
                closeQuietly(input)
                throw OcrFailure("unreadable")
            }
            input.use { source ->
                val out = ByteArrayOutputStream()
                val buffer = ByteArray(64 * 1024)
                while (true) {
                    if (givenUp.get() || SystemClock.elapsedRealtime() - started > READ_TIMEOUT_MS) {
                        throw OcrFailure("unreadable")
                    }
                    val n = source.read(buffer)
                    if (n < 0) break
                    out.write(buffer, 0, n)
                    if (out.size() > ImageOcr.MAX_BYTES) throw OcrFailure("tooLarge")
                }
                return out.toByteArray()
            }
        }
    }
}
