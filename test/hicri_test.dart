import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/hicri.dart';
import 'package:namaz_vakti/core/models.dart';
import 'package:namaz_vakti/screens/kible_ekrani.dart' show pusulaYonu;

void main() {
  test('Diyanet hicri metni çözülür', () {
    expect(hicriCoz('10 Cemaziyelahir 1448'), const HicriTarih(1448, 6, 10));
    expect(hicriCoz('1 Şevval 1447'), const HicriTarih(1447, 10, 1));
    expect(hicriCoz('bozuk'), isNull);
  });

  test('hicri ve miladi dönüşüm tutarlı', () {
    final h = HicriHesap();
    final g = DateTime(2026, 12, 1);
    final hc = h.hicri(g);
    expect(h.miladi(hc.yil, hc.ay, hc.gun), g);
  });

  test('Diyanet verisiyle gün farkı bulunur', () {
    final g = DateTime(2026, 12, 1);
    final uq = HicriHesap().hicri(g);
    // Diyanet bir gün ileride olsaydı:
    final ileri = HicriHesap().hicri(g.add(const Duration(days: 1)));
    final gun = PrayerDay(date: g, times: const {}, hijri: ileri.toString());
    expect(HicriHesap.diyanetle([gun]).fark, 1);
    final ayni = PrayerDay(date: g, times: const {}, hijri: uq.toString());
    expect(HicriHesap.diyanetle([ayni]).fark, 0);
  });

  test('dini günler: Ramazan Bayramı 1 Şevval, kandiller önceki akşam, Regaib Perşembe', () {
    final h = HicriHesap();
    final list = diniGunler(h, 1448);
    DiniGun bul(String ad) => list.firstWhere((d) => d.ad == ad);
    expect(bul('Ramazan Bayramı 1. Gün').tarih, h.miladi(1448, 10, 1));
    expect(bul('Kadir Gecesi').tarih, h.miladi(1448, 9, 26));
    expect(bul('Regaib Kandili').tarih.weekday, DateTime.thursday);
    final recep1 = h.miladi(1448, 7, 1);
    final regaib = bul('Regaib Kandili').tarih;
    expect(regaib.difference(recep1).inDays, inInclusiveRange(-1, 5));
    expect(list.length, 18);
  });

  test('kıble açısı: İstanbul yaklaşık 151°, Ankara yaklaşık 160°', () {
    expect(kibleAcisi(41.0082, 28.9784), closeTo(151.6, 1.5));
    expect(kibleAcisi(39.9334, 32.8597), closeTo(160.0, 2.0));
  });

  test('pusula: telefon düzken kuzeye bakınca 0°, doğuya bakınca 90°', () {
    // Düz telefon: yerçekimi +z. Manyetik alan kuzeyde ve aşağı doğru.
    expect(pusulaYonu([0, 0, 9.8], [0, 20, -40]), closeTo(0, 0.5));
    // Doğuya dönük: kuzey telefonun solunda (-x).
    expect(pusulaYonu([0, 0, 9.8], [-20, 0, -40]), closeTo(90, 0.5));
  });
}
