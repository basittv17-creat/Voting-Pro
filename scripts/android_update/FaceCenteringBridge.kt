package com.awasigogera.votingpro

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Handler
import android.os.Looper
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.face.FaceDetection
import com.google.mlkit.vision.face.FaceDetectorOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/** One bounded, on-device detection per explicit editor request. */
class FaceCenteringBridge(messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "voting_pro/face_centering")
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    @Volatile private var closed = false
    private var busy = false

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method != "detect") {
                result.notImplemented()
            } else if (closed || busy) {
                result.error("FACE_BUSY", null, null)
            } else {
                val bytes = call.arguments as? ByteArray
                if (bytes == null || bytes.isEmpty() || bytes.size > 12 * 1024 * 1024) {
                    result.error("INVALID_IMAGE", null, null)
                } else {
                    busy = true
                    worker.execute { detect(bytes, result) }
                }
            }
        }
    }

    private fun finish(result: MethodChannel.Result, faces: List<List<Double>>?, code: String?) {
        main.post {
            busy = false
            if (!closed) {
                if (code == null) result.success(faces ?: emptyList<List<Double>>())
                else result.error(code, null, null)
            }
        }
    }

    private fun detect(bytes: ByteArray, result: MethodChannel.Result) {
        var bitmap: Bitmap? = null
        try {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
            if (bounds.outWidth !in 1..1600 || bounds.outHeight !in 1..1600) {
                finish(result, null, "INVALID_IMAGE")
                return
            }
            val image = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
                ?: throw IllegalArgumentException("Invalid image")
            bitmap = image
            if (closed) {
                image.recycle()
                return
            }
            val options = FaceDetectorOptions.Builder()
                .setPerformanceMode(FaceDetectorOptions.PERFORMANCE_MODE_ACCURATE)
                .setMinFaceSize(0.08f)
                .build()
            val detector = FaceDetection.getClient(options)
            try {
                // Flutter supplied upright, display-oriented pixels.
                detector.process(InputImage.fromBitmap(image, 0))
                    .addOnCompleteListener { task ->
                        try {
                            if (task.isSuccessful) {
                                val width = image.width.toDouble()
                                val height = image.height.toDouble()
                                val faces = task.result.map { face ->
                                    val box = face.boundingBox
                                    listOf(
                                        box.left / width, box.top / height,
                                        box.right / width, box.bottom / height
                                    )
                                }
                                finish(result, faces, null)
                            } else {
                                finish(result, null, "DETECTION_FAILED")
                            }
                        } catch (_: Exception) {
                            finish(result, null, "DETECTION_FAILED")
                        } finally {
                            try { detector.close() } finally { image.recycle() }
                        }
                    }
                // Ownership now belongs to the completion listener.
                bitmap = null
            } catch (error: Exception) {
                detector.close()
                throw error
            }
        } catch (_: Exception) {
            bitmap?.recycle()
            finish(result, null, "DETECTION_FAILED")
        } catch (_: OutOfMemoryError) {
            bitmap?.recycle()
            finish(result, null, "DETECTION_FAILED")
        }
    }

    fun close() {
        closed = true
        channel.setMethodCallHandler(null)
        // Do not interrupt an ML task that still owns its bitmap.
        worker.shutdown()
    }
}
