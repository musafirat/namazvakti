import 'dart:convert';

import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/cami.dart';
import '../services/cihaz.dart';
import '../services/diyanet_api.dart';
import '../services/konum_servisi.dart';

/// Yakındaki camiler: OpenStreetMap verisi, ücretsiz ve anahtarsız.
class CamiHaritasi extends StatefulWidget {
  const CamiHaritasi({super.key});

  @override
  State<CamiHaritasi> createState() => _CamiHaritasiState();
}

class _CamiHaritasiState extends State<CamiHaritasi> {
  LatLng? _ben;
  List<Cami>? _camiler;
  String? _hata;

  @override
  void initState() {
    super.initState();
    _yukle();
  }

  /// Overpass sunucuları; ana sunucu sık sık meşgul (429/504) olduğu için sırayla denenir.
  static const _sunucular = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.private.coffee/api/interpreter',
    'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
  ];

  Future<void> _yukle() async {
    setState(() {
      _hata = null;
      _camiler = null;
    });
    try {
      // Kapalı alanda GPS 20 sn içinde konum bulamayabilir; o zaman son bilinen konum kullanılır.
      Position? bulunan;
      try {
        bulunan = await KonumServisi(DiyanetApi()).konumAl();
      } catch (_) {
        bulunan = await Geolocator.getLastKnownPosition();
      }
      final pos = bulunan;
      if (!mounted) return;
      if (pos == null) {
        setState(() => _hata = 'Yakındaki camiler için konum izni ve GPS gerekli.');
        return;
      }
      setState(() => _ben = LatLng(pos.latitude, pos.longitude));
      Object? sonHata;
      for (final adres in _sunucular) {
        try {
          final res = await http.post(
            Uri.parse(adres),
            headers: {'User-Agent': 'Mihrabim/1.0 (Android)'},
            body: {'data': overpassSorgusu(pos.latitude, pos.longitude, 3000)},
          ).timeout(const Duration(seconds: 25));
          if (res.statusCode != 200) throw Exception('yanıt ${res.statusCode}');
          final list = overpassCoz(
              jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
              pos.latitude, pos.longitude);
          if (mounted) setState(() => _camiler = list);
          return;
        } catch (e) {
          sonHata = e;
        }
      }
      throw sonHata!;
    } catch (e) {
      if (mounted) {
        setState(() => _hata = 'Camiler yüklenemedi. İnternet bağlantısını kontrol edip tekrar deneyin.\n\n($e)');
      }
    }
  }

  Future<void> _yolTarifi(Cami c) async {
    if (ios) {
      // iPhone'da Apple Haritalar açılır.
      await launchUrl(Uri.parse('https://maps.apple.com/?ll=${c.enlem},${c.boylam}&q=${Uri.encodeComponent(c.ad)}'),
          mode: LaunchMode.externalApplication);
      return;
    }
    final geo = Uri.parse('geo:${c.enlem},${c.boylam}?q=${c.enlem},${c.boylam}(${Uri.encodeComponent(c.ad)})');
    if (!await launchUrl(geo)) {
      await launchUrl(
        Uri.parse('https://www.openstreetmap.org/?mlat=${c.enlem}&mlon=${c.boylam}#map=18/${c.enlem}/${c.boylam}'),
        mode: LaunchMode.externalApplication,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Yakındaki camiler')),
      body: _hata != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_hata!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: _yukle, child: const Text('Tekrar dene')),
                ]),
              ),
            )
          : _ben == null
              ? const Center(child: CircularProgressIndicator())
              : Column(children: [
                  SizedBox(
                    height: 300,
                    child: FlutterMap(
                      options: MapOptions(initialCenter: _ben!, initialZoom: 14.5),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.musafirat.namaz_vakti',
                        ),
                        MarkerLayer(markers: [
                          Marker(
                            point: _ben!,
                            child: Icon(Icons.my_location, color: cs.primary),
                          ),
                          for (final c in _camiler ?? const <Cami>[])
                            Marker(
                              point: LatLng(c.enlem, c.boylam),
                              child: GestureDetector(
                                onTap: () => _yolTarifi(c),
                                child: Icon(Icons.mosque, color: cs.tertiary, size: 30),
                              ),
                            ),
                        ]),
                        SimpleAttributionLayer(builder: (_) => const Text('© OpenStreetMap katkıcıları')),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _camiler == null
                        ? const Center(child: CircularProgressIndicator())
                        : _camiler!.isEmpty
                            ? const Center(child: Text('3 km içinde cami bulunamadı.'))
                            : ListView.builder(
                                itemCount: _camiler!.length,
                                itemBuilder: (_, i) {
                                  final c = _camiler![i];
                                  return ListTile(
                                    leading: const Icon(Icons.mosque),
                                    title: Text(c.ad),
                                    subtitle: Text(mesafeYazi(c.mesafeM)),
                                    trailing: const Icon(Icons.directions),
                                    onTap: () => _yolTarifi(c),
                                  );
                                },
                              ),
                  ),
                ]),
    );
  }
}
