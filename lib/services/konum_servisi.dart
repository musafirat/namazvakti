import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/widgets.dart' show Locale;

import '../core/models.dart';
import 'diyanet_api.dart';

/// Türkçe büyük/küçük harf ve şapka farklarını yok sayarak karşılaştırma anahtarı.
String normalize(String s) {
  const map = {
    'İ': 'i', 'I': 'i', 'ı': 'i', 'Ş': 's', 'ş': 's', 'Ğ': 'g', 'ğ': 'g',
    'Ü': 'u', 'ü': 'u', 'Ö': 'o', 'ö': 'o', 'Ç': 'c', 'ç': 'c',
    'Â': 'a', 'â': 'a', 'Î': 'i', 'î': 'i', 'Û': 'u', 'û': 'u',
  };
  final b = StringBuffer();
  for (final ch in s.split('')) {
    b.write(map[ch] ?? ch.toLowerCase());
  }
  return b.toString().replaceAll(RegExp(r'[^a-z0-9]'), '');
}

/// [ad] ile eşleşen yeri bulur; tam eşleşme yoksa içeren ilk yeri döndürür.
Place? eslestir(List<Place> yerler, String? ad) {
  if (ad == null || ad.isEmpty) return null;
  final n = normalize(ad);
  for (final p in yerler) {
    if (normalize(p.name) == n) return p;
  }
  for (final p in yerler) {
    final pn = normalize(p.name);
    if (pn.isNotEmpty && (pn.contains(n) || n.contains(pn))) return p;
  }
  return null;
}

class KonumServisi {
  KonumServisi(this.api);
  final DiyanetApi api;

  /// İzin ister ve konumu alır. [arkaPlan] true ise izin istemez, son bilinen konumu kullanır.
  Future<Position?> konumAl({bool arkaPlan = false}) async {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var izin = await Geolocator.checkPermission();
    if (izin == LocationPermission.denied && !arkaPlan) {
      izin = await Geolocator.requestPermission();
    }
    if (izin == LocationPermission.denied || izin == LocationPermission.deniedForever) {
      return null;
    }
    if (arkaPlan) return Geolocator.getLastKnownPosition();
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 20),
      ),
    );
  }

  /// GPS konumunu Diyanet'in il/ilçe listesiyle eşleştirir (şimdilik Türkiye içi).
  Future<Konum?> enYakinIlce(Position pos) async {
    final marks = await Geocoding(locale: const Locale('tr', 'TR'))
        .placemarkFromCoordinates(pos.latitude, pos.longitude);
    if (marks.isEmpty) return null;
    final m = marks.first;
    if (m.isoCountryCode != null && m.isoCountryCode != 'TR') return null;

    final sehir = eslestir(await api.sehirler(DiyanetApi.turkiyeId), m.administrativeArea);
    if (sehir == null) return null;
    final ilceler = await api.ilceler(sehir.id);
    final ilce = eslestir(ilceler, m.subAdministrativeArea) ??
        eslestir(ilceler, m.locality) ??
        eslestir(ilceler, sehir.name) ??
        (ilceler.isEmpty ? null : ilceler.first);
    if (ilce == null) return null;
    return Konum(
      ulkeId: DiyanetApi.turkiyeId,
      sehirId: sehir.id,
      ilceId: ilce.id,
      sehir: sehir.name,
      ilce: ilce.name,
      enlem: pos.latitude,
      boylam: pos.longitude,
    );
  }

  /// Elle seçilen ilçeye adresinden yaklaşık koordinat ekler (bulunamazsa olduğu gibi döner).
  static Future<Konum> koordinatEkle(Konum k) async {
    if (k.enlem != null) return k;
    try {
      final l = await Geocoding(locale: const Locale('tr', 'TR'))
          .locationFromAddress('${k.ilce}, ${k.sehir}');
      if (l.isNotEmpty) return k.koordinatla(l.first.latitude, l.first.longitude);
    } catch (_) {
      // Koordinat yalnızca yedek hesap ve mesafe için; yoksa da çalışır.
    }
    return k;
  }
}
