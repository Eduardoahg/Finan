package com.finanapp.finan_app

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Handler
import android.os.Looper
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/** A read that failed for a reason Dart shows: [code] is the PlatformException code. */
class OcrFailure(val code: String) : Exception()

/**
 * Reads the text of an image on the device with ML Kit (bundled Latin model,
 * works offline). Call from a background thread. Neither the image nor the
 * text is stored or logged.
 */
object ImageOcr {
    const val MAX_BYTES = 10 * 1024 * 1024
    private const val MAX_SIDE_PX = 2000

    fun read(bytes: ByteArray): String {
        if (bytes.isEmpty()) throw OcrFailure("unreadable")
        if (bytes.size > MAX_BYTES) throw OcrFailure("tooLarge")
        val bitmap = decode(bytes) ?: throw OcrFailure("unreadable")
        try {
            val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
            try {
                val found = Tasks.await(recognizer.process(InputImage.fromBitmap(bitmap, 0)))
                val text = found.text
                if (text.isBlank()) throw OcrFailure("noText")
                return text
            } finally {
                recognizer.close()
            }
        } finally {
            bitmap.recycle()
        }
    }

    /** Decodes [bytes], shrunk by powers of two until the longer side is at most 2 000 px. */
    private fun decode(bytes: ByteArray): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
        val longer = maxOf(bounds.outWidth, bounds.outHeight)
        if (longer <= 0) return null
        var sample = 1
        while (longer / sample > MAX_SIDE_PX) sample *= 2
        val options = BitmapFactory.Options().apply { inSampleSize = sample }
        return BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
    }
}

/**
 * Runs [work] on [io] and answers on the main thread: the text, or the
 * [OcrFailure] code; anything else (including running out of memory) is
 * `unreadable`. Error messages stay empty: they could carry content.
 */
internal fun answerOcr(io: ExecutorService, main: Handler, result: MethodChannel.Result, work: () -> String) {
    try {
        io.execute {
            val code: String?
            var text: String? = null
            code = try {
                text = work()
                null
            } catch (e: OcrFailure) {
                e.code
            } catch (e: Exception) {
                "unreadable"
            } catch (e: OutOfMemoryError) {
                "unreadable"
            }
            main.post {
                if (code == null) result.success(text) else result.error(code, null, null)
            }
        }
    } catch (e: Exception) {
        result.error("unreadable", null, null)
    }
}

/** Channel `finan/ocr`: `readImage(bytes)` returns the text of a screenshot. */
class OcrChannel(messenger: BinaryMessenger) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "finan/ocr")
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
            "readImage" -> {
                val bytes = call.arguments as? ByteArray
                if (bytes == null) {
                    result.error("unreadable", null, null)
                } else {
                    answerOcr(io, main, result) { ImageOcr.read(bytes) }
                }
            }
            else -> result.notImplemented()
        }
    }
}
