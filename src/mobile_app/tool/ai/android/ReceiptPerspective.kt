package vn.exma.ai

import android.os.SystemClock
import org.opencv.android.OpenCVLoader
import org.opencv.android.Utils
import org.opencv.core.Core
import org.opencv.core.CvType
import org.opencv.core.Mat
import org.opencv.core.MatOfInt
import org.opencv.core.MatOfPoint
import org.opencv.core.MatOfPoint2f
import org.opencv.core.Point
import org.opencv.core.Scalar
import org.opencv.core.Size
import org.opencv.imgcodecs.Imgcodecs
import org.opencv.imgproc.Imgproc
import java.io.File
import java.io.IOException
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.ceil
import kotlin.math.hypot
import kotlin.math.roundToInt
import kotlin.math.sqrt

/** Thresholds are in the detection frame unless explicitly expressed as a fraction. */
internal data class PerspectiveConfig(
    val detectionSide: Int = 1500,
    val minAreaFraction: Double = 0.12,
    val maxAreaFraction: Double = 0.92,
    val frameInset: Double = 2.0,
    val minEdgePx: Double = 34.0,
    val minAngleSine: Double = 0.27,
    val maxOpposingEdgeRatio: Double = 3.2,
    val edgeTolerancePx: Double = 3.5,
    val minEdgeCoverage: Double = 0.46,
    val minMeanCoverage: Double = 0.67,
    val minEdgeContrast: Double = 7.0,
    val duplicateIou: Double = 0.84,
    val minWinnerMargin: Double = 0.10,
    val minOutputSide: Int = 150,
    val maxOutputSide: Int = 4800,
    val maxOutputPixels: Double = 4_000_000.0,
)

private data class Candidate(
    val quad: List<Point>,
    val areaFraction: Double,
    val coverage: List<Double>,
    val contrast: Double,
    val score: Double,
)

internal data class ReceiptCorrection(
    val path: String?,
    val reason: String,
    val elapsedMs: Long,
    val diagnostics: Map<String, Any?> = emptyMap(),
) {
    fun toWire() = diagnostics + mapOf(
        "path" to path,
        "corrected" to (path != null),
        "reason" to reason,
        "elapsed_ms" to elapsedMs,
    )
}

/** Operates on the plugin's serial worker. No Activity, network or mutable global state. */
internal class ReceiptPerspective(private val config: PerspectiveConfig = PerspectiveConfig()) {
    private val loaded by lazy { OpenCVLoader.initLocal() }

    fun correct(
        file: File,
        cacheDir: File,
        saveOverlay: Boolean,
        maxWidth: Int = RECEIPT_OCR_MAX_WIDTH,
    ): ReceiptCorrection {
        val started = SystemClock.elapsedRealtime()
        fun failed(reason: String) = ReceiptCorrection(null, reason, SystemClock.elapsedRealtime() - started)
        return try {
            if (!loaded) return failed("opencv_unavailable")
            correctImage(file, cacheDir, saveOverlay, maxWidth, started)
        } catch (_: LinkageError) {
            failed("opencv_unavailable")
        } catch (_: IOException) {
            failed("image_unreadable_or_write_failed")
        } catch (_: SecurityException) {
            failed("image_access_denied")
        } catch (_: OutOfMemoryError) {
            failed("resource_limit")
        } catch (_: RuntimeException) {
            failed("processing_failed")
        }
    }

