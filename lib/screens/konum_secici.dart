import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../services/diyanet_api.dart';
import '../services/konum_servisi.dart';

/// GPS ile ya da elle ülke/şehir/ilçe seçerek konum belirler.
class KonumSecici extends StatefulWidget {
  const KonumSecici({super.key});

  static Future<Konum?> ac(BuildContext context) => Navigator.of(context)
      .push<Konum>(MaterialPageRoute(builder: (_) => const KonumSecici()));

  @override
  State<KonumSecici> createState() => _KonumSeciciState();
}

class _KonumSeciciState extends State<KonumSecici> {
  final _api = DiyanetApi();
  bool _bekle = false;
  String? _hata;

  Future<void> _gps() async {
    setState(() {
      _bekle = true;
      _hata = null;
    });
    try {
      final servis = KonumServisi(_api);
      final pos = await servis.konumAl();
      if (pos == null) {
        _hata = 'Konum alınamadı. Konum iznini ve GPS\'i kontrol edin ya da elle seçin.';
      } else {
        final k = await servis.enYakinIlce(pos);
        if (k != null && mounted) return Navigator.pop(context, k);
        _hata = 'Bu konum için ilçe bulunamadı. Lütfen elle seçin.';
      }
    } catch (e) {
      _hata = 'Bağlantı hatası: $e';
    }
    if (mounted) setState(() => _bekle = false);
  }

  Future<void> _elle() async {
    final nav = Navigator.of(context);
    final ulke = await nav.push<Place>(MaterialPageRoute(
      builder: (_) => _Liste(baslik: 'Ülke seçin', yukle: _api.ulkeler, oncelikli: 'TÜRKİYE'),
    ));
    if (ulke == null) return;
    final sehir = await nav.push<Place>(MaterialPageRoute(
      builder: (_) => _Liste(baslik: 'Şehir seçin', yukle: () => _api.sehirler(ulke.id)),
    ));
    if (sehir == null) return;
    final ilce = await nav.push<Place>(MaterialPageRoute(
      builder: (_) => _Liste(baslik: 'İlçe seçin', yukle: () => _api.ilceler(sehir.id)),
    ));
    if (ilce == null || !mounted) return;
    nav.pop(Konum(
      ulkeId: ulke.id,
      sehirId: sehir.id,
      ilceId: ilce.id,
      sehir: sehir.name,
      ilce: ilce.name,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Konum')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: _bekle ? null : _gps,
              icon: const Icon(Icons.my_location),
              label: const Text('Konumumu bul'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _bekle ? null : _elle,
              icon: const Icon(Icons.list),
              label: const Text('Elle seç'),
            ),
            const SizedBox(height: 24),
            if (_bekle) const Center(child: CircularProgressIndicator()),
            if (_hata != null)
              Text(_hata!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ),
      ),
    );
  }
}

class _Liste extends StatefulWidget {
  const _Liste({required this.baslik, required this.yukle, this.oncelikli});
  final String baslik;
  final Future<List<Place>> Function() yukle;
  final String? oncelikli;

  @override
  State<_Liste> createState() => _ListeState();
}

class _ListeState extends State<_Liste> {
  late final Future<List<Place>> _f = widget.yukle();
  String _ara = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.baslik)),
      body: FutureBuilder<List<Place>>(
        future: _f,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Liste alınamadı: ${snap.error}'));
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final n = normalize(_ara);
          final list = snap.data!.where((p) => normalize(p.name).contains(n)).toList()
            ..sort((a, b) {
              if (a.name == widget.oncelikli) return -1;
              if (b.name == widget.oncelikli) return 1;
              return 0;
            });
          return Column(children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search), hintText: 'Ara'),
                onChanged: (v) => setState(() => _ara = v),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: list.length,
                itemBuilder: (_, i) => ListTile(
                  title: Text(duzAd(list[i].name)),
                  onTap: () => Navigator.pop(context, list[i]),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}
