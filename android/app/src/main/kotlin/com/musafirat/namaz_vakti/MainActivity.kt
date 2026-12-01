package com.musafirat.namaz_vakti

import android.annotation.SuppressLint
import android.content.Intent
import android.media.Ringtone
import android.media.RingtoneManager
import android.net.Uri
import android.os.PowerManager
import android.provider.Settings
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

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
                    "sesCal" -> {
                        sesDur()
                        val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                        zil = RingtoneManager.getRingtone(this@MainActivity, uri)?.apply { play() }
                        // Önizleme: 8 saniye sonra kendiliğinden susar.
                        window.decorView.postDelayed({ sesDur() }, 8000)
                        result.success(null)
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

    private var zil: Ringtone? = null

    private fun sesDur() {
        zil?.stop()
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
