import 'package:flutter/services.dart';

/// Android'e özel küçük işler: pil kısıtlaması ve ses tuşları (MainActivity.kt).
class Cihaz {
  static const _kanal = MethodChannel('namaz_vakti/cihaz');
  static void Function(int yon)? _sesTusu;

  static Future<bool> pilKisitlamasiYok() async {
    try {
      return await _kanal.invokeMethod<bool>('pilKisitlamasiYok') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> pilIzniIste() => _kanal.invokeMethod('pilIzniIste');

  /// Ezan sesinin önizlemesi, 15 sn çalar (alarm ses düzeyinde). [uri] yoksa telefonun alarm sesi.
  static Future<void> sesCal([String? uri]) => _kanal.invokeMethod('sesCal', uri);

  /// Telefondan ses dosyası seçtirir; uygulamaya kopyalar. Vazgeçilirse null.
  static Future<(String uri, String ad)?> sesSec() async {
    final m = await _kanal.invokeMapMethod<String, String>('sesSec');
    if (m == null) return null;
    return (m['uri']!, m['ad']!);
  }
  static Future<void> sesDur() => _kanal.invokeMethod('sesDur');

  /// [dinle] null değilse ses tuşları ses yerine bu fonksiyonu çağırır (+1 / -1).
  static Future<void> sesTuslari(void Function(int yon)? dinle) async {
    _sesTusu = dinle;
    _kanal.setMethodCallHandler((c) async {
      if (c.method == 'sesTusu') _sesTusu?.call(c.arguments as int);
    });
    try {
      await _kanal.invokeMethod('sesTuslari', dinle != null);
    } on MissingPluginException {
      // Test ortamı.
    }
  }
}
