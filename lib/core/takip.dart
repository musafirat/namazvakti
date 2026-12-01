import 'models.dart';
import 'schedule.dart';

/// Takipte sayılan farz namazlar. İmsak vakti sabah namazı olarak geçer.
const farzlar = [Vakit.imsak, Vakit.ogle, Vakit.ikindi, Vakit.aksam, Vakit.yatsi];

String namazAdi(Vakit v) => v == Vakit.imsak ? 'Sabah' : v.ad;

/// Kaza sayaçları: beş farz ve vitir.
const kazaTurleri = ['imsak', 'ogle', 'ikindi', 'aksam', 'yatsi', 'vitir'];

String kazaAdi(String k) => k == 'vitir' ? 'Vitir' : namazAdi(Vakit.values.byName(k));

String gunAnahtari(DateTime d) => '${d.year}-${iki(d.month)}-${iki(d.day)}';

DateTime gunBasi(DateTime d) => DateTime(d.year, d.month, d.day);

/// [gun] kadın kullanıcının özel gün dönemlerinden birine düşüyor mu?
bool ozelGunde(List<OzelGunDonemi> donemler, DateTime gun, DateTime now) {
  final g = gunBasi(gun);
  for (final d in donemler) {
    final bas = gunBasi(d.start);
    final son = gunBasi(d.end ?? now);
    if (!g.isBefore(bas) && !g.isAfter(son)) return true;
  }
  return false;
}

class GunOzeti {
  const GunOzeti(this.gun, this.kilinan, this.ozelGun);
  final DateTime gun;
  final int kilinan;
  final bool ozelGun;
}

/// Bugün dahil son 7 günün özeti, eskiden yeniye.
List<GunOzeti> haftalikOzet({
  required Map<String, List<String>> kayit,
  required List<OzelGunDonemi> ozelGunler,
  required DateTime now,
}) {
  final bugun = gunBasi(now);
  return [
    for (var i = 6; i >= 0; i--)
      () {
        final g = DateTime(bugun.year, bugun.month, bugun.day - i);
        final kilinan = (kayit[gunAnahtari(g)] ?? const [])
            .where((v) => farzlar.any((f) => f.name == v))
            .length;
        return GunOzeti(g, kilinan, ozelGunde(ozelGunler, g, now));
      }(),
  ];
}

/// Otomatik sessiz modun başlayacağı anlar: [now]'dan sonraki farz vakitleri.
List<DateTime> sessizAnlari(List<PrayerDay> days, DateTime now, {int gunSayisi = 7}) {
  final limit = now.add(Duration(days: gunSayisi));
  return [
    for (final a in tumVakitler(days))
      if (farzlar.contains(a.vakit) && a.time.isAfter(now) && a.time.isBefore(limit))
        a.time,
  ];
}
