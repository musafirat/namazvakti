import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../ui/parcalar.dart';
import '../ui/tema.dart';

/// Sürüm, derlemede `--dart-define=SURUM=...` ile verilir.
const surum = String.fromEnvironment('SURUM', defaultValue: 'geliştirme');

class Hakkinda extends StatelessWidget {
  const Hakkinda({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final ana = Theme.of(context).colorScheme.primary;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 24), children: [
          const SayfaBasligi('Hakkında'),
          const SizedBox(height: 16),
          Center(
            child: Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: r.acikYesil, borderRadius: BorderRadius.circular(20)),
              child: Text('M', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: ana)),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text('Mihrabım', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: r.yazi)),
          ),
          Center(child: Text('Sürüm $surum', style: TextStyle(fontSize: 13, color: r.soluk))),
          const SizedBox(height: 24),
          Kutu(
            renk: r.krem,
            child: Text(
              'Bu uygulama Allah rızası için yapılmıştır.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, height: 1.4, fontWeight: FontWeight.w700, color: r.kremYazi),
            ),
          ),
          const SizedBox(height: 12),
          Kutu(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _Satir('Geliştiren', 'Musa FIRAT'),
              const SizedBox(height: 12),
              InkWell(
                onTap: () => launchUrl(Uri.parse('mailto:hi@musafirat.com')),
                child: _Satir('E-posta', 'hi@musafirat.com', renk: ana),
              ),
              const SizedBox(height: 12),
              _Satir('Reklam', 'Reklamsızdır'),
              const SizedBox(height: 12),
              _Satir('Vakitler', 'Diyanet İşleri Başkanlığı'),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Satir extends StatelessWidget {
  const _Satir(this.baslik, this.deger, {this.renk});
  final String baslik, deger;
  final Color? renk;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Row(children: [
      Expanded(child: Text(baslik, style: TextStyle(fontSize: 14, color: r.soluk))),
      Text(deger, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: renk ?? r.yazi)),
    ]);
  }
}
