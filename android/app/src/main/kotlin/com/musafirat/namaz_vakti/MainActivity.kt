package com.musafirat.namaz_vakti

import android.annotation.SuppressLint
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.PowerManager
import android.provider.OpenableColumns
import android.provider.Settings
import android.view.KeyEvent
import java.io.File
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

private const val SES_SEC = 4711

class MainActivity : FlutterActivity() {
    private var cihaz: MethodChannel? = null

    /// Zikirmatik açıkken ses tuşları sayaç olarak kullanılır.
    private var sesTuslari = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "namaz_vakti/sessiz")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "kur" -> {
                        SessizMod.kur(this)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        cihaz = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "namaz_vakti/cihaz").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "pilKisitlamasiYok" -> {
                        val pm = getSystemService(POWER_SERVICE) as PowerManager
                        result.success(pm.isIgnoringBatteryOptimizations(packageName))
                    }
                    "pilIzniIste" -> {
                        pilIzniIste()
                        result.success(null)
                    }
                    "sesSec" -> {
                        bekleyenSecim?.success(null)
                        bekleyenSecim = result
                        val i = Intent(Intent.ACTION_OPEN_DOCUMENT)
                            .addCategory(Intent.CATEGORY_OPENABLE)
                            .setType("audio/*")
                        startActivityForResult(i, SES_SEC)
                    }
                    "sesCal" -> {
                        sesDur()
                        val secili = call.arguments as? String
                        val uri = secili?.let { Uri.parse(it) }
                            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                        // Ringtone zil sesi akışında çalar; telefon sessizde ya da titreşimdeyken
                        // duyulmaz. Ezan bildirimi alarm akışında çaldığı için önizleme de öyle.
                        try {
                            zil = MediaPlayer().apply {
                                setAudioAttributes(
                                    AudioAttributes.Builder()
                                        .setUsage(AudioAttributes.USAGE_ALARM)
                                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                                        .build()
                                )
                                setDataSource(this@MainActivity, uri)
                                setOnPreparedListener { it.start() }
                                prepareAsync()
                            }
                            // Önizleme: 15 saniye sonra kendiliğinden susar.
                            window.decorView.postDelayed(susturucu, 15000)
                            result.success(null)
                        } catch (e: Exception) {
                            sesDur()
                            result.error("ses", e.message, null)
                        }
                    }
                    "sesDur" -> {
                        sesDur()
                        result.success(null)
                    }
                    "sesTuslari" -> {
                        sesTuslari = call.arguments == true
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    private var zil: MediaPlayer? = null
    private val susturucu = Runnable { sesDur() }
    private var bekleyenSecim: MethodChannel.Result? = null

    /**
     * Seçilen ses dosyasını uygulamanın kendi klasörüne kopyalar ve bildirim sisteminin
     * okuyabileceği bir content:// adresi döndürür: {uri, ad}.
     */
    @Deprecated("FlutterActivity bu yöntemi kullanıyor")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != SES_SEC) return
        val sonuc = bekleyenSecim ?: return
        bekleyenSecim = null
        val kaynak = data?.data
        if (resultCode != RESULT_OK || kaynak == null) {
            sonuc.success(null)
            return
        }
        try {
            var ad = "Seçilen ses"
            contentResolver.query(kaynak, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
                if (it.moveToFirst()) ad = it.getString(0) ?: ad
            }
            val klasor = File(filesDir, "sesler").apply { mkdirs() }
            // Her vakit ve uyarı ayrı ses kullanabildiği için önceki seçimler silinmez.
            val uzanti = ad.substringAfterLast('.', "mp3").take(5)
            val hedef = File(klasor, "ezan_${System.currentTimeMillis()}.$uzanti")
            contentResolver.openInputStream(kaynak)!!.use { g -> hedef.outputStream().use { g.copyTo(it) } }
            val uri = FileProvider.getUriForFile(this, "$packageName.sesler", hedef)
            // Bildirim sesini sistem çalar; okuma izni verilir.
            for (p in listOf("com.android.systemui", "android")) {
                grantUriPermission(p, uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            sonuc.success(mapOf("uri" to uri.toString(), "ad" to ad.substringBeforeLast('.')))
        } catch (e: Exception) {
            sonuc.error("ses", e.message, null)
        }
    }

    private fun sesDur() {
        window.decorView.removeCallbacks(susturucu)
        zil?.release()
        zil = null
    }

    override fun onPause() {
        sesDur()
        super.onPause()
    }

    @SuppressLint("BatteryLife")
    private fun pilIzniIste() {
        try {
            startActivity(
                Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS)
                    .setData(Uri.parse("package:$packageName"))
            )
        } catch (e: Exception) {
            startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
        }
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (sesTuslari && (keyCode == KeyEvent.KEYCODE_VOLUME_UP || keyCode == KeyEvent.KEYCODE_VOLUME_DOWN)) {
            cihaz?.invokeMethod("sesTusu", if (keyCode == KeyEvent.KEYCODE_VOLUME_UP) 1 else -1)
            return true
        }
        return super.onKeyDown(keyCode, event)
    }
}
