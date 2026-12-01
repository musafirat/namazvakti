import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/hicri.dart';
import '../core/models.dart';
import '../core/yedek.dart';

/// Uygulamanın telefonda sakladığı her şey. Hiçbir veri dışarı gönderilmez.
class Store {
  Store(this._p);
  final SharedPreferences _p;

  static Future<Store> open() async => Store(await SharedPreferences.getInstance());

  Future<void> reload() => _p.reload();

  bool get onboarded => _p.getBool('onboarded') ?? false;
  set onboarded(bool v) => _p.setBool('onboarded', v);

  /// 'kadin' veya 'erkek'
  String? get cinsiyet => _p.getString('cinsiyet');
  set cinsiyet(String? v) => v == null ? _p.remove('cinsiyet') : _p.setString('cinsiyet', v);
  bool get kadin => cinsiyet == 'kadin';

  Konum? get konum {
    final s = _p.getString('konum');
    return s == null ? null : Konum.fromJson(jsonDecode(s));
  }

  set konum(Konum? k) => k == null
      ? _p.remove('konum')
      : _p.setString('konum', jsonEncode(k.toJson()));

  List<Map<String, dynamic>> get vakitlerHam {
    final s = _p.getString('vakitler');
    if (s == null) return [];
    return (jsonDecode(s) as List).cast<Map<String, dynamic>>();
  }

  set vakitlerHam(List<Map<String, dynamic>> v) =>
      _p.setString('vakitler', jsonEncode(v));

  List<PrayerDay> get gunler {
    final out = <PrayerDay>[];
    for (final r in vakitlerHam) {
      try {
        out.add(PrayerDay.fromApi(r));
      } catch (_) {
        // Bozuk satırı atla.
      }
    }
    return out..addAll(yedekGunler(out, konum, DateTime.now()));
  }

  DateTime? get sonGuncelleme {
    final s = _p.getString('sonGuncelleme');
    return s == null ? null : DateTime.parse(s);
  }

  set sonGuncelleme(DateTime? t) => t == null
      ? _p.remove('sonGuncelleme')
      : _p.setString('sonGuncelleme', t.toIso8601String());

  Map<Vakit, VakitAyari> get vakitAyarlari {
    final s = _p.getString('vakitAyarlari');
    final j = s == null ? <String, dynamic>{} : jsonDecode(s) as Map<String, dynamic>;
    return {
      for (final v in Vakit.values)
        v: j[v.name] == null ? VakitAyari.varsayilan(v) : VakitAyari.fromJson(j[v.name]),
    };
  }

  set vakitAyarlari(Map<Vakit, VakitAyari> m) => _p.setString(
      'vakitAyarlari', jsonEncode({for (final e in m.entries) e.key.name: e.value.toJson()}));

  List<OzelGunDonemi> get ozelGunler {
    final s = _p.getString('ozelGunler');
    if (s == null) return [];
    return [for (final e in jsonDecode(s) as List) OzelGunDonemi.fromJson(e)];
  }

  set ozelGunler(List<OzelGunDonemi> l) =>
      _p.setString('ozelGunler', jsonEncode([for (final d in l) d.toJson()]));

  /// Kadın kullanıcıda açık (bitmemiş) bir özel gün dönemi varsa true.
  bool get ozelGunAktif =>
      kadin && ozelGunler.isNotEmpty && ozelGunler.last.end == null;

  bool get geriSayimBildirimi => _p.getBool('geriSayimBildirimi') ?? true;
  set geriSayimBildirimi(bool v) => _p.setBool('geriSayimBildirimi', v);

  bool get seyahatModu => _p.getBool('seyahatModu') ?? false;
  set seyahatModu(bool v) => _p.setBool('seyahatModu', v);

  /// Gün anahtarı ("2026-12-01") -> kılınan farzlar (Vakit adı).
  Map<String, List<String>> get namazKaydi {
    final s = _p.getString('namazKaydi');
    if (s == null) return {};
    return (jsonDecode(s) as Map<String, dynamic>)
        .map((k, v) => MapEntry(k, (v as List).cast<String>()));
  }