    private fun correctImage(
        file: File,
        cacheDir: File,
        saveOverlay: Boolean,
        maxWidth: Int,
        started: Long,
    ): ReceiptCorrection =
        Mats().use { mats ->
            val source = mats.keep(Mat())
            decodeUprightReceipt(file, maxWidth).let { bitmap ->
                try {
                    Utils.bitmapToMat(bitmap, source)
                } finally {
                    bitmap.recycle()
                }
            }
            val scale = minOf(1.0, config.detectionSide.toDouble() / maxOf(source.cols(), source.rows()))
            val frame = mats.keep(Mat())
            Imgproc.resize(source, frame, Size(
                maxOf(1, (source.cols() * scale).roundToInt()).toDouble(),
                maxOf(1, (source.rows() * scale).roundToInt()).toDouble(),
            ), 0.0, 0.0, Imgproc.INTER_AREA)
            val gray = mats.keep(Mat())
            Imgproc.cvtColor(frame, gray, Imgproc.COLOR_RGBA2GRAY)
            val blurred = mats.keep(Mat())
            Imgproc.GaussianBlur(gray, blurred, Size(5.0, 5.0), 0.0)
            val edges = mats.keep(Mat())
            Imgproc.Canny(blurred, edges, 20.0, 64.0)
            val inverse = mats.keep(Mat())
            Core.bitwise_not(edges, inverse)
            val distance = mats.keep(Mat())
            Imgproc.distanceTransform(inverse, distance, Imgproc.DIST_L2, Imgproc.DIST_MASK_3)
            val grayscale = ByteArray(gray.rows() * gray.cols()).also { gray.get(0, 0, it) }
            val distances = FloatArray(distance.rows() * distance.cols()).also { distance.get(0, 0, it) }
            val rejected = linkedMapOf<String, Int>()
            fun reject(reason: String) { rejected[reason] = (rejected[reason] ?: 0) + 1 }
            val detected = findCandidates(blurred, edges, grayscale, distances, ::reject)
            fun originalCorners(candidate: Candidate) = candidate.quad.map {
                mapPixel(it, frame.cols(), frame.rows(), source.cols(), source.rows())
            }
            val candidates = detected.filter { candidate ->
                val valid = outputGeometry(originalCorners(candidate), config) != null
                if (!valid) reject("output_too_small")
                valid
            }
            val distinct = mutableListOf<Candidate>()
            for (candidate in candidates.sortedByDescending { it.score }) {
                if (distinct.none { overlap(it, candidate) >= config.duplicateIou }) distinct.add(candidate)
                if (distinct.size == 4) break
            }
            val best = distinct.firstOrNull()
            val second = distinct.getOrNull(1)
            val corners = best?.let(::originalCorners)
            val outputSize = corners?.let { outputGeometry(it, config) }
            val reason = when {
                best == null && detected.isNotEmpty() -> "output_too_small"
                best == null -> "no_supported_candidate"
                second != null && best.score - second.score < config.minWinnerMargin -> "ambiguous_candidates"
                else -> "accepted"
            }
            val output = if (reason == "accepted") {
                warp(source, requireNotNull(corners), requireNotNull(outputSize), cacheDir)
            } else null
            val elapsedMs = SystemClock.elapsedRealtime() - started
            val overlay = if (saveOverlay) saveDebugOverlay(frame, distinct, reason, cacheDir) else null
            ReceiptCorrection(output?.absolutePath, reason, elapsedMs, mapOf(
                "source_size" to listOf(source.cols(), source.rows()),
                "output_size" to outputSize?.let { listOf(it.width, it.height) },
                "corners" to corners?.map { listOf(it.x, it.y) },
                "score" to best?.score,
                "second_score" to second?.score,
                "area_fraction" to best?.areaFraction,
                "edge_support" to best?.coverage,
                "contrast" to best?.contrast,
                "candidate_count" to candidates.size,
                "rejected" to rejected,
                "overlay_path" to overlay?.absolutePath,
            ))
        }

