/// Türkçe tarih yazımı.
const miladiAylar = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
];
const gunAdlari = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
const kisaGunAdlari = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

/// "28 Kasım"
String gunAy(DateTime d) => '${d.day} ${miladiAylar[d.month - 1]}';

/// "1 Aralık Salı"
String gunAyHafta(DateTime d) => '${gunAy(d)} ${gunAdlari[d.weekday - 1]}';

/// "31 Ekim – 5 Kasım" ya da aynı aydaysa "3 – 9 Ekim"
String aralik(DateTime a, DateTime b) => a.month == b.month && a.year == b.year
    ? '${a.day} – ${gunAy(b)}'
    : '${gunAy(a)} – ${gunAy(b)}';

const _sesliler = 'aıoueiöüâîû';
const _kalin = 'aıouâû';

String _sonSesli(String s) {
  for (final c in s.toLowerCase().split('').reversed) {
    if (_sesliler.contains(c)) return c;
  }
  return 'e';
}

/// Özel ada yönelme eki: "Ankara'ya", "İzmir'e".
String yonelme(String ad) {
  final a = _kalin.contains(_sonSesli(ad)) ? 'a' : 'e';
  final son = (ad.isEmpty ? '' : ad.substring(ad.length - 1).toLowerCase());
  return "$ad'${_sesliler.contains(son) ? 'y' : ''}$a";
}

/// Özel ada bulunma eki: "Üsküdar'da", "Konak'ta", "İzmit'te".
String bulunma(String ad) {
  final a = _kalin.contains(_sonSesli(ad)) ? 'a' : 'e';
  final son = (ad.isEmpty ? '' : ad.substring(ad.length - 1).toLowerCase());
  return "$ad'${'fstkçşhp'.contains(son) ? 't' : 'd'}$a";
}

