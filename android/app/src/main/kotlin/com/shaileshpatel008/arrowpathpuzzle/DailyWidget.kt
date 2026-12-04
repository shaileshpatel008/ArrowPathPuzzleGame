package com.shaileshpatel008.arrowpathpuzzle

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/**
 * Home-screen widget: is today's daily puzzle solved, and the streak.
 * The app stores the facts and the texts (in the player's language) with
 * [save]; the widget works out "today" itself, so it is right after
 * midnight even when the app has not run.
 */
class DailyWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        ids.forEach { manager.updateAppWidget(it, views(context)) }
        scheduleMidnight(context)
    }

    companion object {
        private const val PREFS = "arrowpath_widget"

        fun save(context: Context, data: Map<String, Any?>) {
            val e = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            data.forEach { (k, v) ->
                when (v) {
                    is String -> e.putString(k, v)
                    is Int -> e.putInt(k, v)
                    null -> e.remove(k)
                }
            }
            e.apply()
            refresh(context)
        }

        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, DailyWidget::class.java))
            if (ids.isEmpty()) return
            ids.forEach { manager.updateAppWidget(it, views(context)) }
            scheduleMidnight(context)
        }

        private fun dayKey(offset: Int): String {
            val c = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, offset) }
            return SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date(c.timeInMillis))
        }

        private fun views(context: Context): RemoteViews {
            val p = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val solved = p.getString("solved", null)
            val today = dayKey(0)
            val done = solved == today
            val alive = done || solved == dayKey(-1)
            val streak = if (alive) p.getInt("streak", 0) else 0
            val v = RemoteViews(context.packageName, R.layout.daily_widget)
            p.getString("title", null)?.let { v.setTextViewText(R.id.widget_title, it) }
            (if (done) p.getString("done", null) else p.getString("ready", null))
                ?.let { v.setTextViewText(R.id.widget_status, it) }
            (if (done) p.getString("open", null) else p.getString("play", null))
                ?.let { v.setTextViewText(R.id.widget_button, it) }
            val streakText = p.getString("streakText", null)
            if (streak > 0 && streakText != null) {
                v.setTextViewText(R.id.widget_streak, streakText.replace("{n}", "$streak"))
                v.setViewVisibility(R.id.widget_streak, View.VISIBLE)
            } else {
                v.setViewVisibility(R.id.widget_streak, View.GONE)
            }
            val open = Intent(context, MainActivity::class.java)
                .setAction(Intent.ACTION_VIEW)
                .setData(Uri.parse("arrowpath://daily"))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            val pending = PendingIntent.getActivity(
                context, 0, open,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            v.setOnClickPendingIntent(R.id.widget_root, pending)
            v.setOnClickPendingIntent(R.id.widget_button, pending)
            return v
        }

        /** Redraw just after midnight, when a new puzzle arrives. */
        private fun scheduleMidnight(context: Context) {
            val alarms = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val ids = AppWidgetManager.getInstance(context)
                .getAppWidgetIds(ComponentName(context, DailyWidget::class.java))
            val update = Intent(context, DailyWidget::class.java)
                .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
            val pending = PendingIntent.getBroadcast(
                context, 1, update,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val midnight = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_YEAR, 1)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 1)
                set(Calendar.SECOND, 0)
            }
            alarms.set(AlarmManager.RTC, midnight.timeInMillis, pending)
        }
    }
}
