package com.musafirat.namaz_vakti

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.os.SystemClock
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import java.util.Calendar

/**
 * Uygulamanın kaydettiği vakit listesi, zamana göre sıralı. Her öğe:
 * [ad, epochMs, "Akşam'a", "Akşam ezanına", metin, kaynak]
 */
private class Olay(val ad: String, val ms: Long, val yonelme: String, val baslik: String, val metin: String, val kaynak: String)

private fun olaylar(data: SharedPreferences): List<Olay> {
    val raw = data.getString("olaylar", null) ?: return emptyList()
    val arr = JSONArray(raw)
    return (0 until arr.length()).map {
        val e = arr.getJSONArray(it)
        val ad = e.getString(0)
        Olay(
            ad, e.getLong(1),
            e.optString(2, ad), e.optString(3, "$ad vaktine"),
            e.optString(4, ""), e.optString(5, ""),
        )
    }
}

private fun saat(ms: Long): String {
    val c = Calendar.getInstance().apply { timeInMillis = ms }
    return "%02d:%02d".format(c.get(Calendar.HOUR_OF_DAY), c.get(Calendar.MINUTE))
}

private val aylar = arrayOf("Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık")

private fun gunAy(ms: Long): String {
    val c = Calendar.getInstance().apply { timeInMillis = ms }
    return "${c.get(Calendar.DAY_OF_MONTH)} ${aylar[c.get(Calendar.MONTH)]}"
}

private fun ayniGun(a: Long, b: Long): Boolean {
    val x = Calendar.getInstance().apply { timeInMillis = a }
    val y = Calendar.getInstance().apply { timeInMillis = b }
    return x.get(Calendar.YEAR) == y.get(Calendar.YEAR) &&
        x.get(Calendar.DAY_OF_YEAR) == y.get(Calendar.DAY_OF_YEAR)
}

/** Tasarımdaki açık ve koyu widget renkleri. */
private class Renkler(koyu: Boolean) {
    val zemin = if (koyu) R.drawable.widget_koyu else R.drawable.widget_acik
    val hucre = if (koyu) R.drawable.hucre_koyu else R.drawable.hucre_acik
    val yazi = Color.parseColor(if (koyu) "#FFFFFF" else "#1B2421")
    val soluk = Color.parseColor(if (koyu) "#CFE3E0" else "#5B6661")
    val vurgu = Color.parseColor(if (koyu) "#E8B25C" else "#12544F")
    val gecmis = Color.parseColor(if (koyu) "#9FBDB9" else "#6E7873")
    val metin = Color.parseColor(if (koyu) "#F1E9DA" else "#2A2620")
    val kaynak = Color.parseColor(if (koyu) "#E8B25C" else "#6B5636")
}

private fun renkler(data: SharedPreferences) = Renkler(data.getString("tema", "acik") == "koyu")

/** Android'in kendi geri sayım sayacını kurar ve dokununca uygulamayı açar. */
private fun sayaciKur(context: Context, views: RemoteViews, sirada: Olay?) {
    val now = System.currentTimeMillis()
    if (sirada == null) {
        views.setChronometer(R.id.sayac, SystemClock.elapsedRealtime(), "--:--", false)
    } else {
        views.setChronometer(R.id.sayac, SystemClock.elapsedRealtime() + (sirada.ms - now), null, true)
        views.setChronometerCountDown(R.id.sayac, true)
    }
    val pi = PendingIntent.getActivity(
        context, 0, Intent(context, MainActivity::class.java),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    )
    views.setOnClickPendingIntent(R.id.kok, pi)
}

