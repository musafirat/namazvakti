import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/cami.dart';

void main() {
  test('Overpass yanıtı mesafeye göre sıralanır, alan merkezi okunur', () {
    final list = overpassCoz({
      'elements': [
        {'type': 'way', 'center': {'lat': 41.02, 'lon': 28.98}, 'tags': {'name': 'Uzak Camii'}},
        {'type': 'node', 'lat': 41.0085, 'lon': 28.9790, 'tags': {'name': 'Yakın Camii', 'name:tr': 'Yakın Camii'}},
        {'type': 'node', 'lat': 41.01, 'lon': 28.979},
        {'type': 'relation', 'tags': {'name': 'Konumsuz'}},
      ],
    }, 41.0082, 28.9784);
    expect(list.map((c) => c.ad), ['Yakın Camii', 'İsimsiz cami', 'Uzak Camii']);
    expect(list.first.mesafeM, lessThan(100));
  });

  test('mesafe ve yazımı', () {
    expect(mesafe(41.0, 29.0, 41.0, 29.0), 0);
    expect(mesafe(41.0, 29.0, 42.0, 29.0), closeTo(111195, 200));
    expect(mesafeYazi(850), '850 m');
    expect(mesafeYazi(2340), '2.3 km');
  });
}
