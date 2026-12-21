package com.fitmark.fitmark_app

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channel = "fitmark/notif"
    private val motionChannel = "fitmark/motion"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        NotificationHelper.ensureChannel(applicationContext)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestPermission" -> {
                    if (Build.VERSION.SDK_INT >= 33 &&
                        checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
                    ) {
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1001)
                    }
                    result.success(true)
                }
                "show" -> {
                    NotificationHelper.show(applicationContext, call.argument<String>("t") ?: "", call.argument<String>("b") ?: "")
                    result.success(true)
                }
                "daily" -> {
                    NotificationHelper.scheduleDaily(
                        applicationContext,
                        call.argument<Int>("h") ?: 21,
                        call.argument<Int>("m") ?: 0,
                        call.argument<String>("b") ?: ""
                    )
                    result.success(true)
                }
                "cancelAll" -> {
                    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                    nm.cancelAll()
                    val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
                    am.cancel(NotificationHelper.dailyIntent(applicationContext))
                    NotificationHelper.cancelRest(applicationContext)
                    result.success(true)
                }
                "scheduleRest" -> {
                    NotificationHelper.scheduleRest(
                        applicationContext,
                        call.argument<Int>("sec") ?: 90,
                        call.argument<String>("t") ?: "休息结束",
                        call.argument<String>("b") ?: "该下一组了"
                    )
                    result.success(true)
                }
                "cancelRest" -> {
                    NotificationHelper.cancelRest(applicationContext)
                    result.success(true)
                }
                "overlayShow" -> {
                    val text = call.argument<String>("text") ?: "刻练 · 休息中"
                    OverlayHelper.show(applicationContext, text)
                    result.success(OverlayHelper.canShow(applicationContext))
                }
                "overlayHide" -> {
                    OverlayHelper.hide()
                    result.success(true)
                }
                "hasOverlay" -> result.success(OverlayHelper.canShow(applicationContext))
                "requestOverlay" -> {
                    if (!OverlayHelper.canShow(applicationContext) && Build.VERSION.SDK_INT >= 23) {
                        try {
                            val i = android.content.Intent(
                                android.provider.Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                android.net.Uri.parse("package:$packageName")
                            )
                            i.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(i)
                        } catch (e: Exception) {
                        }
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, motionChannel).setMethodCallHandler { call, result ->
            when (call.method) {
                "probe" -> {
                    val path = call.argument<String>("path")
                    if (path == null) {
                        result.error("no_path", "缺少视频路径", null)
                    } else {
                        result.success(MotionFrames.probe(path))
                    }
                }
                "frames" -> {
                    val path = call.argument<String>("path")
                    val times = call.argument<List<Number>>("times")?.map { it.toLong() } ?: emptyList()
                    val maxW = call.argument<Int>("maxW") ?: 480
                    if (path == null) {
                        result.error("no_path", "缺少视频路径", null)
                    } else {
                        Thread {
                            val frames = MotionFrames.extract(applicationContext, path, times, maxW)
                            runOnUiThread { result.success(frames) }
                        }.start()
                    }
                }
                "clearCache" -> {
                    result.success(true)
                }
                "encodeFrames" -> {
                    val frames = call.argument<List<String>>("frames") ?: emptyList()
                    val fps = call.argument<Int>("fps") ?: 5
                    val outPath = call.argument<String>("outPath") ?: ""
                    if (outPath.isEmpty()) {
                        result.error("no_out", "缺少输出路径", null)
                    } else {
                        Thread {
                            val ok = MotionEncoder.encode(frames, fps, outPath)
                            runOnUiThread { result.success(ok) }
                        }.start()
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
