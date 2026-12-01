import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