    private fun findCandidates(
        gray: Mat, edges: Mat, intensity: ByteArray, distance: FloatArray, reject: (String) -> Unit,
    ): List<Candidate> = Mats().use { mats ->
        val strict = mats.keep(Mat())
        Imgproc.Canny(gray, strict, 48.0, 140.0)
        val joined = mats.keep(Mat())
        val kernel = mats.keep(Imgproc.getStructuringElement(Imgproc.MORPH_RECT, Size(5.0, 5.0)))
        Imgproc.morphologyEx(edges, joined, Imgproc.MORPH_CLOSE, kernel)
        val candidates = mutableListOf<Candidate>()
        val width = gray.cols()
        val height = gray.rows()
        for (mask in listOf(strict, joined)) {
            val contours = mutableListOf<MatOfPoint>()
            val hierarchy = mats.keep(Mat())
            try {
                Imgproc.findContours(mask, contours, hierarchy, Imgproc.RETR_LIST, Imgproc.CHAIN_APPROX_SIMPLE)
                val eligible = contours.map { it to abs(Imgproc.contourArea(it)) }
                    .filter { it.second >= width.toDouble() * height * config.minAreaFraction * 0.75 }
                    .sortedByDescending { it.second }.take(48)
                for ((contour, _) in eligible) Mats().use { polygon ->
                    val curve = polygon.keep(MatOfPoint2f(*contour.toArray()))
                    val approx = polygon.keep(MatOfPoint2f())
                    val perimeter = Imgproc.arcLength(curve, true)
                    for (fraction in listOf(0.012, 0.021, 0.032)) {
                        Imgproc.approxPolyDP(curve, approx, fraction * perimeter, true)
                        val vertices = approx.toArray().toList()
                        if (vertices.size != 4) continue
                        val originalOrder = MatOfPoint(*vertices.toTypedArray())
                        val convex = try { Imgproc.isContourConvex(originalOrder) } finally { originalOrder.release() }
                        if (!convex) {
                            reject("non_convex")
                            continue
                        }
                        val quad = orderReceiptQuad(vertices)
                        if (quad == null) {
                            reject("non_convex")
                            continue
                        }
                        evaluate(quad, width, height, intensity, distance, reject)?.let(candidates::add)
                        // The first result has the tightest approximation to the contour.
                        break
                    }
                }
            } finally {
                contours.forEach(Mat::release)
            }
        }
        candidates
    }

    private fun evaluate(
        quad: List<Point>, width: Int, height: Int, gray: ByteArray,
        distance: FloatArray, reject: (String) -> Unit,
    ): Candidate? {
        val invalid = quadRejection(quad, width, height, config)
        if (invalid != null) {
            reject(invalid)
            return null
        }
        val lengths = sideLengths(quad)
        val offset = (lengths.min() * 0.024).coerceIn(5.0, 13.0)
        val coverage = mutableListOf<Double>()
        val contrasts = mutableListOf<Double>()
        fun pixel(x: Double, y: Double): Int? {
            val col = x.roundToInt()
            val row = y.roundToInt()
            return if (row in 0 until height && col in 0 until width) row * width + col else null
        }
        for (i in quad.indices) {
            val a = quad[i]
            val b = quad[(i + 1) % 4]
            val dx = b.x - a.x
            val dy = b.y - a.y
            val nx = -dy * offset / lengths[i]
            val ny = dx * offset / lengths[i]
            val samples = (lengths[i] / 10).roundToInt().coerceIn(12, 80)
            var supported = 0
            val edgeContrasts = mutableListOf<Int>()
            for (j in 0 until samples) {
                val t = 0.08 + 0.84 * (j + 0.5) / samples
                val x = a.x + t * dx
                val y = a.y + t * dy
                val index = pixel(x, y)
                if (index != null && distance[index] <= config.edgeTolerancePx) supported++
                val inside = pixel(x + nx, y + ny)
                val outside = pixel(x - nx, y - ny)
                if (inside != null && outside != null) {
                    edgeContrasts.add((gray[inside].toInt() and 255) - (gray[outside].toInt() and 255))
                }
            }
            coverage.add(supported.toDouble() / samples)
            contrasts.add(edgeContrasts.sorted().let { if (it.size >= samples / 2) it[it.size / 2].toDouble() else 0.0 })
        }
        val average = coverage.average()
        val weakest = coverage.min()
        if (weakest < config.minEdgeCoverage || average < config.minMeanCoverage) {
            reject("weak_edge_support")
            return null
        }
        // Three sides must agree on a light/dark paper boundary. Darkness alone is not a rejection.
        val ordered = contrasts.sorted()
        val contrast = maxOf(ordered[1], -ordered[2])
        if (contrast < config.minEdgeContrast) {
            reject("weak_boundary_contrast")
            return null
        }
        val area = polygonArea(quad) / (width.toDouble() * height)
        val score = 0.45 * average + 0.20 * weakest + 0.20 * (contrast / 48).coerceAtMost(1.0) +
            0.15 * ((area - config.minAreaFraction) / (0.55 - config.minAreaFraction)).coerceIn(0.0, 1.0)
        return Candidate(quad, area, coverage, contrast, score)
    }

