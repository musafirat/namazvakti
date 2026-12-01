package com.musafirat.namaz_vakti

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.Build
import org.json.JSONArray

/**
 * Vakit girince telefonu titreşime alır, süre dolunca eski haline döndürür.
 * Vakit listesi ve ayarlar Flutter tarafının SharedPreferences dosyasından okunur;
 * her alarmda bir sonraki kurulduğu için uygulama kapalıyken de zincir devam eder.
 */
object SessizMod {
    const val BASLA = "com.musafirat.namaz_vakti.SESSIZ_BASLA"
    const val BITIR = "com.musafirat.namaz_vakti.SESSIZ_BITIR"

    private fun flutterPrefs(c: Context) =
        c.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

    internal fun durum(c: Context) =
        c.getSharedPreferences("sessiz_mod", Context.MODE_PRIVATE)

    internal fun sureMs(c: Context): Long =
        flutterPrefs(c).getLong("flutter.sessizSure", 20L) * 60_000L

    private fun acik(c: Context) = flutterPrefs(c).getBoolean("flutter.otomatikSessiz", false)

    private fun sonraki(c: Context, after: Long): Long? {
        val raw = flutterPrefs(c).getString("flutter.sessizAnlar", null) ?: return null
        val arr = JSONArray(raw)
        return (0 until arr.length()).map { arr.getLong(it) }.filter { it > after }.minOrNull()
    }

    internal fun pending(c: Context, action: String): PendingIntent =
        PendingIntent.getBroadcast(
            c,
            if (action == BASLA) 7001 else 7002,
            Intent(c, SessizModAlici::class.java).setAction(action),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

    internal fun alarm(c: Context, zaman: Long, pi: PendingIntent) {
        val am = c.getSystemService(AlarmManager::class.java)
        if (Build.VERSION.SDK_INT >= 31 && !am.canScheduleExactAlarms()) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, zaman, pi)
        } else {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, zaman, pi)
        }
    }

    /** Sıradaki vakit için başlangıç alarmını (yeniden) kurar. */
    fun kur(c: Context) {
        val am = c.getSystemService(AlarmManager::class.java)
        val pi = pending(c, BASLA)
        am.cancel(pi)
        if (!acik(c)) return
        val t = sonraki(c, System.currentTimeMillis()) ?: return
        alarm(c, t, pi)
    }
}

class SessizModAlici : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val audio = context.getSystemService(AudioManager::class.java)
        val durum = SessizMod.durum(context)
        when (intent.action) {
            SessizMod.BASLA -> {
                if (audio.ringerMode == AudioManager.RINGER_MODE_NORMAL) {
                    try {
                        audio.ringerMode = AudioManager.RINGER_MODE_VIBRATE
                        durum.edit().putBoolean("biz_aldik", true).apply()
                    } catch (_: SecurityException) {
                        // Rahatsız Etmeyin açıkken izin verilmeyebilir; dokunma.
                    }
                }
                SessizMod.alarm(
                    context,
                    System.currentTimeMillis() + SessizMod.sureMs(context),
                    SessizMod.pending(context, SessizMod.BITIR),
                )
                SessizMod.kur(context)
            }
            SessizMod.BITIR -> {
                // Kullanıcı bu arada sesi kendisi değiştirdiyse dokunma.
                if (durum.getBoolean("biz_aldik", false) &&
                    audio.ringerMode == AudioManager.RINGER_MODE_VIBRATE
                ) {
                    try {
                        audio.ringerMode = AudioManager.RINGER_MODE_NORMAL
                    } catch (_: SecurityException) {
                    }
                }
                durum.edit().putBoolean("biz_aldik", false).apply()
            }
            else -> SessizMod.kur(context) // Açılış ve güncelleme sonrası alarmları yeniden kur.
        }
    }
}
