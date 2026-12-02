import 'package:material_ui/material_ui.dart';

import '../core/gunluk.dart';
import '../ui/parcalar.dart';
import '../ui/tema.dart';

/// Aranabilir İslami terimler sözlüğü.
class SozlukEkrani extends StatefulWidget {
  const SozlukEkrani({super.key});

  @override
  State<SozlukEkrani> createState() => _SozlukEkraniState();
}

class _SozlukEkraniState extends State<SozlukEkrani> {
  Sozluk? _sozluk;
  String _ara = '';

  @override
  void initState() {
    super.initState();
    Sozluk.yukle().then((s) => setState(() => _sozluk = s));
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final s = _sozluk;
    final sonuc = s?.ara(_ara) ?? const <Terim>[];
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: SayfaBasligi('İslami sözlük')),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: s == null ? 'Ara' : '${s.terimler.length} terim içinde ara',
                filled: true,
                fillColor: r.kart,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
              onChanged: (v) => setState(() => _ara = v),
            ),
          ),
          Expanded(
            child: s == null
                ? const Center(child: CircularProgressIndicator())
                : sonuc.isEmpty
                    ? Center(child: Text('Sonuç bulunamadı.', style: TextStyle(color: r.soluk)))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        itemCount: sonuc.length + 1,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) => i == sonuc.length
                            ? Padding(
                                padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                                child: Text(s.kaynak, style: TextStyle(fontSize: 12, height: 1.4, color: r.soluk)),
                              )
                            : Kutu(
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(sonuc[i].kelime,
                                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: r.yazi)),
                                  const SizedBox(height: 4),
                                  Text(sonuc[i].anlam, style: TextStyle(fontSize: 14, height: 1.45, color: r.soluk)),
                                ]),
                              ),
                      ),
          ),
        ]),
      ),
    );
  }
}
