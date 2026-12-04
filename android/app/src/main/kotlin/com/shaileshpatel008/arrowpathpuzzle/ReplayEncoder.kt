package com.shaileshpatel008.arrowpathpuzzle

import android.media.Image
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import java.io.File

/**
 * Encodes RGBA frames from Flutter into an H.264 MP4 (the replay video).
 *
 * Frames are converted to YUV 4:2:0 and written straight into the encoder's
 * input [Image], so it works with any colour layout the device's encoder
 * uses (planar or semi-planar). Calls must come from one thread.
 */
class ReplayEncoder(
    val file: File,
    private val width: Int,
    private val height: Int,
    private val fps: Int,
) {
    private val codec: MediaCodec = MediaCodec.createEncoderByType(MIME)
    private val muxer = MediaMuxer(file.path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
    private val info = MediaCodec.BufferInfo()
    private var track = -1
    private var muxing = false
    private var frames = 0L
    private var released = false
    private val yRow = ByteArray(width)

    init {
        val format = MediaFormat.createVideoFormat(MIME, width, height).apply {
            setInteger(
                MediaFormat.KEY_COLOR_FORMAT,
                MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible,
            )
            setInteger(MediaFormat.KEY_BIT_RATE, BIT_RATE)
            setInteger(MediaFormat.KEY_FRAME_RATE, fps)
            setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
        }
        try {
            codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            codec.start()
        } catch (e: Exception) {
            release()
            throw e
        }
    }

    /** Adds one frame: [rgba] holds width × height × 4 bytes. */
    fun addFrame(rgba: ByteArray) {
        require(rgba.size >= width * height * 4) { "frame is too small" }
        val index = dequeueInput()
        val image = codec.getInputImage(index) ?: error("encoder has no input image")
        writeYuv(rgba, image)
        codec.queueInputBuffer(index, 0, width * height * 3 / 2, ptsUs(frames), 0)
        frames++
        drain(endOfStream = false)
    }

    /** Finishes the file and returns its path. */
    fun finish(): String {
        try {
            val index = dequeueInput()
            codec.queueInputBuffer(
                index, 0, 0, ptsUs(frames), MediaCodec.BUFFER_FLAG_END_OF_STREAM,
            )
            drain(endOfStream = true)
            if (!muxing) error("no video frames were written")
            release()
            return file.path
        } catch (e: Throwable) {
            cancel()
            throw e
        }
    }

    fun cancel() {
        release()
        file.delete()
    }

    private fun ptsUs(frame: Long) = frame * 1_000_000L / fps

    private fun dequeueInput(): Int {
        repeat(500) {
            val index = codec.dequeueInputBuffer(10_000)
            if (index >= 0) return index
            drain(endOfStream = false)
        }
        error("encoder input timed out")
    }

    private fun drain(endOfStream: Boolean) {
        var idle = 0
        while (true) {
            val index = codec.dequeueOutputBuffer(info, if (endOfStream) 10_000 else 0)
            when {
                index == MediaCodec.INFO_TRY_AGAIN_LATER -> {
                    if (!endOfStream || ++idle > 300) return
                }
                index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                    if (!muxing) {
                        track = muxer.addTrack(codec.outputFormat)
                        muxer.start()
                        muxing = true
                    }
                }
                index >= 0 -> {
                    val buffer = codec.getOutputBuffer(index)
                    if (info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0) info.size = 0
                    if (buffer != null && info.size > 0 && muxing) {
                        buffer.position(info.offset)
                        buffer.limit(info.offset + info.size)
                        muxer.writeSampleData(track, buffer, info)
                    }
                    codec.releaseOutputBuffer(index, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return
                }
            }
        }
    }

    /** RGBA → YUV 4:2:0 (BT.601, limited range) into the encoder's planes. */
    private fun writeYuv(rgba: ByteArray, image: Image) {
        val planes = image.planes
        val y = planes[0]
        val yBuf = y.buffer
        val yStride = y.rowStride
        val yPixel = y.pixelStride
        for (row in 0 until height) {
            var i = row * width * 4
            if (yPixel == 1) {
                for (col in 0 until width) {
                    yRow[col] = luma(rgba, i).toByte()
                    i += 4
                }
                yBuf.position(row * yStride)
                yBuf.put(yRow)
            } else {
                for (col in 0 until width) {
                    yBuf.put(row * yStride + col * yPixel, luma(rgba, i).toByte())
                    i += 4
                }
            }
        }
        val u = planes[1]
        val v = planes[2]
        val uBuf = u.buffer
        val vBuf = v.buffer
        for (row in 0 until height / 2) {
            for (col in 0 until width / 2) {
                val i = ((row * 2) * width + col * 2) * 4
                val r = rgba[i].toInt() and 0xFF
                val g = rgba[i + 1].toInt() and 0xFF
                val b = rgba[i + 2].toInt() and 0xFF
                val cb = ((-38 * r - 74 * g + 112 * b + 128) shr 8) + 128
                val cr = ((112 * r - 94 * g - 18 * b + 128) shr 8) + 128
                uBuf.put(row * u.rowStride + col * u.pixelStride, cb.toByte())
                vBuf.put(row * v.rowStride + col * v.pixelStride, cr.toByte())
            }
        }
    }

    private fun luma(rgba: ByteArray, i: Int): Int {
        val r = rgba[i].toInt() and 0xFF
        val g = rgba[i + 1].toInt() and 0xFF
        val b = rgba[i + 2].toInt() and 0xFF
        return ((66 * r + 129 * g + 25 * b + 128) shr 8) + 16
    }

    private fun release() {
        if (released) return
        released = true
        runCatching { codec.stop() }
        runCatching { codec.release() }
        if (muxing) runCatching { muxer.stop() }
        runCatching { muxer.release() }
    }

    companion object {
        private const val MIME = MediaFormat.MIMETYPE_VIDEO_AVC
        private const val BIT_RATE = 3_000_000
    }
}
