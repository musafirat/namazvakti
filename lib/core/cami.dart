import 'dart:math' as math;

class Cami {
  const Cami(this.ad, this.enlem, this.boylam, this.mesafeM);
  final String ad;
  final double enlem, boylam;
  final double mesafeM;
}

/// İki nokta arasındaki mesafe (metre).
double mesafe(double lat1, double lon1, double lat2, double lon2) {
  double r(double d) => d * math.pi / 180;
  final a = math.pow(math.sin(r(lat2 - lat1) / 2), 2) +
      math.cos(r(lat1)) * math.cos(r(lat2)) * math.pow(math.sin(r(lon2 - lon1) / 2), 2);
  return 6371000 * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

/// OpenStreetMap Overpass sorgusu: [yaricapM] içindeki camiler ve mescitler.
String overpassSorgusu(double enlem, double boylam, int yaricapM) =>
    '[out:json][timeout:25];'
    'nwr["amenity"="place_of_worship"]["religion"="muslim"](around:$yaricapM,$enlem,$boylam);'
    'out center 100;';

/// Overpass yanıtını mesafeye göre sıralı cami listesine çevirir.
List<Cami> overpassCoz(Map<String, dynamic> json, double enlem, double boylam) {
  final out = <Cami>[];
  for (final e in (json['elements'] as List? ?? const [])) {
    final lat = (e['lat'] ?? e['center']?['lat']) as num?;
    final lon = (e['lon'] ?? e['center']?['lon']) as num?;
    if (lat == null || lon == null) continue;
    final tags = (e['tags'] as Map?) ?? const {};
    final ad = (tags['name:tr'] ?? tags['name'] ?? 'İsimsiz cami') as String;
    out.add(Cami(ad, lat.toDouble(), lon.toDouble(),
        mesafe(enlem, boylam, lat.toDouble(), lon.toDouble())));
  }
  out.sort((a, b) => a.mesafeM.compareTo(b.mesafeM));
  return out;
}

String mesafeYazi(double m) =>
    m < 1000 ? '${m.round()} m' : '${(m / 1000).toStringAsFixed(1)} km';
