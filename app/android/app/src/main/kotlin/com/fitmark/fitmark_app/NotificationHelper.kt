package com.fitmark.fitmark_app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.util.Log

/** 原生本地通知：即时提示 + 每日固定时间提醒（重启后由 BootReceiver 恢复）。 */
object NotificationHelper {
    private const val CH = "fitmark"
    private const val CH_REST = "fitmark_rest"
    private const val PREFS = "fitmark_prefs"
    const val EXTRA_BODY = "body"

    fun ensureChannel(ctx: Context) {
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            nm.createNotificationChannel(NotificationChannel(CH, "刻练提醒", NotificationManager.IMPORTANCE_DEFAULT))
            val rest = NotificationChannel(CH_REST, "组间休息", NotificationManager.IMPORTANCE_HIGH).apply {
                enableVibration(true)
                vibrationPattern = longArrayOf(0, 400, 200, 400)
                setShowBadge(true)
            }
            nm.createNotificationChannel(rest)
        }
    }

    /** 组间休息到点通知：高优先级 + 响铃/震动，点按回到 App。 */
    fun showRest(ctx: Context, title: String, body: String) {
        try {
            ensureChannel(ctx)
            val pi = PendingIntent.getActivity(
                ctx, 1, Intent(ctx, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val n: Notification = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                Notification.Builder(ctx, CH_REST)
                    .setSmallIcon(android.R.drawable.ic_dialog_info)
                    .setContentTitle(title)
                    .setContentText(body)
                    .setContentIntent(pi)
                    .setAutoCancel(true)
                    .setCategory(Notification.CATEGORY_ALARM)
                    .setDefaults(Notification.DEFAULT_ALL or Notification.DEFAULT_VIBRATE)
                    .build()
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(ctx)
                    .setSmallIcon(android.R.drawable.ic_dialog_info)
                    .setContentTitle(title)
                    .setContentText(body)
                    .setContentIntent(pi)
                    .setAutoCancel(true)
                    .setDefaults(Notification.DEFAULT_ALL or Notification.DEFAULT_VIBRATE)
                    .setPriority(Notification.PRIORITY_HIGH)
                    .build()
            }
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(1002, n)
        } catch (e: Exception) {
            Log.w("fitmark", "rest notify failed: ${e.message}")
        }
    }

    fun restIntent(ctx: Context): PendingIntent {
        val intent = Intent(ctx, RestAlarmReceiver::class.java).setAction("com.fitmark.fitmark_app.REST_DONE")
        return PendingIntent.getBroadcast(
            ctx, 8, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    /** 用系统闹钟在 seconds 秒后触发通知；后台/锁屏也能准点。 */
    fun scheduleRest(ctx: Context, seconds: Int, title: String, body: String) {
        try {
            ensureChannel(ctx)
            val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val triggerAt = android.os.SystemClock.elapsedRealtime() + seconds * 1000L
            val pi = restIntent(ctx)
            val exact = android.os.Build.VERSION.SDK_INT < 31 || am.canScheduleExactAlarms()
            if (exact) {
                am.setExactAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pi)
            } else {
                am.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pi)
            }
        } catch (e: Exception) {
            Log.w("fitmark", "rest schedule failed: ${e.message}")
        }
    }

    fun cancelRest(ctx: Context) {
        try {
            val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            am.cancel(restIntent(ctx))
        } catch (_: Exception) {
        }
    }

    fun show(ctx: Context, title: String, body: String, id: Int = 1) {
        try {
            ensureChannel(ctx)
            val pi = PendingIntent.getActivity(
                ctx, 0, Intent(ctx, MainActivity::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val n: Notification = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                Notification.Builder(ctx, CH)
                    .setSmallIcon(android.R.drawable.ic_dialog_info)
                    .setContentTitle(title)
                    .setContentText(body)
                    .setContentIntent(pi)
                    .setAutoCancel(true)
                    .build()
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(ctx)
                    .setSmallIcon(android.R.drawable.ic_dialog_info)
                    .setContentTitle(title)
                    .setContentText(body)
                    .setContentIntent(pi)
                    .setAutoCancel(true)
                    .setPriority(Notification.PRIORITY_DEFAULT)
                    .build()
            }
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(id, n)
        } catch (e: Exception) {
            Log.w("fitmark", "notify failed: ${e.message}")
        }
    }

    fun dailyIntent(ctx: Context): PendingIntent {
        val intent = Intent(ctx, ReminderReceiver::class.java).putExtra(EXTRA_BODY, "今天的三线还没收口")
        return PendingIntent.getBroadcast(
            ctx, 7, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    fun scheduleDaily(ctx: Context, hour: Int, minute: Int, body: String) {
        try {
            ensureChannel(ctx)
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putInt("h", hour).putInt("m", minute).putString("b", body).apply()
            val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val cal = java.util.Calendar.getInstance()
            cal.set(java.util.Calendar.HOUR_OF_DAY, hour)
            cal.set(java.util.Calendar.MINUTE, minute)
            cal.set(java.util.Calendar.SECOND, 0)
            if (cal.timeInMillis <= System.currentTimeMillis()) {
                cal.add(java.util.Calendar.DAY_OF_YEAR, 1)
            }
            val intent = Intent(ctx, ReminderReceiver::class.java).putExtra(EXTRA_BODY, body)
            val pi = PendingIntent.getBroadcast(
                ctx, 7, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            am.setInexactRepeating(AlarmManager.RTC_WAKEUP, cal.timeInMillis, AlarmManager.INTERVAL_DAY, pi)
        } catch (e: Exception) {
            Log.w("fitmark", "schedule failed: ${e.message}")
        }
    }

    fun restoreDaily(ctx: Context) {
        val sp = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (sp.contains("h")) {
            scheduleDaily(ctx, sp.getInt("h", 21), sp.getInt("m", 0), sp.getString("b", "今天的三线还没收口") ?: "")
        }
    }
}
