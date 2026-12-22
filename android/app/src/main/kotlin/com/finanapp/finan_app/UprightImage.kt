package com.finanapp.finan_app

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import java.io.InputStream

/** Decodes images the way a person sees them, at a size good for reading text. */
object UprightImage {
    private const val MAX_SIDE_PX = 2400

    /**
     * The image from [open] (called more than once), turned as its EXIF data
     * says and shrunk so the longer side is at most [MAX_SIDE_PX]. Null when
     * it is not an image Android can decode.
     */
    fun decode(open: () -> InputStream): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        open().use { BitmapFactory.decodeStream(it, null, bounds) }
        val longer = maxOf(bounds.outWidth, bounds.outHeight)
        if (longer <= 0) return null
        // Halves while it stays above the limit; the exact size comes after.
        var sample = 1
        while (longer / (sample * 2) >= MAX_SIDE_PX) sample *= 2
        val options = BitmapFactory.Options().apply { inSampleSize = sample }
        val decoded = open().use { BitmapFactory.decodeStream(it, null, options) } ?: return null

        val matrix = orientation(open)
        val decodedLonger = maxOf(decoded.width, decoded.height)
        if (decodedLonger > MAX_SIDE_PX) {
            val scale = MAX_SIDE_PX.toFloat() / decodedLonger
            matrix.postScale(scale, scale)
        }
        if (matrix.isIdentity) return decoded
        val upright = Bitmap.createBitmap(decoded, 0, 0, decoded.width, decoded.height, matrix, true)
        if (upright !== decoded) decoded.recycle()
        return upright
    }

    private fun orientation(open: () -> InputStream): Matrix {
        val matrix = Matrix()
        val value = try {
            open().use {
                ExifInterface(it).getAttributeInt(
                    ExifInterface.TAG_ORIENTATION,
                    ExifInterface.ORIENTATION_NORMAL,
                )
            }
        } catch (e: Exception) {
            // No EXIF data (most PNG files): as is.
            ExifInterface.ORIENTATION_NORMAL
        }
        when (value) {
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.postScale(-1f, 1f)
            ExifInterface.ORIENTATION_ROTATE_180 -> matrix.postRotate(180f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> matrix.postScale(1f, -1f)
            ExifInterface.ORIENTATION_TRANSPOSE -> {
                matrix.postRotate(90f)
                matrix.postScale(-1f, 1f)
            }
            ExifInterface.ORIENTATION_ROTATE_90 -> matrix.postRotate(90f)
            ExifInterface.ORIENTATION_TRANSVERSE -> {
                matrix.postRotate(270f)
                matrix.postScale(-1f, 1f)
            }
            ExifInterface.ORIENTATION_ROTATE_270 -> matrix.postRotate(270f)
        }
        return matrix
    }
}
