import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/hicri.dart';
import 'package:namaz_vakti/core/models.dart';
import 'package:namaz_vakti/core/yedek.dart';
import 'package:namaz_vakti/services/store.dart';

void main() {
  test('yaklaşık hesap Diyanet vaktine birkaç dakika yakın', () {
    // Üsküdar, 1 Aralık: güneş öğlesi ~12:53, gün ~9 saat 20 dk (UTC+3).
    final g = yedekVakitler(
        enlem: 41.0226, boylam: 29.0156, bas: DateTime(2026, 12, 1), gunSayisi: 1, hicri: HicriHesap())[0];
    expect(g.yaklasik, isTrue);
    int dk(Vakit v) => g.times[v]!.hour * 60 + g.times[v]!.minute;
    expect(dk(Vakit.ogle), inInclusiveRange(12 * 60 + 50, 13 * 60 + 5));
    expect(dk(Vakit.aksam), inInclusiveRange(17 * 60 + 30, 17 * 60 + 50));
    expect(dk(Vakit.imsak), lessThan(dk(Vakit.gunes)));
    expect(dk(Vakit.aksam), lessThan(dk(Vakit.yatsi)));
  }, skip: DateTime.now().timeZoneOffset != const Duration(hours: 3) ? 'Türkiye saat dilimi gerekli' : false);

  test('Diyanet verisi yetiyorsa yaklaşık gün eklenmez', () {
    const k = Konum(ulkeId: 2, sehirId: 1, ilceId: 1, sehir: 'A', ilce: 'B', enlem: 41, boylam: 29);
    final now = DateTime(2026, 12, 1);
    final diyanet = [
      for (var i = 0; i < 10; i++)
        PrayerDay(date: DateTime(2026, 12, 1 + i), times: const {}, hijri: ''),
    ];
    expect(yedekGunler(diyanet, k, now), isEmpty);
    final eksik = yedekGunler(diyanet.take(3).toList(), k, now);
    expect(eksik.first.date, DateTime(2026, 12, 4));
    expect(eksik.last.date, DateTime(2026, 12, 8));
    expect(yedekGunler(const [], k, now).length, 9);
    expect(yedekGunler(const [], null, now), isEmpty);
  });
}
