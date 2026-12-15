package __PACKAGE_NAME__

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class PrayerWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.prayer_widget_layout).apply {
                val city = widgetData.getString("dz_city_name", "Daily Zikr") ?: "Daily Zikr"
                val hijri = widgetData.getString("dz_hijri_date", "") ?: ""
                val nextName = widgetData.getString("dz_next_prayer_name", "Next Prayer") ?: "Next Prayer"
                val nextTime = widgetData.getString("dz_next_prayer_time", "--:--") ?: "--:--"
                val epochMsStr = widgetData.getString("dz_next_prayer_epoch_ms", null)

                val fajr = widgetData.getString("dz_fajr_time", "--") ?: "--"
                val dhuhr = widgetData.getString("dz_dhuhr_time", "--") ?: "--"
                val asr = widgetData.getString("dz_asr_time", "--") ?: "--"
                val maghrib = widgetData.getString("dz_maghrib_time", "--") ?: "--"
                val isha = widgetData.getString("dz_isha_time", "--") ?: "--"

                setTextViewText(R.id.widget_city, city)
                setTextViewText(R.id.widget_hijri, hijri)
                setTextViewText(R.id.widget_next_name, nextName)
                setTextViewText(R.id.widget_next_time, nextTime)
                setTextViewText(
                    R.id.widget_schedule_summary,
                    "Fajr $fajr · Dhuhr $dhuhr · Asr $asr · Maghrib $maghrib · Isha $isha"
                )

                val targetEpochMs = epochMsStr?.toLongOrNull()
                if (targetEpochMs != null && targetEpochMs > System.currentTimeMillis()) {
                    val deltaMs = targetEpochMs - System.currentTimeMillis()
                    setViewVisibility(R.id.widget_countdown, View.VISIBLE)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        setChronometerCountDown(R.id.widget_countdown, true)
                    }
                    setChronometer(
                        R.id.widget_countdown,
                        SystemClock.elapsedRealtime() + deltaMs,
                        null,
                        true
                    )
                } else {
                    setViewVisibility(R.id.widget_countdown, View.GONE)
                }

                val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
                if (launchIntent != null) {
                    val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                    val pendingIntent = PendingIntent.getActivity(context, 0, launchIntent, flags)
                    setOnClickPendingIntent(R.id.widget_root, pendingIntent)
                }
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
