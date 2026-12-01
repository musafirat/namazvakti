/// Vakit adları ve Diyanet verisinin uygulama içi modeli.
enum Vakit { imsak, gunes, ogle, ikindi, aksam, yatsi }

extension VakitAd on Vakit {
  String get ad => const {
        Vakit.imsak: 'İmsak',
        Vakit.gunes: 'Güneş',
        Vakit.ogle: 'Öğle',
        Vakit.ikindi: 'İkindi',
        Vakit.aksam: 'Akşam',
        Vakit.yatsi: 'Yatsı',
      }[this]!;

  /// Diyanet API'sindeki alan adı.
  String get apiKey => const {
        Vakit.imsak: 'Imsak',
        Vakit.gunes: 'Gunes',
        Vakit.ogle: 'Ogle',
        Vakit.ikindi: 'Ikindi',
        Vakit.aksam: 'Aksam',
        Vakit.yatsi: 'Yatsi',
      }[this]!;
}

/// Bir günün vakitleri. Saatler cihazın yerel saatiyle tutulur.
class PrayerDay {
  PrayerDay({required this.date, required this.times, required this.hijri, this.yaklasik = false});

  final DateTime date;
  final Map<Vakit, DateTime> times;
  final String hijri;

  /// true ise Diyanet verisi değil, internet yokken telefonda hesaplanmış yaklaşık vakit.
  final bool yaklasik;

  bool get isRamazan => hijri.toLowerCase().contains('ramazan');

  /// API satırından üretir: MiladiTarihKisa "01.12.2026", vakitler "06:42".
  factory PrayerDay.fromApi(Map<String, dynamic> json) {
    final d = (json['MiladiTarihKisa'] as String).split('.');
    final date = DateTime(int.parse(d[2]), int.parse(d[1]), int.parse(d[0]));
    final times = <Vakit, DateTime>{};
    for (final v in Vakit.values) {
      final hm = (json[v.apiKey] as String).split(':');
      times[v] = DateTime(
          date.year, date.month, date.day, int.parse(hm[0]), int.parse(hm[1]));
    }
    return PrayerDay(
      date: date,
      times: times,
      hijri: (json['HicriTarihUzun'] ?? '') as String,
    );
  }
}

/// Diyanet'in BÜYÜK HARFLİ adlarını Türkçe kurala göre "Üsküdar" biçimine çevirir.
String duzAd(String s) {
  String kucuk(String c) => switch (c) { 'I' => 'ı', 'İ' => 'i', _ => c.toLowerCase() };
  String buyuk(String c) => switch (c) { 'i' => 'İ', 'ı' => 'I', _ => c.toUpperCase() };
  final b = StringBuffer();
  var basta = true;
  for (final c in s.split('')) {
    b.write(basta ? buyuk(c) : kucuk(c));
    basta = c == ' ' || c == '-' || c == '(' || c == '/';
  }
  return b.toString();
}

class Place {
  const Place(this.id, this.name);
  final int id;
  final String name;
}

/// Seçili konum (Diyanet ülke/şehir/ilçe kodlarıyla).
class Konum {
  const Konum({
    required this.ulkeId,
    required this.sehirId,
    required this.ilceId,
    required this.sehir,
    required this.ilce,
    this.enlem,
    this.boylam,
  });

  final int ulkeId, sehirId, ilceId;
  final String sehir, ilce;

  /// İlçenin yaklaşık koordinatı (GPS'ten ya da adresten). İnternetsiz hesap ve mesafe için.
  final double? enlem, boylam;

  Konum koordinatla(double enlem, double boylam) => Konum(
      ulkeId: ulkeId, sehirId: sehirId, ilceId: ilceId, sehir: sehir, ilce: ilce,
      enlem: enlem, boylam: boylam);

  String get label => ilce == sehir ? sehirAd : '$ilceAd, $sehirAd';
  String get ilceAd => duzAd(ilce);
  String get sehirAd => duzAd(sehir);

  Map<String, dynamic> toJson() => {
        'ulkeId': ulkeId,
        'sehirId': sehirId,
        'ilceId': ilceId,
        'sehir': sehir,
        'ilce': ilce,
        if (enlem != null) 'enlem': enlem,
        if (boylam != null) 'boylam': boylam,
      };

  factory Konum.fromJson(Map<String, dynamic> j) => Konum(
        ulkeId: j['ulkeId'],
        sehirId: j['sehirId'],
        ilceId: j['ilceId'],
        sehir: j['sehir'],
        ilce: j['ilce'],
        enlem: (j['enlem'] as num?)?.toDouble(),
        boylam: (j['boylam'] as num?)?.toDouble(),
      );
}

/// Vakit girince ne olacağı.
enum UyariModu { ezan, uyari, sessiz, kapali }

extension UyariModuAd on UyariModu {
  String get ad => const {
        UyariModu.ezan: 'Ezan sesi',
        UyariModu.uyari: 'Kısa uyarı',
        UyariModu.sessiz: 'Sessiz bildirim',
        UyariModu.kapali: 'Kapalı',
      }[this]!;

  String get kisaAd => const {
        UyariModu.ezan: 'Ezan',
        UyariModu.uyari: 'Kısa uyarı',
        UyariModu.sessiz: 'Sessiz',
        UyariModu.kapali: 'Kapalı',
      }[this]!;
}

class VakitAyari {
  const VakitAyari({required this.mod, required this.oncedenDk});
  final UyariModu mod;

  /// 0 = önceden uyarı yok.
  final int oncedenDk;

  static const oncedenSecenekleri = [0, 5, 10, 15, 30, 45];

  VakitAyari copyWith({UyariModu? mod, int? oncedenDk}) =>
      VakitAyari(mod: mod ?? this.mod, oncedenDk: oncedenDk ?? this.oncedenDk);

  Map<String, dynamic> toJson() => {'mod': mod.name, 'onceden': oncedenDk};
  factory VakitAyari.fromJson(Map<String, dynamic> j) => VakitAyari(
        mod: UyariModu.values.byName(j['mod']),
        oncedenDk: j['onceden'],
      );

  static VakitAyari varsayilan(Vakit v) => v == Vakit.gunes
      ? const VakitAyari(mod: UyariModu.kapali, oncedenDk: 0)
      : const VakitAyari(mod: UyariModu.ezan, oncedenDk: 0);
}

/// Özel gün dönemi. [end] null ise devam ediyor.
class OzelGunDonemi {
  const OzelGunDonemi(this.start, this.end);
  final DateTime start;
  final DateTime? end;

  int gunSayisi(DateTime now) =>
      (end ?? now).difference(DateTime(start.year, start.month, start.day)).inDays + 1;

  Map<String, dynamic> toJson() =>
      {'start': start.toIso8601String(), 'end': end?.toIso8601String()};
  factory OzelGunDonemi.fromJson(Map<String, dynamic> j) => OzelGunDonemi(
        DateTime.parse(j['start']),
        j['end'] == null ? null : DateTime.parse(j['end']),
      );
}
