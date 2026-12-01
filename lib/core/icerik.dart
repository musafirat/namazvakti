import 'dart:convert';

import 'models.dart';

class Metin {
  const Metin({required this.tur, required this.vakit, required this.kaynak, required this.metin});
  final String tur; // 'Ayet' veya 'Hadis'
  final String vakit; // Vakit adı, 'genel' veya 'cuma'
  final String kaynak, metin;

  String get kisa => '$metin ($kaynak)';
}

/// Ayet/hadis havuzu. Her vakit için o vakte etiketli ve genel metinlerden,
/// güne ve vakte göre değişen bir tanesini seçer.
class Icerik {
  Icerik(this.metinler);
  final List<Metin> metinler;

  factory Icerik.fromJson(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    Metin m(String tur, dynamic e) => Metin(
        tur: tur, vakit: e['vakit'], kaynak: e['kaynak'], metin: e['metin']);
    return Icerik([
      for (final e in j['ayetler']) m('Ayet', e),
      for (final e in j['hadisler']) m('Hadis', e),
    ]);
  }

  Metin? sec(Vakit vakit, DateTime gun) {
    final cuma = gun.weekday == DateTime.friday;
    final havuz = metinler
        .where((m) =>
            m.vakit == vakit.name ||
            m.vakit == 'genel' ||
            (cuma && m.vakit == 'cuma'))
        .toList();
    if (havuz.isEmpty) return null;
    final gunNo = DateTime.utc(gun.year, gun.month, gun.day)
            .difference(DateTime.utc(2024))
            .inDays;
    return havuz[(gunNo * Vakit.values.length + vakit.index) % havuz.length];
  }
}
