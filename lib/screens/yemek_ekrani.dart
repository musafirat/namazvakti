import 'package:material_ui/material_ui.dart';

import '../core/gunluk.dart';
import '../ui/parcalar.dart';
import '../ui/tema.dart';

/// Günün yemeğinin malzemeleri ve tarifi.
class YemekEkrani extends StatelessWidget {
  const YemekEkrani({super.key, required this.yemek});
  final Yemek yemek;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 24), children: [
          const SayfaBasligi('Günün yemeği'),
          const SizedBox(height: 8),
          Kutu(
            renk: r.krem,
            yaricap: 20,
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Etiket(yemek.tur, renk: r.kremBaslik),
              const SizedBox(height: 6),
              Text(yemek.ad, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: r.kremYazi)),
            ]),
          ),
          const SizedBox(height: 12),
          Kutu(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Etiket('Malzemeler'),
              const SizedBox(height: 10),
              for (final m in yemek.malzemeler)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 7, right: 10),
                      child: Container(
                          width: 6, height: 6, decoration: BoxDecoration(color: r.amber, shape: BoxShape.circle)),
                    ),
                    Expanded(child: Text(m, style: TextStyle(fontSize: 15, height: 1.4, color: r.yazi))),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: 12),
          Kutu(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Etiket('Hazırlanışı'),
              const SizedBox(height: 10),
              Text(yemek.tarif, style: TextStyle(fontSize: 15, height: 1.55, color: r.yazi)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
            child: Text('Ölçüler yaklaşık 4 kişiliktir. Her gün yeni bir öneri gelir.',
                style: TextStyle(fontSize: 12, color: r.soluk)),
          ),
        ]),
      ),
    );
  }
}
