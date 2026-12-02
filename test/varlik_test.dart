import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/gunluk.dart';
import 'package:namaz_vakti/core/icerik.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ayet/hadis dosyası uygulama paketinde var', () async {
    final raw = await rootBundle.loadString('assets/icerik.json');
    expect(Icerik.fromJson(raw).metinler, isNotEmpty);
  });

  test("Esmaü'l-Hüsna 99 isim, sırası doğru", () async {
    final list = jsonDecode(await rootBundle.loadString('assets/esma.json')) as List;
    expect(list.length, 99);
    expect(list.first['ad'], 'Allah');
    expect(list.last['ad'], 'Es-Sabûr');
    expect([for (final e in list) e['no']], List.generate(99, (i) => i + 1));
  });

  test('tesbihat 33-33-33 içerir', () async {
    final j = jsonDecode(await rootBundle.loadString('assets/dualar.json'));
    final sayilar = [for (final a in j['tesbihat']) a['sayi']];
    expect(sayilar.where((s) => s == 33).length, 3);
    expect(j['dualar'], isNotEmpty);
  });

  test('sözlük yüklenir, günün kelimesi her gün değişir, arama Türkçe harfleri yok sayar', () async {
    final s = await Sozluk.yukle();
    expect(s.terimler.length, greaterThan(150));
    expect(s.terimler.map((t) => t.kelime).toSet().length, s.terimler.length);
    expect(s.gunun(DateTime(2026, 12, 2)).kelime, isNot(s.gunun(DateTime(2026, 12, 3)).kelime));
    expect(s.ara('kible').first.kelime, 'Kıble');
    expect(s.ara('ITIKAF').first.kelime, "İ'tikâf");
    expect(s.ara('ayetul').first.kelime, "Âyetü'l-Kürsî");
    expect(s.ara('zzzz'), isEmpty);
  });

  test('günün yemeği yüklenir, her yemeğin malzemesi ve tarifi var', () async {
    final y = await Yemekler.yukle();
    expect(y.liste.length, greaterThan(50));
    for (final e in y.liste) {
      expect(e.malzemeler, isNotEmpty, reason: e.ad);
      expect(e.tarif, isNotEmpty, reason: e.ad);
    }
    expect(y.gunun(DateTime(2026, 12, 2)).ad, isNot(y.gunun(DateTime(2026, 12, 3)).ad));
  });
}
