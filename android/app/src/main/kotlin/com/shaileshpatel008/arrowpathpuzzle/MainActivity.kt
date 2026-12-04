package com.shaileshpatel008.arrowpathpuzzle

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private var encoder: ReplayEncoder? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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

    override fun onDestroy() {
        worker.execute { runCatching { encoder?.cancel() } }
        worker.shutdown()
        super.onDestroy()
    }
}
