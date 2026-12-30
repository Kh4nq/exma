package vn.exma.ai

import android.content.Context
import android.content.pm.ApplicationInfo
import android.graphics.Point
import android.graphics.Rect
import android.util.Log
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.common.MlKitException
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.ExecutionException
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.TimeoutException

class ReceiptMlKitPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private var session: Session? = null

    private class Session(val context: Context) {
        val worker = Executors.newSingleThreadExecutor()
        val perspective = ReceiptPerspective()
        val debug = context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0
        @Volatile var active = true
        val cacheDir: File
            get() = File(context.cacheDir, "exma_receipts").apply {
                if (!isDirectory && !mkdirs()) throw IOException("Cannot open receipt cache")
            }
        // Originals attached to bills must survive Android cache eviction.
        val originalsDir: File
            get() = File(context.filesDir, "exma_receipts").apply {
                if (!isDirectory && !mkdirs()) throw IOException("Cannot open receipt storage")
            }
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        session = Session(binding.applicationContext)
        channel = MethodChannel(binding.binaryMessenger, "exma.ai/receipt")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        session?.let {
            it.active = false
            // Let active work finish so native code never reads a freed Bitmap. Queued work skips itself.
            it.worker.shutdown()
        }
        session = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val current = session ?: run {
            result.error("engine_unavailable", "Receipt plugin is not attached", null)
            return
        }
        if (call.method == "discardImages") {
            val paths = call.argument<List<String>>("paths").orEmpty()
            runOnWorker(current, result) {
                val allowed = current.cacheDir.canonicalFile
                val originals = current.originalsDir.canonicalFile
                for (path in paths.distinct()) {
                    val file = File(path).canonicalFile
                    if (file.parentFile == allowed ||
                        (file.parentFile == originals && file.name.startsWith("original-"))) file.delete()
                }
                result.success(null)
            }
            return
        }
        if (call.method !in setOf("retainOriginal", "correctImage", "recognizeLatin")) {
            result.notImplemented()
            return
        }
        val path = call.argument<String>("path")
        if (path.isNullOrBlank()) {
            result.error("invalid_image", "Missing local image", null)
            return
        }
        val file = File(path)
        val overlay = current.debug && call.argument<Boolean>("debugOverlay") == true
        val maxWidth = call.argument<Int>("maxWidth")?.takeIf { it > 0 } ?: RECEIPT_OCR_MAX_WIDTH
        runOnWorker(current, result) {
            when (call.method) {
                "retainOriginal" -> {
                    val extension = file.extension.takeIf { it.matches(Regex("[a-zA-Z0-9]{1,8}")) }
                    val retained = File.createTempFile("original-", extension?.let { ".$it" } ?: ".img", current.originalsDir)
                    try {
                        file.copyTo(retained, overwrite = true)
                        if (current.active) result.success(retained.absolutePath) else retained.delete()
                    } catch (error: Throwable) {
                        retained.delete()
                        throw error
                    }
                }
                "correctImage" -> {
                    val correction = current.perspective.correct(file, current.cacheDir, overlay, maxWidth)
                    if (!current.active) {
                        correction.path?.let { File(it).delete() }
                        (correction.diagnostics["overlay_path"] as? String)?.let { File(it).delete() }
                        return@runOnWorker
                    }
                    if (current.debug) Log.d("ExmaPerspective", "reason=${correction.reason} " +
                        "ms=${correction.elapsedMs} corners=${correction.diagnostics["corners"]} " +
                        "score=${correction.diagnostics["score"]} runnerUp=${correction.diagnostics["second_score"]} " +
                        "rejected=${correction.diagnostics["rejected"]}")
                    result.success(correction.toWire())
                }
                "recognizeLatin" -> recognize(file, current, result, maxWidth)
            }
        }
    }

    private fun runOnWorker(current: Session, result: MethodChannel.Result, operation: () -> Unit) {
        current.worker.execute {
            if (!current.active) return@execute
            try {
                operation()
            } catch (_: SecurityException) {
                if (current.active) result.error("permission_denied", "Cannot access local image", null)
            } catch (_: IOException) {
                if (current.active) result.error("invalid_image", "Cannot read or write local image", null)
            } catch (_: OutOfMemoryError) {
                if (current.active) result.error("invalid_image", "Image exceeded available memory", null)
            } catch (_: Exception) {
                if (current.active) result.error("unknown", "Receipt processing failed", null)
            }
        }
    }

    private fun recognize(
        file: File,
        current: Session,
        result: MethodChannel.Result,
        maxWidth: Int = RECEIPT_OCR_MAX_WIDTH,
    ) {
        val recognizer = try {
            TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        } catch (_: Exception) {
            result.error("engine_unavailable", "Cannot open the bundled Latin recognizer", null)
            return
        }
        try {
            val bitmap = decodeUprightReceipt(file, maxWidth)
            try {
                val text = Tasks.await(
                    recognizer.process(InputImage.fromBitmap(bitmap, 0)),
                    25L,
                    TimeUnit.SECONDS,
                )
                if (current.active) result.success(mapOf(
                    "text" to text.text,
                    "lines" to text.textBlocks.flatMap { block -> block.lines.map { it.text } },
                    "layout" to mapOf(
                        // InputImage uses this upright, possibly sampled bitmap with rotation = 0.
                        "width" to bitmap.width,
                        "height" to bitmap.height,
                        "blocks" to text.textBlocks.map { block ->
                            region(block.text, block.boundingBox, block.cornerPoints) + mapOf(
                                "lines" to block.lines.map { line ->
                                    region(line.text, line.boundingBox, line.cornerPoints, line.confidence) + mapOf(
                                        "elements" to line.elements.map { element ->
                                            region(element.text, element.boundingBox, element.cornerPoints, element.confidence)
                                        },
                                    )
                                },
                            )
                        },
                    ),
                ))
            } catch (_: TimeoutException) {
                if (current.active) {
                    result.error("engine_unavailable", "OCR timed out", null)
                }
            } catch (failure: ExecutionException) {
                val error = failure.cause as? MlKitException
                val code = when (error?.errorCode) {
                    MlKitException.UNAVAILABLE -> "engine_unavailable"
                    MlKitException.INVALID_ARGUMENT -> "invalid_image"
                    else -> "unknown"
                }
                if (current.active) result.error(code, "Cannot recognize text in the local image", null)
            } finally {
                bitmap.recycle()
            }
        } finally {
            recognizer.close()
        }
    }

    private fun region(text: String, box: Rect?, corners: Array<Point>?, confidence: Float? = null) =
        mapOf(
            "text" to text,
            "box" to box?.let { listOf(it.left, it.top, it.right, it.bottom) },
            "corners" to corners?.map { listOf(it.x, it.y) },
            "confidence" to confidence?.takeIf { it.isFinite() && it in 0f..1f }?.toDouble(),
        )
}
