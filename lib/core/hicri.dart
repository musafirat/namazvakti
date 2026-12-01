import 'dart:math' as math;

import 'package:hijri/hijri_calendar.dart';

import 'models.dart';
import '../services/konum_servisi.dart' show normalize;

const hicriAylar = [
  'Muharrem', 'Safer', 'Rebiülevvel', 'Rebiülahir', 'Cemaziyelevvel', 'Cemaziyelahir',
  'Recep', 'Şaban', 'Ramazan', 'Şevval', 'Zilkade', 'Zilhicce',
];

class HicriTarih {
  const HicriTarih(this.yil, this.ay, this.gun);
  final int yil, ay, gun;

  @override
  bool operator ==(Object other) =>
      other is HicriTarih && other.yil == yil && other.ay == ay && other.gun == gun;
  @override
  int get hashCode => Object.hash(yil, ay, gun);

  @override
  String toString() => '$gun ${hicriAylar[ay - 1]} $yil';
}

/// Diyanet'in "10 Cemaziyelahir 1448" biçimini çözer.
HicriTarih? hicriCoz(String uzun) {
  final p = uzun.trim().split(RegExp(r'\s+'));
  if (p.length < 3) return null;
  final gun = int.tryParse(p.first), yil = int.tryParse(p.last);
  final adN = normalize(p.sublist(1, p.length - 1).join());
  final ay = hicriAylar.indexWhere((a) => normalize(a) == adN) + 1;
  if (gun == null || yil == null || ay == 0) return null;
  return HicriTarih(yil, ay, gun);
}

DateTime _gun(DateTime d) => DateTime(d.year, d.month, d.day);

/// Hicri takvim hesabı. Ümmü'l-Kura takvimini temel alır ve telefondaki
/// Diyanet verisiyle karşılaştırıp aradaki gün farkını düzeltir.
class HicriHesap {
  HicriHesap([this.fark = 0]);

  /// Diyanet hicri günü = Ümmü'l-Kura(miladi + fark).
  final int fark;

  factory HicriHesap.diyanetle(List<PrayerDay> gunler) {
    for (final d in gunler) {
      final api = hicriCoz(d.hijri);
      if (api == null) continue;
      for (final k in const [0, 1, -1, 2, -2]) {
        if (_uq(d.date.add(Duration(days: k))) == api) return HicriHesap(k);
      }
    }
    return HicriHesap();
  }

  static HicriTarih _uq(DateTime g) {
    final h = HijriCalendar.fromDate(_gun(g));
    return HicriTarih(h.hYear, h.hMonth, h.hDay);
  }

  HicriTarih hicri(DateTime miladi) => _uq(_gun(miladi).add(Duration(days: fark)));

  DateTime miladi(int yil, int ay, int gun) {
    final g = HijriCalendar().hijriToGregorian(yil, ay, gun);
    return _gun(g).subtract(Duration(days: fark));
  }
}

class DiniGun {
  const DiniGun(this.ad, this.tarih, {this.gece = false});
  final String ad;

  /// Kandiller için gecenin başladığı akşamın miladi tarihi.
  final DateTime tarih;
  final bool gece;
}

/// [hicriYil] yılının dini günleri, tarihe göre sıralı.
List<DiniGun> diniGunler(HicriHesap h, int hicriYil) {
  DateTime m(int ay, int gun) => h.miladi(hicriYil, ay, gun);
  DateTime aksami(int ay, int gun) => m(ay, gun).subtract(const Duration(days: 1));
  final recep1 = m(7, 1);
  final ilkCuma = recep1.add(Duration(days: (DateTime.friday - recep1.weekday) % 7));
  final list = [
    DiniGun('Hicri Yılbaşı', m(1, 1)),
    DiniGun('Aşure Günü', m(1, 10)),
    DiniGun('Mevlid Kandili', aksami(3, 12), gece: true),
    DiniGun('Üç Ayların Başlangıcı', m(7, 1)),
    DiniGun('Regaib Kandili', ilkCuma.subtract(const Duration(days: 1)), gece: true),
    DiniGun('Miraç Kandili', aksami(7, 27), gece: true),
    DiniGun('Berat Kandili', aksami(8, 15), gece: true),
    DiniGun('Ramazan Başlangıcı', m(9, 1)),
    DiniGun('Kadir Gecesi', aksami(9, 27), gece: true),
    DiniGun('Ramazan Bayramı Arifesi', aksami(10, 1)),
    for (var i = 1; i <= 3; i++) DiniGun('Ramazan Bayramı $i. Gün', m(10, i)),
    DiniGun('Kurban Bayramı Arifesi', m(12, 9)),
    for (var i = 1; i <= 4; i++) DiniGun('Kurban Bayramı $i. Gün', m(12, 9 + i)),
  ]..sort((a, b) => a.tarih.compareTo(b.tarih));
  return list;
}

/// Bugünden itibaren önümüzdeki [gunSayisi] gün içindeki dini günler.
List<DiniGun> yaklasanDiniGunler(HicriHesap h, DateTime now, {int gunSayisi = 370}) {
  final bugun = _gun(now);
  final yil = h.hicri(bugun).yil;
  final limit = bugun.add(Duration(days: gunSayisi));
  return [
    for (final y in [yil, yil + 1])
      for (final d in diniGunler(h, y))
        if (!d.tarih.isBefore(bugun) && d.tarih.isBefore(limit)) d,
  ];
}

/// Kâbe'nin konumu.
const kabeEnlem = 21.422487, kabeBoylam = 39.826206;

/// Kuzeyden saat yönünde kıble açısı (derece).
double kibleAcisi(double enlem, double boylam) {
  double r(double d) => d * math.pi / 180;
  final dl = r(kabeBoylam - boylam);
  final y = math.sin(dl);
  final x = math.cos(r(enlem)) * math.tan(r(kabeEnlem)) - math.sin(r(enlem)) * math.cos(dl);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}
