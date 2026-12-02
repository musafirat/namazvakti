import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:namaz_vakti/screens/ana_ekran.dart';
import 'package:namaz_vakti/screens/bildirim_ayarlari.dart';
import 'package:namaz_vakti/screens/daha_fazla.dart';
import 'package:namaz_vakti/screens/hicri_takvim.dart';
import 'package:namaz_vakti/screens/ilk_kurulum.dart';
import 'package:namaz_vakti/screens/imsakiye.dart';
import 'package:namaz_vakti/screens/ozel_gun_ekrani.dart';
import 'package:namaz_vakti/screens/seyahat_ekrani.dart';
import 'package:namaz_vakti/screens/sozluk_ekrani.dart';
import 'package:namaz_vakti/screens/takip_ekrani.dart';
import 'package:namaz_vakti/screens/zikirmatik.dart';
import 'package:namaz_vakti/services/store.dart';
import 'package:namaz_vakti/ui/tema.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tasarımdaki telefon boyutunda (390×844) her ekranın taşmadan çizildiğini denetler.
void main() {
  setUpAll(() async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final f = FontLoader('Manrope');
    for (final w in [400, 500, 600, 700, 800]) {
      f.addFont(Future.value(ByteData.sublistView(File('assets/fonts/Manrope-$w.ttf').readAsBytesSync())));
    }
    await f.load();
  });

  Future<Store> hazirla({bool kadin = true}) async {
    final now = DateTime.now();
    String iki(int n) => n.toString().padLeft(2, '0');
    final ham = [
      for (var i = 0; i < 30; i++)
        () {
          final d = DateTime(now.year, now.month, now.day + i);
          return {
            'MiladiTarihKisa': '${iki(d.day)}.${iki(d.month)}.${d.year}',
            'HicriTarihUzun': '${(i % 29) + 1} Cemaziyelahir 1448',
            'Imsak': '06:35', 'Gunes': '08:06', 'Ogle': '12:58',
            'Ikindi': '15:22', 'Aksam': '17:40', 'Yatsi': '19:06',
          };
        }(),
    ];
    SharedPreferences.setMockInitialValues({
      'flutter.onboarded': true,
      'flutter.cinsiyet': kadin ? 'kadin' : 'erkek',
      'flutter.konum': jsonEncode({
        'ulkeId': 2, 'sehirId': 539, 'ilceId': 9541, 'sehir': 'İSTANBUL', 'ilce': 'ÜSKÜDAR',
        'enlem': 41.02, 'boylam': 29.01,
      }),
      'flutter.vakitler': jsonEncode(ham),
      'flutter.ozelGunler': jsonEncode([
        {'start': DateTime(now.year, now.month, now.day - 40).toIso8601String(),
         'end': DateTime(now.year, now.month, now.day - 34).toIso8601String()},
        {'start': DateTime(now.year, now.month, now.day - 3).toIso8601String(), 'end': null},
      ]),
      'flutter.namazKaydi': jsonEncode({}),
      'flutter.kaza': jsonEncode({'imsak': 120, 'ogle': 1000, 'vitir': 5}),
    });
    return Store.open();
  }

  for (final koyu in [false, true]) {
    final ekranlar = <String, Widget Function(Store)>{
      'kurulum': (s) => IlkKurulum(store: s, bitti: () {}),
      'takip': (s) => TakipEkrani(store: s),
      'daha fazla': (s) => DahaFazla(store: s),
      'imsakiye': (s) => Imsakiye(store: s),
      'özel gün': (s) => OzelGunEkrani(store: s),
      'seyahat': (s) => SeyahatEkrani(store: s),
      'bildirimler': (s) => BildirimAyarlari(store: s),
      'hicri takvim': (s) => HicriTakvim(store: s),
      'dini günler': (s) => DiniGunlerEkrani(store: s),
      'zikirmatik': (s) => const Zikirmatik(),
      'sözlük': (s) => const SozlukEkrani(),
      'ana ekran': (s) => AnaEkran(store: s),
    };
    for (final e in ekranlar.entries) {
      testWidgets('${e.key} ${koyu ? 'koyu' : 'açık'} temada taşmadan çizilir', (t) async {
        t.view.physicalSize = const Size(390 * 3, 844 * 3);
        t.view.devicePixelRatio = 3;
        addTearDown(t.view.reset);
        // Eklenti kanalları testte yok; çağrılar sessizce boş döner.
        for (final k in ['namaz_vakti/cihaz', 'namaz_vakti/sessiz', 'dexterous.com/flutter/local_notifications']) {
          t.binding.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannel(k), (_) async => null);
        }
        final s = await hazirla();
        await t.pumpWidget(MaterialApp(
          theme: tema(Brightness.light),
          darkTheme: tema(Brightness.dark),
          themeMode: koyu ? ThemeMode.dark : ThemeMode.light,
          home: e.value(s),
        ));
        await t.pump(const Duration(milliseconds: 100));
        expect(t.takeException(), isNull);
        if (e.key == 'takip') {
          for (final sekme in ['Kaza', 'Oruç']) {
            await t.tap(find.text(sekme).first);
            await t.pump();
            expect(t.takeException(), isNull);
          }
        }
        if (e.key == 'bildirimler') {
          await t.tap(find.text('Akşam'));
          await t.pump();
          expect(find.text('Vaktinden önce'), findsOneWidget);
          expect(t.takeException(), isNull);
        }
        // Zamanlayıcıları durdurmak için ağacı kaldır.
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
