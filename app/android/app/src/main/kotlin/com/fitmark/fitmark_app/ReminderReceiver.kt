package com.fitmark.fitmark_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val body = intent.getStringExtra(NotificationHelper.EXTRA_BODY) ?: "该记一下今天了"
        NotificationHelper.show(context, "刻练 FitMark", body, 2)
    }
}
