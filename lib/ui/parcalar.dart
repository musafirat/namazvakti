import 'package:material_ui/material_ui.dart';

import 'tema.dart';

/// Tasarımdaki ortak parçalar.

/// Geri düğmeli sayfa başlığı.
class SayfaBasligi extends StatelessWidget {
  const SayfaBasligi(this.baslik, {super.key, this.geri = true, this.sag});
  final String baslik;
  final bool geri;
  final Widget? sag;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(geri ? 8 : 4, 8, 8, 4),
      child: Row(children: [
        if (geri)
          IconButton(
            tooltip: 'Geri',
            icon: const Icon(Icons.chevron_left, size: 28),
            onPressed: () => Navigator.maybePop(context),
          ),
        Expanded(
          child: Text(baslik,
              style: TextStyle(fontSize: geri ? 22 : 24, fontWeight: FontWeight.w800, color: context.renk.yazi)),
        ),
        ?sag,
      ]),
    );
  }
}

/// Beyaz yuvarlak köşeli kutu.
class Kutu extends StatelessWidget {
  const Kutu({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.renk, this.kenar, this.yaricap = 18});
  final Widget child;
  final EdgeInsets padding;
  final Color? renk;
  final Color? kenar;
  final double yaricap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: renk ?? context.renk.kart,
        borderRadius: BorderRadius.circular(yaricap),
        border: kenar == null ? null : Border.all(color: kenar!, width: 2),
      ),
      child: child,
    );
  }
}

/// Gri zeminli parçalı seçici (sekme/segment).
class Segment<T> extends StatelessWidget {
  const Segment({super.key, required this.secenekler, required this.secili, required this.degisti, this.dolu = true});
  final List<(T, String)> secenekler;
  final T secili;
  final ValueChanged<T> degisti;

  /// true: seçili parça koyu yeşil; false: seçili parça beyaz (sekme görünümü).
  final bool dolu;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: r.segment, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        for (final (v, ad) in secenekler)
          Expanded(
            child: Semantics(
              selected: v == secili,
              button: true,
              child: GestureDetector(
                onTap: () => degisti(v),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: v == secili ? (dolu ? r.ana : r.kart) : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(ad,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: v == secili ? FontWeight.w800 : FontWeight.w600,
                        color: v == secili ? (dolu ? r.anaUstu : r.ana) : r.yazi,
                      )),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Yuvarlak seçim düğmesi (5 dk, 10 dk...).
class Secim extends StatelessWidget {
  const Secim(this.ad, {super.key, required this.secili, required this.onTap});
  final String ad;
  final bool secili;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Material(
      color: secili ? r.ana : r.kart,
      shape: StadiumBorder(side: secili ? BorderSide.none : BorderSide(color: r.cizgi)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 36,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            // widthFactor: Wrap içinde yazı kadar genişlesin.
            child: Center(
              widthFactor: 1,
              child: Text(ad,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: secili ? FontWeight.w700 : FontWeight.w600,
                      color: secili ? r.anaUstu : r.yazi)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Başlık + alt yazı + anahtar satırı.
class AnahtarSatiri extends StatelessWidget {
  const AnahtarSatiri({super.key, required this.baslik, this.alt, required this.deger, required this.degisti});
  final String baslik;
  final String? alt;
  final bool deger;
  final ValueChanged<bool> degisti;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return MergeSemantics(
      child: InkWell(
        onTap: () => degisti(!deger),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(baslik, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: r.yazi)),
                if (alt != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(alt!, style: TextStyle(fontSize: 13, color: r.soluk)),
                  ),
              ]),
            ),
            Switch(value: deger, onChanged: degisti),
          ]),
        ),
      ),
    );
  }
}

/// Bölüm başlığı (küçük, büyük harf).
class Etiket extends StatelessWidget {
  const Etiket(this.yazi, {super.key, this.renk});
  final String yazi;
  final Color? renk;

  @override
  Widget build(BuildContext context) => Text(
        yazi.toUpperCase(),
        style: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1, color: renk ?? context.renk.soluk),
      );
}

/// İlerleme çubuğu (ana ekran sayacı).
class Cubuk extends StatelessWidget {
  const Cubuk({super.key, required this.oran, required this.zemin, required this.dolgu});
  final double oran;
  final Color zemin, dolgu;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: LinearProgressIndicator(
            value: oran.clamp(0, 1), minHeight: 6, backgroundColor: zemin, color: dolgu),
      );
}