  set namazKaydi(Map<String, List<String>> m) => _p.setString('namazKaydi', jsonEncode(m));

  Map<String, int> get kaza {
    final s = _p.getString('kaza');
    if (s == null) return {};
    return (jsonDecode(s) as Map<String, dynamic>).map((k, v) => MapEntry(k, v as int));
  }

  set kaza(Map<String, int> m) => _p.setString('kaza', jsonEncode(m));

  /// Ramazan günleri: gün anahtarı -> tutuldu mu.
  Map<String, bool> get ramazanOrucu {
    final s = _p.getString('ramazanOrucu');
    if (s == null) return {};
    return (jsonDecode(s) as Map<String, dynamic>).map((k, v) => MapEntry(k, v as bool));
  }

  set ramazanOrucu(Map<String, bool> m) => _p.setString('ramazanOrucu', jsonEncode(m));

  int get kazaOruc => _p.getInt('kazaOruc') ?? 0;
  set kazaOruc(int v) => _p.setInt('kazaOruc', v < 0 ? 0 : v);

  bool get otomatikSessiz => _p.getBool('otomatikSessiz') ?? false;
  set otomatikSessiz(bool v) => _p.setBool('otomatikSessiz', v);

  /// Vakit girdikten sonra telefonun titreşimde kalacağı süre (dakika).
  int get sessizSure => _p.getInt('sessizSure') ?? 20;
  set sessizSure(int v) => _p.setInt('sessizSure', v);

  /// Özel gün modunun ekranlarda görünen adı; kullanıcı Ayarlar'dan değiştirebilir.
  static const varsayilanModAdi = 'Mod-D';
  String get modAdi => _p.getString('modAdi') ?? varsayilanModAdi;
  set modAdi(String v) => _p.setString('modAdi', v.trim().isEmpty ? varsayilanModAdi : v.trim());

  /// 'sistem', 'acik' veya 'koyu'.
  String get tema => _p.getString('tema') ?? 'sistem';
  set tema(String v) => _p.setString('tema', v);

  /// Ana ekran widget'larının görünümü: 'acik' veya 'koyu'.
  String get widgetTema => _p.getString('widgetTema') ?? 'acik';
  set widgetTema(String v) => _p.setString('widgetTema', v);

  /// Kurulumda seçilen ev konumu (seyahat mesafesi buna göre).
  Konum? get ev {
    final s = _p.getString('ev');
    return s == null ? konum : Konum.fromJson(jsonDecode(s));
  }

  set ev(Konum? k) => k == null ? _p.remove('ev') : _p.setString('ev', jsonEncode(k.toJson()));

  /// Kullanıcının adlandırdığı konumlar (Memleket, İş...).
  List<(String, Konum)> get kayitliKonumlar {
    final s = _p.getString('kayitliKonumlar');
    if (s == null) return [];
    return [
      for (final e in jsonDecode(s) as List)
        ((e['ad'] as String), Konum.fromJson(e['konum'] as Map<String, dynamic>)),
    ];
  }

  set kayitliKonumlar(List<(String, Konum)> l) => _p.setString('kayitliKonumlar',
      jsonEncode([for (final (ad, k) in l) {'ad': ad, 'konum': k.toJson()}]));

  /// Seyahatte konum değişince gösterilen kart: önceki konum. null ise kart yok.
  Konum? get seyahatOnceki {
    final s = _p.getString('seyahatOnceki');
    return s == null ? null : Konum.fromJson(jsonDecode(s));
  }

  set seyahatOnceki(Konum? k) =>
      k == null ? _p.remove('seyahatOnceki') : _p.setString('seyahatOnceki', jsonEncode(k.toJson()));

  bool get seferiHatirlatma => _p.getBool('seferiHatirlatma') ?? true;
  set seferiHatirlatma(bool v) => _p.setBool('seferiHatirlatma', v);

