package com.fitmark.fitmark_app

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import java.io.File
import java.nio.ByteBuffer

/** 把一组 PNG 帧编码成 H.264 MP4（叠加动线后的回放视频）。 */
object MotionEncoder {
    fun encode(frames: List<String>, fps: Int, outPath: String): Boolean {
        if (frames.isEmpty()) return false
        val first = BitmapFactory.decodeFile(frames[0]) ?: return false
        var w = first.width and 1.inv()
        var h = first.height and 1.inv()
        if (w < 2 || h < 2) return false
        val codec = MediaCodec.createEncoderByType("video/avc")
        val fmt = MediaFormat.createVideoFormat("video/avc", w, h)
        fmt.setInteger(MediaFormat.KEY_COLOR_FORMAT, MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible)
        fmt.setInteger(MediaFormat.KEY_BIT_RATE, w * h * 5)
        fmt.setInteger(MediaFormat.KEY_FRAME_RATE, fps)
        fmt.setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
        codec.configure(fmt, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        codec.start()
        val muxer = MediaMuxer(outPath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        var track = -1
        var muxStarted = false
        val info = MediaCodec.BufferInfo()
        var idx = 0
        var done = false
        try {
            while (!done) {
                if (idx < frames.size) {
                    val inIdx = codec.dequeueInputBuffer(15000)
                    if (inIdx >= 0) {
                        val img = codec.getInputImage(inIdx)
                        val bmp = BitmapFactory.decodeFile(frames[idx]) ?: first
                        val scaled = if (bmp.width == w && bmp.height == h) bmp else Bitmap.createScaledBitmap(bmp, w, h, true)
                        if (img != null) fillImage(img, scaled) else fillBuffer(codec.getInputBuffer(inIdx)!!, scaled, w, h)
                        val pts = idx * 1_000_000L / fps
                        val flags = if (idx == frames.size - 1) MediaCodec.BUFFER_FLAG_END_OF_STREAM else 0
                        codec.queueInputBuffer(inIdx, 0, w * h * 3 / 2, pts, flags)
                        idx++
                    }
                }
                val outIdx = codec.dequeueOutputBuffer(info, 15000)
                if (outIdx == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    track = muxer.addTrack(codec.outputFormat)
                    muxer.start()
                    muxStarted = true
                } else if (outIdx >= 0) {
                    if (info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0) info.size = 0
                    if (info.size > 0 && muxStarted) {
                        val buf = codec.getOutputBuffer(outIdx)!!
                        buf.position(info.offset)
                        buf.limit(info.offset + info.size)
                        muxer.writeSampleData(track, buf, info)
                    }
                    codec.releaseOutputBuffer(outIdx, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) done = true
                }
            }
        } catch (e: Exception) {
            return false
        } finally {
            try { codec.stop() } catch (_: Exception) {}
            try { codec.release() } catch (_: Exception) {}
            try { if (muxStarted) muxer.stop() } catch (_: Exception) {}
            try { muxer.release() } catch (_: Exception) {}
        }
        return File(outPath).let { it.exists() && it.length() > 0 }
    }

    private fun fillImage(img: android.media.Image, bmp: Bitmap) {
        val w = bmp.width
        val h = bmp.height
        val pixels = IntArray(w * h)
        bmp.getPixels(pixels, 0, w, 0, 0, w, h)
        val yP = img.planes[0]
        val uP = img.planes[1]
        val vP = img.planes[2]
        val yBuf = yP.buffer
        val uBuf = uP.buffer
        val vBuf = vP.buffer
        val yStride = yP.rowStride
        val uvStride = uP.rowStride
        val uvPix = uP.pixelStride
        for (row in 0 until h) {
            val yRow = row * yStride
            val uvRow = (row / 2) * uvStride
            for (col in 0 until w) {
                val c = pixels[row * w + col]
                val r = (c shr 16) and 0xFF
                val g = (c shr 8) and 0xFF
                val b = c and 0xFF
                val y = ((66 * r + 129 * g + 25 * b + 128) shr 8) + 16
                if (y in 0..255) yBuf.put(yRow + col, y.toByte())
                if (row % 2 == 0 && col % 2 == 0) {
                    val u = ((-38 * r - 74 * g + 112 * b + 128) shr 8) + 128
                    val v = ((112 * r - 94 * g - 18 * b + 128) shr 8) + 128
                    val pos = uvRow + (col / 2) * uvPix
                    if (u in 0..255 && pos < uBuf.limit()) uBuf.put(pos, u.toByte())
                    if (v in 0..255 && pos < vBuf.limit()) vBuf.put(pos, v.toByte())
                }
            }
        }
    }

    private fun fillBuffer(buf: ByteBuffer, bmp: Bitmap, w: Int, h: Int) {
        // 仅作为 getInputImage 不可用时的兜底：按 YUV420 planar 填
        val pixels = IntArray(w * h)
        bmp.getPixels(pixels, 0, w, 0, 0, w, h)
        val ySize = w * h
        val uSize = w * h / 4
        var yi = 0
        var ui = ySize
        var vi = ySize + uSize
        for (row in 0 until h) {
            for (col in 0 until w) {
                val c = pixels[row * w + col]
                val r = (c shr 16) and 0xFF
                val g = (c shr 8) and 0xFF
                val b = c and 0xFF
                buf.put(yi++, (((66 * r + 129 * g + 25 * b + 128) shr 8) + 16).toByte())
                if (row % 2 == 0 && col % 2 == 0) {
                    buf.put(ui++, (((-38 * r - 74 * g + 112 * b + 128) shr 8) + 128).toByte())
                    buf.put(vi++, (((112 * r - 94 * g - 18 * b + 128) shr 8) + 128).toByte())
                }
            }
        }
    }
}