/** Küçük (2×2): "Akşam'a", sayaç, vakit saati, ilçe. */
class KucukWidget : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        val now = System.currentTimeMillis()
        val sirada = olaylar(widgetData).firstOrNull { it.ms > now }
        val r = renkler(widgetData)
        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.kucuk_widget)
            v.setInt(R.id.kok, "setBackgroundResource", r.zemin)
            v.setTextViewText(R.id.baslik, sirada?.yonelme ?: "Uygulamayı açın")
            v.setTextColor(R.id.baslik, r.soluk)
            v.setTextColor(R.id.sayac, r.yazi)
            v.setTextViewText(R.id.saat, sirada?.let { saat(it.ms) } ?: "")
            v.setTextColor(R.id.saat, r.vurgu)
            v.setTextViewText(R.id.konum, widgetData.getString("ilce", "") ?: "")
            v.setTextColor(R.id.konum, r.soluk)
            sayaciKur(context, v, sirada)
            appWidgetManager.updateAppWidget(id, v)
        }
    }
}

/** Büyük (4×2): başlık, sayaç ve günün altı vakti; içinde bulunulan vakit vurgulu. */
class BuyukWidget : HomeWidgetProvider() {
    private val hucreIds = intArrayOf(R.id.hucre0, R.id.hucre1, R.id.hucre2, R.id.hucre3, R.id.hucre4, R.id.hucre5)
    private val adIds = intArrayOf(R.id.ad0, R.id.ad1, R.id.ad2, R.id.ad3, R.id.ad4, R.id.ad5)
    private val saatIds = intArrayOf(R.id.saat0, R.id.saat1, R.id.saat2, R.id.saat3, R.id.saat4, R.id.saat5)

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        val list = olaylar(widgetData)
        val now = System.currentTimeMillis()
        val bugun = list.filter { ayniGun(it.ms, now) }.take(6)
        val sirada = list.firstOrNull { it.ms > now }
        val mevcut = list.lastOrNull { it.ms <= now }
        val r = renkler(widgetData)
        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.buyuk_widget)
            v.setInt(R.id.kok, "setBackgroundResource", r.zemin)
            v.setTextViewText(R.id.konum, "${widgetData.getString("ilce", "")} · ${gunAy(now)}")
            v.setTextColor(R.id.konum, r.soluk)
            v.setTextViewText(R.id.baslik, sirada?.baslik ?: "Uygulamayı açın")
            v.setTextColor(R.id.baslik, r.yazi)
            v.setTextColor(R.id.sayac, r.vurgu)
            sayaciKur(context, v, sirada)
            for (i in 0 until 6) {
                val o = bugun.getOrNull(i)
                val simdi = o != null && mevcut != null && o.ms == mevcut.ms
                val renk = when {
                    simdi -> r.vurgu
                    o != null && o.ms <= now -> r.gecmis
                    else -> r.yazi
                }
                v.setInt(hucreIds[i], "setBackgroundResource", if (simdi) r.hucre else 0)
                v.setTextViewText(adIds[i], o?.ad ?: "")
                v.setTextViewText(saatIds[i], o?.let { saat(it.ms) } ?: "")
                v.setTextColor(adIds[i], renk)
                v.setTextColor(saatIds[i], renk)
            }
            appWidgetManager.updateAppWidget(id, v)
        }
    }
}

/** Ayetli (4×3): sayaç ve içinde bulunulan vaktin ayeti/hadisi. */
class AyetWidget : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        val list = olaylar(widgetData)
        val now = System.currentTimeMillis()
        val sirada = list.firstOrNull { it.ms > now }
        val mevcut = list.lastOrNull { it.ms <= now }
        val r = renkler(widgetData)
        for (id in appWidgetIds) {
            val v = RemoteViews(context.packageName, R.layout.ayet_widget)
            v.setInt(R.id.kok, "setBackgroundResource", r.zemin)
            v.setTextViewText(R.id.baslik, sirada?.baslik ?: "Uygulamayı açın")
            v.setTextColor(R.id.baslik, r.yazi)
            v.setTextColor(R.id.sayac, r.vurgu)
            val m = mevcut?.metin ?: ""
            v.setTextViewText(R.id.metin, if (m.isEmpty()) "" else "“$m”")
            v.setTextColor(R.id.metin, r.metin)
            v.setTextViewText(R.id.kaynak, mevcut?.kaynak ?: "")
            v.setTextColor(R.id.kaynak, r.kaynak)
            sayaciKur(context, v, sirada)
            appWidgetManager.updateAppWidget(id, v)
        }
    }
}
