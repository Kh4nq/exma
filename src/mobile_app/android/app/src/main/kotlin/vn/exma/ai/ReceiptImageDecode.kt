package vn.exma.ai

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import androidx.exifinterface.media.ExifInterface
import java.io.File
import java.io.IOException

internal const val RECEIPT_INPUT_PIXELS = 6_000_000L
internal const val RECEIPT_INPUT_SIDE = 6000

/** The caller owns the returned upright bitmap. The source file is never rewritten. */
internal fun decodeUprightReceipt(file: File): Bitmap {
    val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
    BitmapFactory.decodeFile(file.absolutePath, bounds)
    val width = bounds.outWidth.toLong()
    val height = bounds.outHeight.toLong()
    if (width <= 0 || height <= 0) throw IOException("Image bounds are unreadable")
    var sample = 1
    fun sampled(side: Long) = (side + sample - 1) / sample
    while (
        sampled(width) * sampled(height) > RECEIPT_INPUT_PIXELS ||
        maxOf(sampled(width), sampled(height)) > RECEIPT_INPUT_SIDE
    ) sample *= 2

    val exif = try {
        ExifInterface(file.absolutePath)
    } catch (_: IOException) {
        null // Some formats have no EXIF container.
    }
    val bitmap = BitmapFactory.decodeFile(
        file.absolutePath,
        BitmapFactory.Options().apply {
            inSampleSize = sample
            inPreferredConfig = Bitmap.Config.ARGB_8888
        },
    ) ?: throw IOException("Cannot decode image")
    val rotation = exif?.rotationDegrees ?: 0
    val flip = exif?.isFlipped == true
    if (!flip && rotation == 0) return bitmap

    try {
        val matrix = Matrix().apply {
            if (flip) setScale(-1f, 1f)
            postRotate(rotation.toFloat())
        }
        val upright = Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
        if (upright !== bitmap) bitmap.recycle()
        return upright
    } catch (error: Throwable) {
        bitmap.recycle()
        throw error
    }
}
