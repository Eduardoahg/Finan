package com.finanapp.finan_app

import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Channel `finan/share`: hands Dart what [ShareReceiverActivity] kept and
 * reads shared images. Native calls `onShared` (no arguments) when something
 * new arrives. Nothing shared is logged.
 */
class ShareChannel(context: Context, messenger: BinaryMessenger) : MethodChannel.MethodCallHandler {
    private val context = context.applicationContext
    private val channel = MethodChannel(messenger, "finan/share")
    private val main = Handler(Looper.getMainLooper())
    private val io: ExecutorService = Executors.newSingleThreadExecutor()

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        io.shutdown()
    }

    /** Tells Dart to call `takePending`. */
    fun notifyShared() {
        channel.invokeMethod("onShared", null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "takePending" -> result.success(
                when (val pending = SharedHolder.take()) {
                    is SharedHolder.Pending.Text -> mapOf("type" to "text", "text" to pending.text)
                    SharedHolder.Pending.Image -> mapOf("type" to "image")
                    null -> null
                },
            )
            "readSharedImage" -> {
                val ref = SharedHolder.currentImage()
                if (ref == null) {
                    result.error("unreadable", null, null)
                } else {
                    answerOcr(io, main, result) {
                        try {
                            ImageOcr.read(readBounded(ref.uri))
                        } finally {
                            SharedHolder.dropImage(ref)
                        }
                    }
                }
            }
            "clear" -> {
                SharedHolder.clear()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /**
     * The bytes behind [uri], refusing more than 10 MB: by the size the
     * provider reports, and again while reading. A Uri that can no longer be
     * opened (permission gone, process restarted) is `unreadable`.
     */
    private fun readBounded(uri: Uri): ByteArray {
        val resolver = context.contentResolver
        try {
            val size = resolver.query(uri, arrayOf(OpenableColumns.SIZE), null, null, null)?.use {
                if (it.moveToFirst() && !it.isNull(0)) it.getLong(0) else null
            }
            if (size != null && size > ImageOcr.MAX_BYTES) throw OcrFailure("tooLarge")
        } catch (e: OcrFailure) {
            throw e
        } catch (e: Exception) {
            // Some providers don't answer queries; the bounded read below still decides.
            if (e is SecurityException) throw OcrFailure("unreadable")
        }
        val input = try {
            resolver.openInputStream(uri)
        } catch (e: Exception) {
            throw OcrFailure("unreadable")
        } ?: throw OcrFailure("unreadable")
        input.use { stream ->
            val out = ByteArrayOutputStream()
            val buffer = ByteArray(64 * 1024)
            while (true) {
                val n = try {
                    stream.read(buffer)
                } catch (e: Exception) {
                    throw OcrFailure("unreadable")
                }
                if (n < 0) break
                out.write(buffer, 0, n)
                if (out.size() > ImageOcr.MAX_BYTES) throw OcrFailure("tooLarge")
            }
            return out.toByteArray()
        }
    }
}
