import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/models.dart';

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
    return out;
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
}
