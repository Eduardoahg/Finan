package com.finanapp.finan_app

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Channel `finan/share`: hands Dart what [ShareReceiverActivity] kept and
 * reads shared images (their bytes are already in memory):
 * `readSharedImage` returns their lines with their position.
 * Native calls `onShared` (no arguments) when something new arrives.
 * Nothing shared is logged.
 */
class ShareChannel(messenger: BinaryMessenger) : MethodChannel.MethodCallHandler {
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
                            ref.image.failure?.let { throw OcrFailure(it) }
                            ImageOcr.readLines(ref.image.bytes ?: throw OcrFailure("unreadable"))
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
}
