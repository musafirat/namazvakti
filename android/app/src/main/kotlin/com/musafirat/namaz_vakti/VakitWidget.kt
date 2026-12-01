package com.musafirat.namaz_vakti

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Typeface
import android.os.SystemClock
import android.text.SpannableString
import android.text.style.StyleSpan
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import java.util.Calendar

/** Uygulamanın kaydettiği vakit listesi: [ad, epochMs] çiftleri, zamana göre sıralı. */
private fun olaylar(data: SharedPreferences): List<Pair<String, Long>> {
    val raw = data.getString("olaylar", null) ?: return emptyList()
    val arr = JSONArray(raw)
    return (0 until arr.length()).map {
        val e = arr.getJSONArray(it)
        e.getString(0) to e.getLong(1)
    }
}

private fun saat(ms: Long): String {
    val c = Calendar.getInstance().apply { timeInMillis = ms }
    return "%02d:%02d".format(c.get(Calendar.HOUR_OF_DAY), c.get(Calendar.MINUTE))
}

private fun ayniGun(a: Long, b: Long): Boolean {
    val x = Calendar.getInstance().apply { timeInMillis = a }
    val y = Calendar.getInstance().apply { timeInMillis = b }
    return x.get(Calendar.YEAR) == y.get(Calendar.YEAR) &&
        x.get(Calendar.DAY_OF_YEAR) == y.get(Calendar.DAY_OF_YEAR)
}

/** Başlığı ve Android'in kendi geri sayım sayacını ayarlar. */
private fun sayaciKur(context: Context, views: RemoteViews, list: List<Pair<String, Long>>) {
    val now = System.currentTimeMillis()
    val sirada = list.firstOrNull { it.second > now }
    if (sirada == null) {
        views.setTextViewText(R.id.baslik, "Uygulamayı açın")
        views.setChronometer(R.id.sayac, SystemClock.elapsedRealtime(), "--:--", false)
        return
    }
    views.setTextViewText(R.id.baslik, "${sirada.first} vaktine kalan")
    val base = SystemClock.elapsedRealtime() + (sirada.second - now)
    views.setChronometer(R.id.sayac, base, null, true)
    views.setChronometerCountDown(R.id.sayac, true)

    val intent = Intent(context, MainActivity::class.java)
    val pi = PendingIntent.getActivity(
        context, 0, intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    )
    views.setOnClickPendingIntent(R.id.kok, pi)
}

class KucukWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val list = olaylar(widgetData)
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.kucuk_widget)
            sayaciKur(context, views, list)
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}

class BuyukWidget : HomeWidgetProvider() {
    private val adIds = intArrayOf(R.id.ad0, R.id.ad1, R.id.ad2, R.id.ad3, R.id.ad4, R.id.ad5)
    private val saatIds = intArrayOf(R.id.saat0, R.id.saat1, R.id.saat2, R.id.saat3, R.id.saat4, R.id.saat5)

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val list = olaylar(widgetData)
        val now = System.currentTimeMillis()
        val bugun = list.filter { ayniGun(it.second, now) }.take(6)
        val sirada = list.firstOrNull { it.second > now }
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.buyuk_widget)
            views.setTextViewText(R.id.konum, widgetData.getString("konum", "") ?: "")
            sayaciKur(context, views, list)
            for (i in 0 until 6) {
                val v = bugun.getOrNull(i)
                val vurgula = v != null && v == sirada
                views.setTextViewText(adIds[i], v?.first ?: "")
                val metin = SpannableString(v?.let { saat(it.second) } ?: "")
                if (vurgula) metin.setSpan(StyleSpan(Typeface.BOLD_ITALIC), 0, metin.length, 0)
                views.setTextViewText(saatIds[i], metin)
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
