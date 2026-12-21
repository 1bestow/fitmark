package com.fitmark.fitmark_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** 组间休息到点：即使 App 退到后台或锁屏，也由系统闹钟准点发本地通知。 */
class RestAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        NotificationHelper.showRest(context, "休息结束", "该下一组了")
    }
}
