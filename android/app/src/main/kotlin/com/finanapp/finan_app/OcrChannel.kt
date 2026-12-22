package com.finanapp.finan_app

import android.os.Handler
import android.os.Looper
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.Text
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayInputStream
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import kotlin.math.roundToInt
import kotlin.math.tan

/** A read that failed for a reason Dart shows: [code] is the PlatformException code. */
class OcrFailure(val code: String) : Exception()

/**
 * Reads the text of an image on the device with ML Kit (bundled Latin model,
 * works offline). Call from a background thread. Neither the image nor the
 * text is stored or logged.
 */
object ImageOcr {
    const val MAX_BYTES = 10 * 1024 * 1024

    fun read(bytes: ByteArray): String = recognize(bytes).text

    /** Every line with its box and how many pixels it goes down every 1000. */
    fun readLines(bytes: ByteArray): List<Map<String, Any>> =
        recognize(bytes).textBlocks.flatMap { it.lines }.mapNotNull { line ->
            line.boundingBox?.let {
                mapOf(
                    "text" to line.text,
                    "left" to it.left,
                    "top" to it.top,
                    "right" to it.right,
                    "bottom" to it.bottom,
                    "slope" to slopeOf(line.angle),
                )
            }
        }

    private fun slopeOf(degrees: Float): Int =
        (tan(Math.toRadians(degrees.toDouble())) * 1000).coerceIn(-1000.0, 1000.0).roundToInt()

    private fun recognize(bytes: ByteArray): Text {
        if (bytes.isEmpty()) throw OcrFailure("unreadable")
        if (bytes.size > MAX_BYTES) throw OcrFailure("tooLarge")
        val bitmap = UprightImage.decode { ByteArrayInputStream(bytes) } ?: throw OcrFailure("unreadable")
        try {
            val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
            try {
                val found = Tasks.await(recognizer.process(InputImage.fromBitmap(bitmap, 0)))
                if (found.text.isBlank()) throw OcrFailure("noText")
                return found
            } finally {
                recognizer.close()
            }
        } finally {
            bitmap.recycle()
        }
    }
}

/**
 * Runs [work] on [io] and answers on the main thread: what was read, or the
 * [OcrFailure] code; anything else (including running out of memory) is
 * `unreadable`. Error messages stay empty: they could carry content.
 */
internal fun answerOcr(io: ExecutorService, main: Handler, result: MethodChannel.Result, work: () -> Any) {
    try {
        io.execute {
            val code: String?
            var found: Any? = null
            code = try {
                found = work()
                null
            } catch (e: OcrFailure) {
                e.code
            } catch (e: Exception) {
                "unreadable"
            } catch (e: OutOfMemoryError) {
                "unreadable"
            }
            main.post {
                if (code == null) result.success(found) else result.error(code, null, null)
            }
        }
    } catch (e: Exception) {
        result.error("unreadable", null, null)
    }
}

/**
 * Channel `finan/ocr`: `readImage(bytes)` returns the text of an image and
 * `readLines(bytes)` its lines with their position.
 */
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
            "readImage", "readLines" -> {
                val bytes = call.arguments as? ByteArray
                if (bytes == null) {
                    result.error("unreadable", null, null)
                } else {
                    answerOcr(io, main, result) {
                        if (call.method == "readLines") ImageOcr.readLines(bytes) else ImageOcr.read(bytes)
                    }
                }
            }
            else -> result.notImplemented()
        }
    }
}
