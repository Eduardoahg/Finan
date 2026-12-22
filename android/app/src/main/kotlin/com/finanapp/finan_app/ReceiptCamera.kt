package com.finanapp.finan_app

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.graphics.Bitmap
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import kotlin.concurrent.thread

/** Its own class, so it never clashes with the provider of a plugin. */
class ReceiptPhotoProvider : FileProvider(R.xml.receipt_photo_paths)

/**
 * Channel `finan/camera`: `takePhoto()` opens the camera app and returns the
 * photo as an upright JPEG, or null when the user cancels. It needs no CAMERA
 * permission: the camera app takes the picture. The photo waits in the private
 * cache only until it is read, and is never logged.
 */
class ReceiptCamera(private val activity: Activity, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "finan/camera")
    private val main = Handler(Looper.getMainLooper())
    private val folder = File(activity.cacheDir, "receipt_photo")
    private var pending: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler(this)
        // Left over when Android closed Finan behind the camera.
        clear()
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        pending = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "takePhoto") takePhoto(result) else result.notImplemented()
    }

    private fun takePhoto(result: MethodChannel.Result) {
        if (pending != null) {
            result.error("busy", null, null)
            return
        }
        try {
            clear()
            folder.mkdirs()
            val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.receipt_photo", photo())
            val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
                .putExtra(MediaStore.EXTRA_OUTPUT, uri)
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            intent.clipData = ClipData.newRawUri(null, uri)
            pending = result
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, REQUEST_CODE)
        } catch (e: ActivityNotFoundException) {
            pending = null
            result.error("noCamera", null, null)
        } catch (e: Exception) {
            pending = null
            result.error("failed", null, null)
        }
    }

    /** True when the result was for this camera. */
    fun onActivityResult(requestCode: Int, resultCode: Int): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val result = pending
        if (result == null || resultCode != Activity.RESULT_OK) {
            pending = null
            clear()
            result?.success(null)
            return true
        }
        // `pending` stays until the photo is read, so a second one can't replace it.
        thread {
            val jpeg = try {
                readPhoto()
            } catch (e: Exception) {
                null
            } catch (e: OutOfMemoryError) {
                null
            }
            clear()
            main.post {
                if (pending === result) {
                    pending = null
                    if (jpeg == null) result.error("failed", null, null) else result.success(jpeg)
                }
            }
        }
        return true
    }

    private fun readPhoto(): ByteArray? {
        val bitmap = UprightImage.decode { photo().inputStream() } ?: return null
        try {
            val out = ByteArrayOutputStream()
            return if (bitmap.compress(Bitmap.CompressFormat.JPEG, JPEG_QUALITY, out)) out.toByteArray() else null
        } finally {
            bitmap.recycle()
        }
    }

    private fun photo() = File(folder, "photo.jpg")

    private fun clear() {
        folder.deleteRecursively()
    }

    private companion object {
        const val REQUEST_CODE = 0x4652
        const val JPEG_QUALITY = 92
    }
}
