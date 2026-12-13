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
                else -> result.notImplemented()
            }
        }
    }
}