  /// Geçmiş günlerde işaretlenmeyen farzlar kendiliğinden kazaya eklensin mi.
  bool get kazaOtomatik => _p.getBool('kazaOtomatik') ?? false;
  set kazaOtomatik(bool v) {
    _p.setBool('kazaOtomatik', v);
    // Sadece açıldığı günden sonraki günler işlenir.
    final n = DateTime.now();
    if (v) kazaOtomatikBas = DateTime(n.year, n.month, n.day + 1);
  }

  DateTime? get kazaOtomatikBas {
    final s = _p.getString('kazaOtomatikBas');
    return s == null ? null : DateTime.parse(s);
  }

  set kazaOtomatikBas(DateTime? t) =>
      t == null ? _p.remove('kazaOtomatikBas') : _p.setString('kazaOtomatikBas', t.toIso8601String());

  /// Kılınan kaza namazı sayısı, ay anahtarına göre ("2026-12").
  Map<String, int> get kazaKilinan {
    final s = _p.getString('kazaKilinan');
    if (s == null) return {};
    return (jsonDecode(s) as Map<String, dynamic>).map((k, v) => MapEntry(k, v as int));
  }

  set kazaKilinan(Map<String, int> m) => _p.setString('kazaKilinan', jsonEncode(m));

  int get kazaOrucTutulan => _p.getInt('kazaOrucTutulan') ?? 0;
  set kazaOrucTutulan(int v) => _p.setInt('kazaOrucTutulan', v < 0 ? 0 : v);

  /// Perşembe akşamı Yâsîn, cuma sabahı Kehf hatırlatması.
  bool get cumaSureleri => _p.getBool('cumaSureleri') ?? true;
  set cumaSureleri(bool v) => _p.setBool('cumaSureleri', v);

  bool get nafilePztPer => _p.getBool('nafilePztPer') ?? false;
  set nafilePztPer(bool v) => _p.setBool('nafilePztPer', v);

  bool get eyyamBiz => _p.getBool('eyyamBiz') ?? false;
  set eyyamBiz(bool v) => _p.setBool('eyyamBiz', v);

  /// "Önceki konumda kal" denilen ilçe; GPS bu ilçeyi gösterdikçe konum değiştirilmez.
  int? get seyahatYoksay => _p.getInt('seyahatYoksay');
  set seyahatYoksay(int? v) => v == null ? _p.remove('seyahatYoksay') : _p.setInt('seyahatYoksay', v);

  /// Kullanıcının telefondan seçtiği ezan sesi (content:// adresi) ve adı. null: alarm sesi.
  String? get ezanSesi => _p.getString('ezanSesi');
  String? get ezanSesiAd => _p.getString('ezanSesiAd');
  void ezanSesiKaydet(String? uri, String? ad) {
    uri == null ? _p.remove('ezanSesi') : _p.setString('ezanSesi', uri);
    ad == null ? _p.remove('ezanSesiAd') : _p.setString('ezanSesiAd', ad);
  }
}

/// Diyanet verisi 7 günden azına yetiyorsa eksik günleri yaklaşık hesapla tamamlar
/// (konumun koordinatı biliniyorsa).
List<PrayerDay> yedekGunler(List<PrayerDay> diyanet, Konum? k, DateTime now) {
  if (k?.enlem == null || k?.boylam == null) return const [];
  final bugun = DateTime(now.year, now.month, now.day);
  final hedef = bugun.add(const Duration(days: 7));
  var bas = bugun.subtract(const Duration(days: 1));
  if (diyanet.isNotEmpty && !diyanet.last.date.isBefore(bas)) {
    bas = diyanet.last.date.add(const Duration(days: 1));
  }
  final gun = hedef.difference(bas).inDays + 1;
  if (gun <= 0) return const [];
  return yedekVakitler(
      enlem: k!.enlem!, boylam: k.boylam!, bas: bas, gunSayisi: gun, hicri: HicriHesap.diyanetle(diyanet));
}
