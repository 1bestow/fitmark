package com.fitmark.fitmark_app

import android.content.Context
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.util.Log
import java.io.File
import java.io.FileOutputStream

/** 从相册选中的视频里按时间点抽帧，供 Dart 侧做姿态识别。 */
object MotionFrames {
    private const val TAG = "fitmark-motion"

    fun probe(path: String): Map<String, Any> {
        val r = MediaMetadataRetriever()
        try {
            r.setDataSource(path)
            val ms = r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0L
            val w = r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)?.toIntOrNull() ?: 0
            val h = r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)?.toIntOrNull() ?: 0
            val rot = r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toIntOrNull() ?: 0
            return mapOf("durationMs" to ms, "width" to w, "height" to h, "rotation" to rot)
        } catch (e: Exception) {
            Log.w(TAG, "probe failed: ${e.message}")
            return mapOf("durationMs" to 0L)
        } finally {
            r.release()
        }
    }

    fun extract(ctx: Context, path: String, timesMs: List<Long>, maxW: Int): List<Map<String, Any>> {
        val out = ArrayList<Map<String, Any>>()
        val dir = File(ctx.cacheDir, "fitmark_motion").apply { mkdirs() }
        dir.listFiles()?.forEach { it.delete() }
        val r = MediaMetadataRetriever()
        try {
            r.setDataSource(path)
            timesMs.forEachIndexed { i, t ->
                val bmp = r.getFrameAtTime(t * 1000L, MediaMetadataRetriever.OPTION_CLOSEST)
                if (bmp == null) return@forEachIndexed
                val scaled = if (bmp.width > maxW) {
                    val hh = (bmp.height * (maxW.toFloat() / bmp.width)).toInt().coerceAtLeast(1)
                    Bitmap.createScaledBitmap(bmp, maxW, hh, true)
                } else bmp
                val f = File(dir, "f_${i.toString().padStart(2, '0')}.jpg")
                FileOutputStream(f).use { scaled.compress(Bitmap.CompressFormat.JPEG, 88, it) }
                out.add(mapOf("path" to f.absolutePath, "tMs" to t, "w" to scaled.width, "h" to scaled.height))
                if (scaled !== bmp) scaled.recycle()
                bmp.recycle()
            }
        } catch (e: Exception) {
            Log.w(TAG, "extract failed: ${e.message}")
        } finally {
            r.release()
        }
        return out
    }
}
