import 'package:flutter_test/flutter_test.dart';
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
}
