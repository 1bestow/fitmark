package com.fitmark.fitmark_app

import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.provider.Settings
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.TextView

/** Android 悬浮小窗：休息时在其他 App 上方显示「返回训练」按钮；需要悬浮窗权限。 */
object OverlayHelper {
    private var view: View? = null
    private var wm: WindowManager? = null

    fun canShow(ctx: Context): Boolean =
        Build.VERSION.SDK_INT < 23 || Settings.canDrawOverlays(ctx)

    fun show(ctx: Context, text: String) {
        try {
            if (!canShow(ctx)) return
            val appCtx = ctx.applicationContext
            val existing = view as? TextView
            if (existing != null) {
                existing.text = text
                return
            }
            val w = appCtx.getSystemService(Context.WINDOW_SERVICE) as WindowManager
            val density = appCtx.resources.displayMetrics.density
            val tv = TextView(appCtx)
            tv.text = text
            tv.setTextColor(Color.WHITE)
            tv.textSize = 13f
            tv.gravity = Gravity.CENTER
            tv.setPadding((14 * density).toInt(), (8 * density).toInt(), (14 * density).toInt(), (8 * density).toInt())
            val bg = GradientDrawable()
            bg.shape = GradientDrawable.RECTANGLE
            bg.cornerRadius = 20 * density
            bg.setColor(Color.parseColor("#F2FF5A1F"))
            tv.background = bg
            tv.elevation = 6 * density
            tv.setOnClickListener {
                try {
                    val i = appCtx.packageManager.getLaunchIntentForPackage(appCtx.packageName)
                    i?.addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or
                            Intent.FLAG_ACTIVITY_REORDER_TO_FRONT
                    )
                    appCtx.startActivity(i)
                } catch (e: Exception) {
                    Log.w("fitmark", "overlay launch failed: ${e.message}")
                }
            }
            val type = if (Build.VERSION.SDK_INT >= 26) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE
            val lp = WindowManager.LayoutParams(
                WindowManager.LayoutParams.WRAP_CONTENT,
                WindowManager.LayoutParams.WRAP_CONTENT,
                type,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
                PixelFormat.TRANSLUCENT
            )
            lp.gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
            lp.y = (56 * density).toInt()
            w.addView(tv, lp)
            wm = w
            view = tv
        } catch (e: Exception) {
            Log.w("fitmark", "overlay show failed: ${e.message}")
        }
    }

    fun hide() {
        try {
            view?.let { wm?.removeView(it) }
        } catch (_: Exception) {
        }
        view = null
        wm = null
    }
}
