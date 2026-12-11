package com.fitmark.fitmark_app

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channel = "fitmark/notif"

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
    }
}
