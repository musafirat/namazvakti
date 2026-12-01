import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/icerik.dart';
import 'package:namaz_vakti/core/models.dart';
import 'package:namaz_vakti/core/schedule.dart';
import 'package:namaz_vakti/services/konum_servisi.dart';

Map<String, dynamic> satir(String tarih, {String hicri = '10 Cemaziyelahir 1448'}) => {
      'MiladiTarihKisa': tarih,
      'HicriTarihUzun': hicri,
      'Imsak': '06:20',
      'Gunes': '07:50',
      'Ogle': '12:55',
      'Ikindi': '15:20',
      'Aksam': '17:45',
      'Yatsi': '19:10',
    };

void main() {
  final varsayilan = {for (final v in Vakit.values) v: VakitAyari.varsayilan(v)};
  String metin(VakitAni a) => a.vakit.ad;

  test('API satırı doğru çözülür', () {
    final d = PrayerDay.fromApi(satir('01.12.2026'));
    expect(d.date, DateTime(2026, 12, 1));
    expect(d.times[Vakit.aksam], DateTime(2026, 12, 1, 17, 45));
    expect(d.isRamazan, isFalse);
  });

  test('sıradaki ve mevcut vakit', () {
    final days = [PrayerDay.fromApi(satir('01.12.2026')), PrayerDay.fromApi(satir('02.12.2026'))];
    final now = DateTime(2026, 12, 1, 16, 0);
    expect(siradakiVakit(days, now)!.vakit, Vakit.aksam);
    expect(mevcutVakit(days, now)!.vakit, Vakit.ikindi);
    // Yatsıdan sonra sıradaki ertesi günün imsakı.
    final gece = DateTime(2026, 12, 1, 23, 0);
    expect(siradakiVakit(days, gece)!.time, DateTime(2026, 12, 2, 6, 20));
  });

  test('geçmiş vakitler planlanmaz, güneş varsayılan olarak kapalı', () {
    final days = [PrayerDay.fromApi(satir('01.12.2026'))];
    final plan = bildirimPlani(
        days: days, ayarlar: varsayilan, now: DateTime(2026, 12, 1, 13, 0),
        ozelGun: false, metin: metin);
    expect(plan.map((b) => b.vakit), [Vakit.ikindi, Vakit.aksam, Vakit.yatsi]);
  });

  test('önceden uyarı vakitten önce planlanır', () {
    final days = [PrayerDay.fromApi(satir('01.12.2026'))];
    final ayarlar = {
      ...varsayilan,
      Vakit.aksam: const VakitAyari(mod: UyariModu.ezan, oncedenDk: 15),
    };
    final plan = bildirimPlani(
        days: days, ayarlar: ayarlar, now: DateTime(2026, 12, 1, 17, 0),
        ozelGun: false, metin: metin);
    expect(plan.first.onceden, isTrue);
    expect(plan.first.time, DateTime(2026, 12, 1, 17, 30));
    expect(plan.first.mod, UyariModu.uyari);
    expect(plan[1].time, DateTime(2026, 12, 1, 17, 45));
  });

  test('özel gün modunda sadece Ramazan imsak ve iftarı çalar', () {
    final normal = [PrayerDay.fromApi(satir('01.12.2026'))];
    final ramazan = [PrayerDay.fromApi(satir('01.03.2027', hicri: '5 Ramazan 1448'))];
    final now0 = DateTime(2026, 12, 1, 0, 0);
    expect(
        bildirimPlani(days: normal, ayarlar: varsayilan, now: now0, ozelGun: true, metin: metin),
        isEmpty);
    final plan = bildirimPlani(
        days: ramazan, ayarlar: varsayilan, now: DateTime(2027, 3, 1),
        ozelGun: true, metin: metin);
    expect(plan.map((b) => b.vakit), [Vakit.imsak, Vakit.aksam]);
    expect(plan.last.title, startsWith('İftar'));
  });

  test('bildirim kimlikleri benzersiz', () {
    final days = [
      for (var i = 1; i <= 9; i++) PrayerDay.fromApi(satir('0$i.12.2026')),
    ];
    final ayarlar = {
      for (final v in Vakit.values) v: const VakitAyari(mod: UyariModu.uyari, oncedenDk: 10),
    };
    final plan = bildirimPlani(
        days: days, ayarlar: ayarlar, now: DateTime(2026, 12, 1), ozelGun: false, metin: metin);
    expect(plan.map((b) => b.id).toSet().length, plan.length);
  });

  test('ayet/hadis seçimi vakte göre ve gün içinde farklı', () {
    final ic = Icerik.fromJson(File('assets/icerik.json').readAsStringSync());
    expect(ic.metinler.length, 40);
    final gun = DateTime(2026, 12, 1);
    final secilen = {for (final v in Vakit.values) ic.sec(v, gun)!.metin};
    expect(secilen.length, greaterThan(3));
    for (final v in Vakit.values) {
      final m = ic.sec(v, gun)!;
      expect(m.vakit == v.name || m.vakit == 'genel', isTrue);
    }
  });

  test('il/ilçe adı eşleştirme Türkçe harflere duyarsız', () {
    const yerler = [Place(1, 'İSTANBUL'), Place(2, 'ŞANLIURFA'), Place(3, 'IĞDIR')];
    expect(eslestir(yerler, 'Istanbul')!.id, 1);
    expect(eslestir(yerler, 'Şanlıurfa')!.id, 2);
    expect(eslestir(yerler, 'Iğdır')!.id, 3);
    expect(eslestir(yerler, 'Ankara'), isNull);
  });
}
