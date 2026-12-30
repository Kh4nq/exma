package vn.exma.ai

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import androidx.exifinterface.media.ExifInterface
import java.io.File
import java.io.IOException
import kotlin.math.roundToInt

internal const val RECEIPT_INPUT_PIXELS = 6_000_000L
internal const val RECEIPT_INPUT_SIDE = 6000
internal const val RECEIPT_OCR_MAX_WIDTH = 1600

internal data class ReceiptDecodePlan(
    val inSampleSize: Int,
    val uprightWidth: Int,
    val uprightHeight: Int,
    val targetWidth: Int,
    val targetHeight: Int,
)

internal fun computeReceiptDecodePlan(
    rawWidth: Int,
    rawHeight: Int,
    rotationDegrees: Int,
    maxWidth: Int = RECEIPT_OCR_MAX_WIDTH,
    maxPixels: Long = RECEIPT_INPUT_PIXELS,
    maxSide: Int = RECEIPT_INPUT_SIDE,
): ReceiptDecodePlan {
    require(rawWidth > 0 && rawHeight > 0) { "Image dimensions must be positive" }
    val normalizedRotation = ((rotationDegrees % 360) + 360) % 360
    val swapsAxes = normalizedRotation == 90 || normalizedRotation == 270
    val rawUprightW = if (swapsAxes) rawHeight.toLong() else rawWidth.toLong()
    val rawUprightH = if (swapsAxes) rawWidth.toLong() else rawHeight.toLong()

    var sample = 1
    fun sampled(side: Long) = (side + sample - 1) / sample
    while (
        sampled(rawUprightW) * sampled(rawUprightH) > maxPixels ||
        maxOf(sampled(rawUprightW), sampled(rawUprightH)) > maxSide
    ) {
        sample *= 2
    }
    if (maxWidth > 0) {
        while (rawUprightW / (sample * 2L) >= maxWidth) {
            sample *= 2
        }
    }

    val decodedW = maxOf(1, (rawUprightW / sample).toInt())
    val decodedH = maxOf(1, (rawUprightH / sample).toInt())
    if (maxWidth > 0 && decodedW > maxWidth) {
        val targetH = maxOf(1, (decodedH.toDouble() * maxWidth / decodedW.toDouble()).roundToInt())
        return ReceiptDecodePlan(sample, decodedW, decodedH, maxWidth, targetH)
    }
    return ReceiptDecodePlan(sample, decodedW, decodedH, decodedW, decodedH)
}

/** The caller owns the returned upright bitmap. The source file is never rewritten. */
internal fun decodeUprightReceipt(file: File, maxWidth: Int = RECEIPT_OCR_MAX_WIDTH): Bitmap {
    val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
    BitmapFactory.decodeFile(file.absolutePath, bounds)
    if (bounds.outWidth <= 0 || bounds.outHeight <= 0) throw IOException("Image bounds are unreadable")
    val exif = try {
        ExifInterface(file.absolutePath)
    } catch (_: IOException) {
        null // Some formats have no EXIF container.
    }
    val rotation = exif?.rotationDegrees ?: 0
    val flip = exif?.isFlipped == true
    val effectiveMaxWidth = if (maxWidth > 0) maxWidth else RECEIPT_OCR_MAX_WIDTH
    val plan = computeReceiptDecodePlan(bounds.outWidth, bounds.outHeight, rotation, effectiveMaxWidth)

    val bitmap = BitmapFactory.decodeFile(
        file.absolutePath,
        BitmapFactory.Options().apply {
            inSampleSize = plan.inSampleSize
            inPreferredConfig = Bitmap.Config.ARGB_8888
        },
    ) ?: throw IOException("Cannot decode image")

    val upright = if (!flip && rotation == 0) {
        bitmap
    } else {
        try {
            val matrix = Matrix().apply {
                if (flip) setScale(-1f, 1f)
                postRotate(rotation.toFloat())
            }
            val rotated = Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
            if (rotated !== bitmap) bitmap.recycle()
            rotated
        } catch (error: Throwable) {
            bitmap.recycle()
            throw error
        }
    }

    if (upright.width <= effectiveMaxWidth) return upright
    val targetHeight = maxOf(
        1,
        (upright.height.toDouble() * effectiveMaxWidth / upright.width.toDouble()).roundToInt(),
    )
    return try {
        val scaled = Bitmap.createScaledBitmap(upright, effectiveMaxWidth, targetHeight, true)
        if (scaled !== upright) upright.recycle()
        scaled
    } catch (error: Throwable) {
        upright.recycle()
        throw error
    }
}
