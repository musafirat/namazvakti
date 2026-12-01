import 'dart:convert';

import 'package:home_widget/home_widget.dart';

import '../core/icerik.dart';
import '../core/models.dart';
import '../core/schedule.dart';
import '../core/tarih.dart';

/// Ana ekran widget'larına vakitleri gönderir. Widget'lar geri sayımı
/// Android'in kendi sayacıyla yapar, her vakitte ve gece yarısı yenilenir.
class WidgetServisi {
  static const _saglayicilar = [
    'com.musafirat.namaz_vakti.KucukWidget',
    'com.musafirat.namaz_vakti.BuyukWidget',
    'com.musafirat.namaz_vakti.AyetWidget',
  ];

  static Future<void> guncelle(List<PrayerDay> days, Konum? konum,
      {String tema = 'acik', Icerik? icerik}) async {
    final now = DateTime.now();
    final limit = now.add(const Duration(days: 8));
    final olaylar = tumVakitler(days)
        .where((a) => a.time.isAfter(now.subtract(const Duration(days: 1))) &&
            a.time.isBefore(limit))
        .toList();
    await HomeWidget.saveWidgetData<String>(
      'olaylar',
      jsonEncode([
        for (final a in olaylar)
          () {
            final m = icerik?.sec(a.vakit, a.time);
            return [
              a.vakit.ad,
              a.time.millisecondsSinceEpoch,
              yonelme(a.vakit.ad),
              hedefYazi(a.vakit),
              m?.metin ?? '',
              m?.kaynak ?? '',
            ];
          }(),
      ]),
    );
    await HomeWidget.saveWidgetData<String>('ilce', konum?.ilceAd ?? '');
    await HomeWidget.saveWidgetData<String>('tema', tema);

    final guncellemeler = <DateTime>{
      for (final a in olaylar) a.time,
      for (var i = 1; i <= 8; i++) DateTime(now.year, now.month, now.day + i),
    }.where((t) => t.isAfter(now)).toList()
      ..sort();
    for (final ad in _saglayicilar) {
      try {
        await HomeWidget.updateWidget(qualifiedAndroidName: ad);
        await HomeWidget.scheduleWidgetUpdates(guncellemeler, qualifiedAndroidName: ad);
      } catch (_) {
        // Widget eklenmemişse ya da platform desteklemiyorsa sorun değil.
      }
    }
  }
}