    private fun overlap(a: Candidate, b: Candidate): Double = Mats().use { mats ->
        val first = mats.keep(MatOfPoint2f(*a.quad.toTypedArray()))
        val second = mats.keep(MatOfPoint2f(*b.quad.toTypedArray()))
        val intersection = Imgproc.intersectConvexConvex(first, second, mats.keep(Mat())).toDouble()
        val union = polygonArea(a.quad) + polygonArea(b.quad) - intersection
        if (union > 0) intersection / union else 0.0
    }

    private fun warp(source: Mat, corners: List<Point>, size: WarpSize, cacheDir: File): File =
        Mats().use { mats ->
            val transform = mats.keep(receiptTransform(corners, size))
            val warped = mats.keep(Mat())
            Imgproc.warpPerspective(source, warped, transform, Size(size.width.toDouble(), size.height.toDouble()),
                Imgproc.INTER_LINEAR, Core.BORDER_REPLICATE)
            Imgproc.cvtColor(warped, warped, Imgproc.COLOR_RGBA2BGR)
            val quality = mats.keep(MatOfInt(Imgcodecs.IMWRITE_JPEG_QUALITY, 95))
            val output = File.createTempFile("corrected-", ".jpg", cacheDir)
            try {
                if (!Imgcodecs.imwrite(output.absolutePath, warped, quality)) throw IOException("Cannot encode JPEG")
                output
            } catch (error: Throwable) {
                output.delete()
                throw error
            }
        }

    private fun saveDebugOverlay(frame: Mat, candidates: List<Candidate>, reason: String, cacheDir: File): File? {
        var output: File? = null
        try {
            Mats().use { mats ->
                val image = mats.keep(Mat())
                Imgproc.cvtColor(frame, image, Imgproc.COLOR_RGBA2BGR)
                for ((rank, candidate) in candidates.asReversed().withIndex()) {
                    val color = if (rank == candidates.lastIndex) Scalar(32.0, 215.0, 42.0) else Scalar(30.0, 160.0, 245.0)
                    candidate.quad.forEachIndexed { i, corner ->
                        Imgproc.line(image, corner, candidate.quad[(i + 1) % 4], color, 3)
                        Imgproc.circle(image, corner, 7, color, -1)
                        Imgproc.putText(image, (i + 1).toString(), Point(corner.x + 7, corner.y - 5),
                            Imgproc.FONT_HERSHEY_SIMPLEX, 0.6, color, 2)
                    }
                }
                Imgproc.putText(image, reason, Point(14.0, 33.0), Imgproc.FONT_HERSHEY_SIMPLEX,
                    0.8, Scalar(0.0, 0.0, 0.0), 5)
                Imgproc.putText(image, reason, Point(14.0, 33.0), Imgproc.FONT_HERSHEY_SIMPLEX,
                    0.8, Scalar(255.0, 255.0, 255.0), 2)
                output = File.createTempFile("region-", ".png", cacheDir)
                if (!Imgcodecs.imwrite(requireNotNull(output).absolutePath, image)) throw IOException("Cannot encode overlay")
            }
            return output
        } catch (_: Exception) {
            output?.delete()
            return null
        } catch (_: OutOfMemoryError) {
            output?.delete()
            return null
        }
    }
}

/** Clockwise in image coordinates, starting on the left end of the image-top edge. */
internal fun orderReceiptQuad(points: List<Point>): List<Point>? {
    if (points.size != 4 || points.any { !it.x.isFinite() || !it.y.isFinite() }) return null
    val center = Point(points.map { it.x }.average(), points.map { it.y }.average())
    val cycle = points.sortedBy { atan2(it.y - center.y, it.x - center.x) }
    val turns = cycle.indices.map { i ->
        val a = cycle[i]
        val b = cycle[(i + 1) % 4]
        val c = cycle[(i + 2) % 4]
        (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x)
    }
    if (turns.any { it <= 0.0001 }) return null
    val lengths = sideLengths(cycle)
    fun horizontal(i: Int) = abs(cycle[(i + 1) % 4].x - cycle[i].x) / lengths[i]
    val axis = if (horizontal(0) + horizontal(2) >= horizontal(1) + horizontal(3)) 0 else 1
    fun edgeMidY(i: Int) = (cycle[i].y + cycle[(i + 1) % 4].y) / 2
    val start = if (edgeMidY(axis) <= edgeMidY(axis + 2)) axis else axis + 2
    return List(4) { cycle[(start + it) % 4] }
}

