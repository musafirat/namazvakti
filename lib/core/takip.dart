import 'hicri.dart';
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

/// [bas]–[son] arasındaki (ikisi dahil) Ramazan günleri.
List<DateTime> ramazanGunleri(DateTime bas, DateTime son, HicriHesap h) {
  final out = <DateTime>[];
  for (var g = gunBasi(bas); !g.isAfter(gunBasi(son)); g = DateTime(g.year, g.month, g.day + 1)) {
    if (h.hicri(g).ay == 9) out.add(g);
  }
  return out;
}

/// Özel gün bitince o dönemdeki Ramazan günlerini "tutulamadı" yapar.
/// Kaza orucuna eklenecek gün sayısını döndürür; zaten işaretli günlere dokunmaz.
int ozelGunOruclari(Map<String, bool> ramazanOrucu, List<DateTime> gunler) {
  var eklenen = 0;
  for (final g in gunler) {
    final k = gunAnahtari(g);
    if (ramazanOrucu.containsKey(k)) continue;
    ramazanOrucu[k] = false;
    eklenen++;
  }
  return eklenen;
}

/// Nafile oruç hatırlatmaları: oruç gününden önceki akşam saat 21:00'de.
/// Pazartesi/perşembe ve hicri ayın 13-15. günleri (eyyâm-ı bîz). Ramazan günleri hariç.
List<PlanliBildirim> nafileHatirlatmalari({
  required DateTime now,
  required HicriHesap h,
  required bool pztPer,
  required bool eyyam,
  int gunSayisi = 14,
}) {
  final out = <PlanliBildirim>[];
  if (!pztPer && !eyyam) return out;
  final bugun = gunBasi(now);
  for (var i = 1; i <= gunSayisi; i++) {
    final g = DateTime(bugun.year, bugun.month, bugun.day + i);
    final hg = h.hicri(g);
    if (hg.ay == 9) continue;
    final nedenler = [
      if (pztPer && (g.weekday == DateTime.monday || g.weekday == DateTime.thursday))
        g.weekday == DateTime.monday ? 'pazartesi' : 'perşembe',
      if (eyyam && hg.gun >= 13 && hg.gun <= 15) 'eyyâm-ı bîz (${hg.gun} ${hicriAylar[hg.ay - 1]})',
    ];
    if (nedenler.isEmpty) continue;
    final t = DateTime(g.year, g.month, g.day - 1, 21);
    if (!t.isAfter(now)) continue;
    out.add(PlanliBildirim(
      id: 800000 + i,
      time: t,
      title: 'Yarın nafile oruç günü',
      body: 'Yarın ${nedenler.join(' ve ')}. Niyet etmeyi unutmayın.',
      mod: UyariModu.uyari,
      vakit: Vakit.imsak,
    ));
  }
  return out;
}

/// "Kılınmayanları kazaya ekle" açıksa: [bas] gününden dünkü güne kadar işaretlenmemiş
/// farzları kazaya ekler ve gün kaydına 'k:' olarak yazar. Özel gün günleri atlanır.
/// Eklenen namaz sayısını döndürür.
int otomatikKaza({
  required Map<String, List<String>> kayit,
  required Map<String, int> kaza,
  required DateTime bas,
  required DateTime now,
  required List<OzelGunDonemi> ozelGunler,
}) {
  var eklenen = 0;
  final dun = gunBasi(now).subtract(const Duration(days: 1));
  for (var g = gunBasi(bas); !g.isAfter(dun); g = DateTime(g.year, g.month, g.day + 1)) {
    if (ozelGunde(ozelGunler, g, now)) continue;
    final k = gunAnahtari(g);
    final liste = [...?kayit[k]];
    for (final v in farzlar) {
      if (liste.contains(v.name) || liste.contains('k:${v.name}')) continue;
      liste.add('k:${v.name}');
      kaza[v.name] = (kaza[v.name] ?? 0) + 1;
      eklenen++;
    }
    kayit[k] = liste;
  }
  return eklenen;
}
