package com.shaileshpatel008.arrowpathpuzzle

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageDecoder
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import java.io.ByteArrayOutputStream
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private var encoder: ReplayEncoder? = null
    private var links: MethodChannel? = null
    private var photoResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        links = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "arrowpath/links")
            .apply {
                setMethodCallHandler { call, result ->
                    if (call.method == "initialLink") {
                        result.success(intent?.data?.toString())
                    } else {
                        result.notImplemented()
                    }
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "arrowpath/widget")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        @Suppress("UNCHECKED_CAST")
                        DailyWidget.save(this, call.arguments as Map<String, Any?>)
                        result.success(null)
                    }
                    "pin" -> {
                        // Android 8+: ask the launcher to place the widget.
                        val manager = getSystemService(android.appwidget.AppWidgetManager::class.java)
                        val ok = Build.VERSION.SDK_INT >= 26 &&
                            manager?.isRequestPinAppWidgetSupported == true &&
                            manager.requestPinAppWidget(
                                android.content.ComponentName(this, DailyWidget::class.java),
                                null,
                                null,
                            )
                        result.success(ok)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "arrowpath/photo")
            .setMethodCallHandler { call, result ->
                if (call.method != "pick") return@setMethodCallHandler result.notImplemented()
                photoResult?.success(null)
                photoResult = result
                val pick = if (Build.VERSION.SDK_INT >= 33) {
                    Intent(MediaStore.ACTION_PICK_IMAGES)
                } else {
                    Intent(Intent.ACTION_GET_CONTENT).setType("image/*")
                        .addCategory(Intent.CATEGORY_OPENABLE)
                }
                try {
                    @Suppress("DEPRECATION")
                    startActivityForResult(pick, PICK_PHOTO)
                } catch (e: Exception) {
                    photoResult = null
                    result.error("photo", e.message, null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "arrowpath/replay")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> background(result) {
                        encoder?.cancel()
                        val dir = File(cacheDir, "replays").apply { mkdirs() }
                        dir.listFiles()?.forEach { it.delete() }
                        val name = call.argument<String>("name") ?: "replay.mp4"
                        encoder = ReplayEncoder(
                            File(dir, name),
                            call.argument<Int>("width")!!,
                            call.argument<Int>("height")!!,
                            call.argument<Int>("fps")!!,
                        )
                        null
                    }
                    "frame" -> background(result) {
                        val frame = call.arguments as ByteArray
                        (encoder ?: error("not started")).addFrame(frame)
                        null
                    }
                    "finish" -> background(result) {
                        val e = encoder ?: error("not started")
                        encoder = null
                        e.finish()
                    }
                    "cancel" -> background(result) {
                        encoder?.cancel()
                        encoder = null
                        null
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** Encoding is slow: run it off the UI thread, reply on the UI thread. */
    private fun background(result: MethodChannel.Result, block: () -> Any?) {
        worker.execute {
            try {
                val value = block()
                runOnUiThread { result.success(value) }
            } catch (e: Throwable) {
                runCatching { encoder?.cancel() }
                encoder = null
                runOnUiThread { result.error("replay", e.message, null) }
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK_PHOTO) return
        val result = photoResult ?: return
        photoResult = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        worker.execute {
            try {
                val png = smallPng(uri)
                runOnUiThread { result.success(png) }
            } catch (e: Throwable) {
                runOnUiThread { result.error("photo", e.message, null) }
            }
        }
    }

    /** The picked photo, upright and at most [PHOTO_SIDE] px, as PNG. */
    private fun smallPng(uri: Uri): ByteArray {
        val bitmap: Bitmap = if (Build.VERSION.SDK_INT >= 28) {
            val source = ImageDecoder.createSource(contentResolver, uri)
            ImageDecoder.decodeBitmap(source) { decoder, info, _ ->
                val w = info.size.width
                val h = info.size.height
                val k = PHOTO_SIDE.toFloat() / maxOf(w, h)
                if (k < 1f) {
                    decoder.setTargetSize(maxOf(1, (w * k).toInt()), maxOf(1, (h * k).toInt()))
                }
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            }
        } else {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, bounds) }
            var sample = 1
            while (maxOf(bounds.outWidth, bounds.outHeight) / (sample * 2) >= PHOTO_SIDE) sample *= 2
            val opts = BitmapFactory.Options().apply { inSampleSize = sample }
            val raw = contentResolver.openInputStream(uri)?.use {
                BitmapFactory.decodeStream(it, null, opts)
            } ?: error("cannot read photo")
            val turn = contentResolver.openInputStream(uri)?.use {
                when (ExifInterface(it).getAttributeInt(ExifInterface.TAG_ORIENTATION, 1)) {
                    ExifInterface.ORIENTATION_ROTATE_90 -> 90f
                    ExifInterface.ORIENTATION_ROTATE_180 -> 180f
                    ExifInterface.ORIENTATION_ROTATE_270 -> 270f
                    else -> 0f
                }
            } ?: 0f
            if (turn == 0f) raw else Bitmap.createBitmap(
                raw, 0, 0, raw.width, raw.height, Matrix().apply { postRotate(turn) }, true,
            )
        }
        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
        return out.toByteArray()
    }

    /** A challenge link opened while the game is already running. */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        intent.data?.let { links?.invokeMethod("link", it.toString()) }
    }

    companion object {
        private const val PICK_PHOTO = 7301
        private const val PHOTO_SIDE = 384
    }

    override fun onDestroy() {
        worker.execute { runCatching { encoder?.cancel() } }
        worker.shutdown()
        super.onDestroy()
    }
}