internal fun quadRejection(q: List<Point>, w: Int, h: Int, config: PerspectiveConfig): String? {
    val inset = config.frameInset
    if (q.any { it.x < inset || it.y < inset || it.x > w - 1 - inset || it.y > h - 1 - inset }) {
        return "touches_frame"
    }
    val area = polygonArea(q) / (w.toDouble() * h)
    if (area !in config.minAreaFraction..config.maxAreaFraction) return "area_outside_range"
    val lengths = sideLengths(q)
    if (lengths.min() < config.minEdgePx) return "short_side"
    for (i in q.indices) {
        val a = q[i]
        val b = q[(i + 1) % 4]
        val c = q[(i + 2) % 4]
        val cross = (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x)
        if (cross / (lengths[i] * lengths[(i + 1) % 4]) < config.minAngleSine) return "acute_or_folded"
    }
    for (i in 0..1) {
        if (maxOf(lengths[i], lengths[i + 2]) / minOf(lengths[i], lengths[i + 2]) > config.maxOpposingEdgeRatio) {
            return "extreme_perspective"
        }
    }
    return null
}

private fun sideLengths(q: List<Point>) = q.indices.map { i ->
    val a = q[i]
    val b = q[(i + 1) % 4]
    hypot(b.x - a.x, b.y - a.y)
}

private fun polygonArea(q: List<Point>) = abs(q.indices.sumOf { i ->
    val a = q[i]
    val b = q[(i + 1) % 4]
    a.x * b.y - b.x * a.y
}) / 2.0

internal fun mapPixel(p: Point, fromW: Int, fromH: Int, toW: Int, toH: Int) =
    Point((p.x + 0.5) * toW / fromW - 0.5, (p.y + 0.5) * toH / fromH - 0.5)

internal data class WarpSize(val width: Int, val height: Int, val pad: Int)

internal fun outputGeometry(q: List<Point>, config: PerspectiveConfig): WarpSize? {
    val sides = sideLengths(q)
    val w = (sides[0] + sides[2]) / 2
    val h = (sides[1] + sides[3]) / 2
    // Leave a thin guard around the detected outline for ink near the edge.
    val pad = ceil(minOf(w, h) * 0.015).toInt().coerceIn(3, 20)
    val width = w + 2 * pad
    val height = h + 2 * pad
    val scale = minOf(1.0, config.maxOutputSide / maxOf(width, height),
        sqrt(config.maxOutputPixels / (width * height)))
    val targetW = (width * scale).toInt()
    val targetH = (height * scale).toInt()
    if (minOf(targetW, targetH) < config.minOutputSide) return null
    return WarpSize(targetW, targetH, maxOf(2, (pad * scale).roundToInt()))
}

internal fun receiptTransform(corners: List<Point>, size: WarpSize): Mat = Mats().use { mats ->
    val source = mats.keep(MatOfPoint2f(*corners.toTypedArray()))
    val inset = size.pad.toDouble()
    val right = size.width - 1 - inset
    val bottom = size.height - 1 - inset
    val target = mats.keep(MatOfPoint2f(Point(inset, inset), Point(right, inset),
        Point(right, bottom), Point(inset, bottom)))
    Imgproc.getPerspectiveTransform(source, target, Core.DECOMP_SVD)
}

private class Mats : AutoCloseable {
    private val values = mutableListOf<Mat>()
    fun <T : Mat> keep(mat: T): T = mat.also { values.add(it) }
    override fun close() = values.asReversed().forEach(Mat::release)
}
