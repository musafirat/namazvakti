import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/models.dart';
import '../core/takip.dart';

/// Vakitte telefonu titreşime alma. Asıl iş Android tarafında (SessizMod.kt);
/// burada sadece vakit listesi yazılır ve alarm yeniden kurulur.
class SessizServisi {
  static const _kanal = MethodChannel('namaz_vakti/sessiz');

  static Future<void> planla({
    required List<PrayerDay> days,
    required bool acik,
    required bool ozelGun,
  }) async {
    final anlar = acik && !ozelGun
        ? [for (final t in sessizAnlari(days, DateTime.now())) t.millisecondsSinceEpoch]
        : <int>[];
    final p = await SharedPreferences.getInstance();
    await p.setString('sessizAnlar', jsonEncode(anlar));
    try {
      await _kanal.invokeMethod('kur');
    } on MissingPluginException {
      // Arka plan görevinde kanal yok; Android tarafı bir sonraki alarmda yeni listeyi okur.
    }
  }
}
