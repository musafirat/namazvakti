import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/hicri.dart';
import 'package:namaz_vakti/core/models.dart';
import 'package:namaz_vakti/core/takip.dart';

void main() {
  final now = DateTime(2026, 12, 7, 15, 0); // Pazartesi

  test('haftalık özet son 7 günü sayar, güneş sayılmaz', () {
    final ozet = haftalikOzet(
      kayit: {
        '2026-12-07': ['imsak', 'ogle'],
        '2026-12-06': ['imsak', 'ogle', 'ikindi', 'aksam', 'yatsi', 'gunes'],
        '2026-11-30': ['imsak'], // 8 gün önce, dahil değil
      },
      ozelGunler: const [],
      now: now,
    );
    expect(ozet.length, 7);
    expect(ozet.first.gun, DateTime(2026, 12, 1));
    expect(ozet.last.kilinan, 2);
    expect(ozet[5].kilinan, 5);
    expect(ozet.where((g) => g.ozelGun), isEmpty);
  });

  test('kazaya eklenen işaretler kılınmış sayılmaz', () {
    final ozet = haftalikOzet(
      kayit: {'2026-12-07': ['imsak', 'k:ogle']},
      ozelGunler: const [],
      now: now,
    );
    expect(ozet.last.kilinan, 1);
  });

  test('özel gün dönemi günleri işaretlenir, devam eden dönem bugüne kadar sayılır', () {
    final donemler = [
      OzelGunDonemi(DateTime(2026, 12, 2, 9), DateTime(2026, 12, 3, 20)),
      OzelGunDonemi(DateTime(2026, 12, 6, 8), null),
    ];
    expect(ozelGunde(donemler, DateTime(2026, 12, 1), now), isFalse);
    expect(ozelGunde(donemler, DateTime(2026, 12, 2), now), isTrue);
    expect(ozelGunde(donemler, DateTime(2026, 12, 3), now), isTrue);
    expect(ozelGunde(donemler, DateTime(2026, 12, 4), now), isFalse);
    expect(ozelGunde(donemler, DateTime(2026, 12, 7), now), isTrue);
    final ozet = haftalikOzet(kayit: const {}, ozelGunler: donemler, now: now);
    expect(ozet.where((g) => g.ozelGun).length, 4);
  });

  test('otomatik sessiz sadece gelecekteki farz vakitlerinde', () {
    final gun = PrayerDay.fromApi({
      'MiladiTarihKisa': '07.12.2026',
      'HicriTarihUzun': '',
      'Imsak': '06:20', 'Gunes': '07:50', 'Ogle': '12:55',
      'Ikindi': '15:20', 'Aksam': '17:45', 'Yatsi': '19:10',
    });
    final anlar = sessizAnlari([gun], now);
    expect(anlar, [
      DateTime(2026, 12, 7, 15, 20),
      DateTime(2026, 12, 7, 17, 45),
      DateTime(2026, 12, 7, 19, 10),
    ]);
  });

  test('özel gündeki Ramazan günleri kaza orucuna bir kez eklenir', () {
    final h = HicriHesap();
    final gunler = ramazanGunleri(DateTime(2027, 2, 1), DateTime(2027, 3, 15), h);
    expect(gunler.length, inInclusiveRange(29, 30));
    expect(gunler.every((g) => h.hicri(g).ay == 9), isTrue);
    final m = {gunAnahtari(gunler[0]): true};
    expect(ozelGunOruclari(m, gunler.take(5).toList()), 4);
    expect(m[gunAnahtari(gunler[0])], isTrue);
    expect(ozelGunOruclari(m, gunler.take(5).toList()), 0);
  });

  test('nafile hatırlatma pazartesi ve perşembeden önceki akşam', () {
    final l = nafileHatirlatmalari(now: now, h: HicriHesap(), pztPer: true, eyyam: false, gunSayisi: 7);
    // 7 Aralık 2026 pazartesi: sonraki perşembe 10, pazartesi 14 Aralık.
    expect(l.map((b) => b.time), [DateTime(2026, 12, 9, 21), DateTime(2026, 12, 13, 21)]);
    expect(nafileHatirlatmalari(now: now, h: HicriHesap(), pztPer: false, eyyam: false), isEmpty);
    final e = nafileHatirlatmalari(now: now, h: HicriHesap(), pztPer: false, eyyam: true, gunSayisi: 31);
    expect(e.length, 3);
  });

  test('otomatik kaza boş geçen günleri bir kez ekler', () {
    final kayit = {'2026-12-05': ['imsak', 'ogle', 'k:ikindi']};
    final kaza = <String, int>{};
    final n = otomatikKaza(
        kayit: kayit, kaza: kaza, bas: DateTime(2026, 12, 5), now: now, ozelGunler: const []);
    // 5 Aralık: aksam + yatsi; 6 Aralık: 5 vakit. Bugün (7) sayılmaz.
    expect(n, 7);
    expect(kaza['aksam'], 2);
    expect(kaza['ikindi'], 1);
    expect(otomatikKaza(kayit: kayit, kaza: kaza, bas: DateTime(2026, 12, 5), now: now, ozelGunler: const []), 0);
  });
}
