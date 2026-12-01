import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/models.dart';
import 'package:namaz_vakti/core/schedule.dart';

Map<String, dynamic> satir(String tarih) => {
      'MiladiTarihKisa': tarih,
      'HicriTarihUzun': '10 Cemaziyelahir 1448',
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

  test('eski kayıtta önceden modu vakit moduna göre belirlenir', () {
    final eski = VakitAyari.fromJson({'mod': 'ezan', 'onceden': 10});
    expect(eski.oncedenMod, UyariModu.uyari);
    expect(VakitAyari.fromJson({'mod': 'sessiz', 'onceden': 10}).oncedenMod, UyariModu.sessiz);
    expect(eski.ses, isNull);
  });

  test('iki uyarının modu ve sesi ayrı saklanır', () {
    final a = const VakitAyari(mod: UyariModu.ezan, oncedenDk: 15)
        .copyWith(oncedenMod: UyariModu.ezan)
        .sesli(false, 'ses://vakit', 'Vakit sesi')
        .sesli(true, 'ses://onceden', 'Bip bip');
    final b = VakitAyari.fromJson(jsonDecode(jsonEncode(a.toJson())));
    expect(b.oncedenMod, UyariModu.ezan);
    expect((b.ses, b.sesAd), ('ses://vakit', 'Vakit sesi'));
    expect((b.oncedenSes, b.oncedenSesAd), ('ses://onceden', 'Bip bip'));
  });

  test('vaktinde kapalıyken önceden uyarı yine çalar, kendi sesiyle', () {
    final days = [PrayerDay.fromApi(satir('01.12.2026'))];
    final ayarlar = {
      ...varsayilan,
      Vakit.aksam: const VakitAyari(mod: UyariModu.kapali, oncedenDk: 15, oncedenModKayit: UyariModu.ezan)
          .sesli(true, 'ses://bip', 'Bip bip'),
    };
    final plan = bildirimPlani(
        days: days, ayarlar: ayarlar, now: DateTime(2026, 12, 1, 17, 0), ozelGun: false, metin: metin);
    final aksam = plan.where((b) => b.vakit == Vakit.aksam).toList();
    expect(aksam.length, 1);
    expect(aksam.single.onceden, isTrue);
    expect(aksam.single.mod, UyariModu.ezan);
    expect(aksam.single.ses, 'ses://bip');
  });

  test('perşembe akşamı ve cuma sabahı sure hatırlatması', () {
    // 3 Aralık 2026 perşembe, 4 Aralık cuma.
    final days = [for (final g in ['02', '03', '04', '05']) PrayerDay.fromApi(satir('$g.12.2026'))];
    final plan = cumaHatirlatmalari(days: days, now: DateTime(2026, 12, 2));
    expect(plan.map((b) => b.time),
        [DateTime(2026, 12, 3, 18, 15), DateTime(2026, 12, 4, 9, 50)]);
    expect(plan.first.body, contains('Yâsîn'));
    expect(plan.last.body, contains('Kehf'));
  });

  test('sureler dosyası eksiksiz', () {
    final d = jsonDecode(File('assets/sureler.json').readAsStringSync()) as Map<String, dynamic>;
    final sureler = d['sureler'] as List;
    int sayi(int no) => (sureler.firstWhere((s) => s['no'] == no)['ayetler'] as List).length;
    expect(sayi(36), 83);
    expect(sayi(18), 110);
    expect(sayi(67), 30);
    expect(sayi(78), 40);
    for (final s in sureler) {
      final ayetler = s['ayetler'] as List;
      // Her âyet grubunun meali son âyetinde bulunur.
      expect((ayetler.last as List)[2], isNotEmpty, reason: s['ad']);
    }
  });
}
