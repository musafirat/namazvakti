import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// 2024'ten bu yana geçen gün sayısı; günlük değişen içerik bununla seçilir.
int gunNo(DateTime gun) => DateTime.utc(gun.year, gun.month, gun.day).difference(DateTime.utc(2024)).inDays;

/// Aramada Türkçe büyük/küçük harf ve şapka/nokta farkını yok sayar.
String sadelestir(String s) {
  const harita = {
    'â': 'a', 'î': 'i', 'û': 'u', 'ı': 'i', 'ş': 's', 'ç': 'c', 'ğ': 'g', 'ö': 'o', 'ü': 'u',
  };
  final kucuk = s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
  return [
    for (final c in kucuk.split(''))
      if (!"'’`-".contains(c)) harita[c] ?? c,
  ].join();
}

class Terim {
  const Terim(this.kelime, this.anlam);
  final String kelime, anlam;
}

/// İslami terimler sözlüğü (assets/sozluk.json).
class Sozluk {
  Sozluk(this.terimler, this.kaynak);
  final List<Terim> terimler;
  final String kaynak;

  factory Sozluk.fromJson(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return Sozluk([for (final e in j['terimler']) Terim(e['kelime'], e['anlam'])], j['_kaynak']);
  }

  static Sozluk? _onbellek;
  static Future<Sozluk> yukle() async =>
      _onbellek ??= Sozluk.fromJson(await rootBundle.loadString('assets/sozluk.json'));

  Terim gunun(DateTime gun) => terimler[gunNo(gun) % terimler.length];

  /// Önce kelimesi aranan ifadeyle başlayanlar, sonra kelimesinde veya
  /// anlamında geçenler.
  List<Terim> ara(String sorgu) {
    final q = sadelestir(sorgu.trim());
    if (q.isEmpty) return terimler;
    final bas = <Terim>[], icinde = <Terim>[];
    for (final t in terimler) {
      final k = sadelestir(t.kelime);
      if (k.startsWith(q)) {
        bas.add(t);
      } else if (k.contains(q) || sadelestir(t.anlam).contains(q)) {
        icinde.add(t);
      }
    }
    return [...bas, ...icinde];
  }
}

class Yemek {
  const Yemek({required this.ad, required this.tur, required this.malzemeler, required this.tarif});
  final String ad, tur, tarif;
  final List<String> malzemeler;
}

/// Günün yemeği önerileri (assets/yemekler.json).
class Yemekler {
  Yemekler(this.liste);
  final List<Yemek> liste;

  factory Yemekler.fromJson(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return Yemekler([
      for (final e in j['yemekler'])
        Yemek(ad: e['ad'], tur: e['tur'], malzemeler: List<String>.from(e['malzemeler']), tarif: e['tarif']),
    ]);
  }

  static Yemekler? _onbellek;
  static Future<Yemekler> yukle() async =>
      _onbellek ??= Yemekler.fromJson(await rootBundle.loadString('assets/yemekler.json'));

  Yemek gunun(DateTime gun) => liste[gunNo(gun) % liste.length];
}
