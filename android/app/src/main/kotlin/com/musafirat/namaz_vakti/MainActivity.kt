package com.musafirat.namaz_vakti

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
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
    }
}
