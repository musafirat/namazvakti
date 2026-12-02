// README ve sürüm notlarındaki ekran görüntülerini üretir:
//   EKRAN=1 TZ=Europe/Istanbul flutter test test/ekran_goruntusu_test.dart --update-goldens
// Görüntüler docs/ekranlar/ klasörüne yazılır. EKRAN tanımlı değilse atlanır.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaz_vakti/screens/hakkinda.dart';
import 'package:namaz_vakti/screens/sureler_ekrani.dart';
import 'package:namaz_vakti/core/gunluk.dart';
import 'package:namaz_vakti/screens/sozluk_ekrani.dart';
import 'package:namaz_vakti/screens/yemek_ekrani.dart';
import 'package:namaz_vakti/screens/bildirim_ayarlari.dart';
import 'package:namaz_vakti/screens/imsakiye.dart';
import 'package:namaz_vakti/screens/kabuk.dart';
import 'package:namaz_vakti/screens/ozel_gun_ekrani.dart';
import 'package:namaz_vakti/screens/seyahat_ekrani.dart';
import 'package:namaz_vakti/screens/zikirmatik.dart';
import 'package:namaz_vakti/services/store.dart';
import 'package:namaz_vakti/ui/tema.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _iki(int n) => n.toString().padLeft(2, '0');

Future<void> _font(String aile, List<String> dosyalar) async {
  final f = FontLoader(aile);
  for (final d in dosyalar) {
    f.addFont(Future.value(ByteData.sublistView(File(d).readAsBytesSync())));
  }
  await f.load();
}

Yemek _yemek() => Yemekler.fromJson(File('assets/yemekler.json').readAsStringSync()).liste.first;

Map<String, dynamic> _sure(int no) => ((jsonDecode(File('assets/sureler.json').readAsStringSync())
        as Map<String, dynamic>)['sureler'] as List)
    .firstWhere((s) => s['no'] == no) as Map<String, dynamic>;

