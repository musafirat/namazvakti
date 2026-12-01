import 'models.dart';

/// Takvimdeki tek bir vakit anı.
class VakitAni {
  const VakitAni(this.vakit, this.time, this.day);
  final Vakit vakit;
  final DateTime time;
  final PrayerDay day;
}

/// Planlanacak tek bir bildirim.
class PlanliBildirim {
  const PlanliBildirim({
    required this.id,
    required this.time,
    required this.title,
    required this.body,
    required this.mod,
    required this.vakit,
    this.onceden = false,
    this.ses,
  });
  final int id;
  final DateTime time;
  final String title, body;
  final UyariModu mod;
  final Vakit vakit;
  final bool onceden;

  /// Sesli (ezan) modda çalacak ses; null ise genel ses.
  final String? ses;
}

/// [days] içindeki tüm vakitleri zamana göre sıralı döndürür.
List<VakitAni> tumVakitler(List<PrayerDay> days) {
  final list = [
    for (final d in days)
      for (final v in Vakit.values) VakitAni(v, d.times[v]!, d),
  ]..sort((a, b) => a.time.compareTo(b.time));
  return list;
}

/// [now] anından sonraki ilk vakit. Veri yoksa null.
VakitAni? siradakiVakit(List<PrayerDay> days, DateTime now) {
  for (final a in tumVakitler(days)) {
    if (a.time.isAfter(now)) return a;
  }
  return null;
}

/// İçinde bulunulan vakit (son geçen vakit). Veri yoksa null.
VakitAni? mevcutVakit(List<PrayerDay> days, DateTime now) {
  VakitAni? last;
  for (final a in tumVakitler(days)) {
    if (a.time.isAfter(now)) break;
    last = a;
  }
  return last;
}

/// Özel gün modunda sadece Ramazan'daki imsak ve akşam (iftar) uyarıları çalar.
bool ozelGundeCalar(VakitAni a) =>
    a.day.isRamazan && (a.vakit == Vakit.imsak || a.vakit == Vakit.aksam);

/// [now]'dan itibaren [gunSayisi] gün için vakit ve önceden uyarı bildirimlerini planlar.
List<PlanliBildirim> bildirimPlani({
  required List<PrayerDay> days,
  required Map<Vakit, VakitAyari> ayarlar,
  required DateTime now,
  required bool ozelGun,
  required String Function(VakitAni) metin,
  int gunSayisi = 7,
}) {
  final limit = now.add(Duration(days: gunSayisi));
  final out = <PlanliBildirim>[];
  final all = tumVakitler(days);
  for (var i = 0; i < all.length; i++) {
    final a = all[i];
    if (a.time.isAfter(limit)) break;
    final ayar = ayarlar[a.vakit] ?? VakitAyari.varsayilan(a.vakit);
    if (ozelGun && !ozelGundeCalar(a)) continue;
    final ad = a.vakit == Vakit.aksam && a.day.isRamazan ? 'İftar (Akşam)' : a.vakit.ad;
    if (ayar.mod != UyariModu.kapali && a.time.isAfter(now)) {
      out.add(PlanliBildirim(
        id: i * 2,
        time: a.time,
        title: '$ad vakti girdi',
        body: metin(a),
        mod: ayar.mod,
        vakit: a.vakit,
        ses: ayar.ses,
      ));
    }
    if (ayar.oncedenDk > 0 && ayar.oncedenMod != UyariModu.kapali) {
      final t = a.time.subtract(Duration(minutes: ayar.oncedenDk));
      if (t.isAfter(now)) {
        out.add(PlanliBildirim(
          id: i * 2 + 1,
          time: t,
          title: '$ad vaktine ${ayar.oncedenDk} dakika kaldı',
          body: '$ad: ${saat(a.time)}',
          mod: ayar.oncedenMod,
          vakit: a.vakit,
          onceden: true,
          ses: ayar.oncedenSes,
        ));
      }
    }
  }
  out.sort((a, b) => a.time.compareTo(b.time));
  return out;
}

/// Perşembe akşamı (cuma gecesi) Yâsîn, cuma sabahı Kehf hatırlatması.
List<PlanliBildirim> cumaHatirlatmalari({required List<PrayerDay> days, required DateTime now}) {
  final out = <PlanliBildirim>[];
  for (final d in days) {
    final (t, baslik, metin) = switch (d.date.weekday) {
      DateTime.thursday => (
          d.times[Vakit.aksam]!.add(const Duration(minutes: 30)),
          'Cuma gecesi',
          'Yâsîn ve Mülk surelerini okumayı unutmayın. Daha fazla > Sureler'
        ),
      DateTime.friday => (
          d.times[Vakit.gunes]!.add(const Duration(hours: 2)),
          'Hayırlı cumalar',
          'Kehf suresini okumayı unutmayın. Daha fazla > Sureler'
        ),
      _ => (null, '', ''),
    };
    if (t == null || !t.isAfter(now) || t.isAfter(now.add(const Duration(days: 8)))) continue;
    out.add(PlanliBildirim(
      id: 810000 + d.date.month * 100 + d.date.day,
      time: t,
      title: baslik,
      body: metin,
      mod: UyariModu.uyari,
      vakit: Vakit.aksam,
    ));
  }
  return out;
}

/// Sayaç başlığı: "Akşam ezanına", "İmsak vaktine"...
String hedefYazi(Vakit v) => switch (v) {
      Vakit.imsak => 'İmsak vaktine',
      Vakit.gunes => 'Güneşin doğuşuna',
      _ => '${v.ad} ezanına',
    };

String iki(int n) => n.toString().padLeft(2, '0');
String saat(DateTime t) => '${iki(t.hour)}:${iki(t.minute)}';

String kalanSure(Duration d) {
  if (d.isNegative) d = Duration.zero;
  return '${iki(d.inHours)}:${iki(d.inMinutes % 60)}:${iki(d.inSeconds % 60)}';
}