void main() {
  setUpAll(() async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    await _font('Manrope', [for (final w in [400, 500, 600, 700, 800]) 'assets/fonts/Manrope-$w.ttf']);
    await _font('AmiriQuran', ['assets/fonts/AmiriQuran-Regular.ttf']);
    final flutter = Platform.environment['FLUTTER_ROOT']!;
    await _font('MaterialIcons', ['$flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  });

  Future<Store> hazirla({bool ozelAktif = true}) async {
    final now = DateTime.now();
    final bugun = DateTime(now.year, now.month, now.day);
    final ham = [
      for (var i = 0; i < 30; i++)
        () {
          final d = bugun.add(Duration(days: i));
          return {
            'MiladiTarihKisa': '${_iki(d.day)}.${_iki(d.month)}.${d.year}',
            'HicriTarihUzun': '${21 + i > 29 ? i - 8 : 21 + i} ${21 + i > 29 ? 'Recep' : 'Cemaziyelahir'} 1448',
            'Imsak': '06:${_iki(30 + i ~/ 6)}', 'Gunes': '08:${_iki(i ~/ 4)}', 'Ogle': '12:58',
            'Ikindi': '15:${_iki(20 + i ~/ 5)}', 'Aksam': '17:${_iki(37 + i ~/ 6)}', 'Yatsi': '19:${_iki(3 + i ~/ 6)}',
          };
        }(),
    ];
    String g(int geri) => () {
          final d = bugun.subtract(Duration(days: geri));
          return '${d.year}-${_iki(d.month)}-${_iki(d.day)}';
        }();
    SharedPreferences.setMockInitialValues({
      'flutter.onboarded': true,
      'flutter.cinsiyet': 'kadin',
      'flutter.konum': jsonEncode({
        'ulkeId': 2, 'sehirId': 539, 'ilceId': 9541, 'sehir': 'İSTANBUL', 'ilce': 'ÜSKÜDAR',
        'enlem': 41.02, 'boylam': 29.01,
      }),
      'flutter.vakitler': jsonEncode(ham),
      'flutter.sonGuncelleme': now.toIso8601String(),
      'flutter.vakitAyarlari': jsonEncode({
        'imsak': {'mod': 'ezan', 'onceden': 30},
        'aksam': {'mod': 'ezan', 'onceden': 15, 'ses': 'android.resource://com.musafirat.namaz_vakti/raw/dergah',
          'sesAd': 'Dergâh eşiği', 'oncedenMod': 'ezan',
          'oncedenSes': 'android.resource://com.musafirat.namaz_vakti/raw/bip', 'oncedenSesAd': 'Bip bip'},
        'yatsi': {'mod': 'sessiz', 'onceden': 5},
      }),
      'flutter.ozelGunler': jsonEncode([
        {'start': bugun.subtract(const Duration(days: 64)).toIso8601String(),
         'end': bugun.subtract(const Duration(days: 58)).toIso8601String()},
        {'start': bugun.subtract(const Duration(days: 34)).toIso8601String(),
         'end': bugun.subtract(const Duration(days: 28)).toIso8601String()},
        if (ozelAktif) {'start': bugun.subtract(const Duration(days: 3)).toIso8601String(), 'end': null},
      ]),
      'flutter.namazKaydi': jsonEncode({
        g(6): ['imsak', 'ogle', 'ikindi', 'aksam', 'yatsi'],
        g(5): ['ogle', 'ikindi', 'aksam', 'yatsi', 'k:imsak'],
        g(4): ['imsak', 'ogle', 'aksam', 'yatsi', 'k:ikindi'],
        g(0): ['imsak', 'ogle'],
      }),
      'flutter.kaza': jsonEncode({'imsak': 212, 'ogle': 208, 'ikindi': 215, 'aksam': 198, 'yatsi': 210, 'vitir': 205}),
      'flutter.kazaKilinan': jsonEncode({'${now.year}-${_iki(now.month)}': 42}),
      'flutter.kazaOruc': 4,
      'flutter.kazaOrucTutulan': 2,
      'flutter.nafilePztPer': true,
      'flutter.zikirSayi': 12,
      'flutter.zikirToplam': 1012,
    });
    return Store.open();
  }

  final ekranlar = <(String, bool, Widget Function(Store), Future<void> Function(WidgetTester)?)>[
    ('ana_ekran', false, (s) => Kabuk(store: s), null),
    ('ana_ekran_koyu', true, (s) => Kabuk(store: s), null),
    ('ana_ekran_alt', false, (s) => Kabuk(store: s), (t) => t.drag(find.byType(ListView).first, const Offset(0, -700))),
    ('takip_namaz', false, (s) => Kabuk(store: s), (t) => t.tap(find.text('Takip'))),
    ('takip_kaza', false, (s) => Kabuk(store: s), (t) async {
      await t.tap(find.text('Takip'));
      await t.pump();
      await t.tap(find.text('Kaza').first);
    }),
    ('takip_oruc', false, (s) => Kabuk(store: s), (t) async {
      await t.tap(find.text('Takip'));
      await t.pump();
      await t.tap(find.text('Oruç').first);
    }),
    ('daha_fazla', false, (s) => Kabuk(store: s), (t) => t.tap(find.text('Daha fazla'))),
    ('bildirimler', false, (s) => BildirimAyarlari(store: s), (t) => t.tap(find.text('Akşam'))),
    ('ozel_gun', false, (s) => OzelGunEkrani(store: s), null),
    ('seyahat', false, (s) => SeyahatEkrani(store: s), null),
    ('imsakiye', false, (s) => Imsakiye(store: s), null),
    ('zikirmatik', true, (s) => const Zikirmatik(), null),
    ('hakkinda', false, (s) => const Hakkinda(), null),
    ('sureler', false, (s) => const SurelerEkrani(), null),
    ('sure_yasin', false, (s) => SureEkrani(sure: _sure(36)), null),
    ('sozluk', false, (s) => const SozlukEkrani(), null),
    ('gunun_yemegi', false, (s) => YemekEkrani(yemek: _yemek()), null),
  ];

  for (final (ad, koyu, ekran, islem) in ekranlar) {
    testWidgets(ad, skip: Platform.environment['EKRAN'] == null, (t) async {
      t.view.physicalSize = const Size(390 * 2, 844 * 2);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      for (final k in ['namaz_vakti/cihaz', 'namaz_vakti/sessiz', 'dexterous.com/flutter/local_notifications', 'home_widget', 'flutter_timezone']) {
        t.binding.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannel(k), (c) async => c.method == 'initialize' ? true : null);
      }
      final s = await hazirla(ozelAktif: !ad.startsWith('takip'));
      await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: tema(Brightness.light),
        darkTheme: tema(Brightness.dark),
        themeMode: koyu ? ThemeMode.dark : ThemeMode.light,
        home: ekran(s),
      ));
      await t.pump(const Duration(milliseconds: 200));
      if (islem != null) {
        await islem(t);
        await t.pump(const Duration(seconds: 2));
      }
      // Görseller testte kendiliğinden yüklenmez.
      await t.runAsync(() async {
        for (final e in find.byType(Image).evaluate()) {
          await precacheImage((e.widget as Image).image, e);
        }
      });
      await t.pump();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('../docs/ekranlar/$ad.png'));
      await t.pumpWidget(const SizedBox());
    });
  }
}
