import 'package:material_ui/material_ui.dart';

import '../core/hicri.dart';
import '../core/tarih.dart';
import '../services/store.dart';
import '../ui/parcalar.dart';
import '../ui/tema.dart';

/// Miladi ay görünümünde hicri günler.
class HicriTakvim extends StatefulWidget {
  const HicriTakvim({super.key, required this.store});
  final Store store;

  @override
  State<HicriTakvim> createState() => _HicriTakvimState();
}

class _HicriTakvimState extends State<HicriTakvim> {
  late final HicriHesap _h = HicriHesap.diyanetle(widget.store.gunler);
  late DateTime _ay = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final ana = Theme.of(context).colorScheme.primary;
    final now = DateTime.now();
    final bugun = DateTime(now.year, now.month, now.day);
    final ozel = {for (final d in yaklasanDiniGunler(_h, DateTime(_ay.year, _ay.month), gunSayisi: 45)) d.tarih: d};
    final gunSayisi = DateUtils.getDaysInMonth(_ay.year, _ay.month);
    final bosluk = _ay.weekday - 1;
    final buAyinGunleri = ozel.values.where((d) => d.tarih.month == _ay.month && d.tarih.year == _ay.year).toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 24), children: [
          const SayfaBasligi('Hicri takvim'),
          const SizedBox(height: 4),
          Text(_h.hicri(bugun).toString(),
              textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: ana)),
          const SizedBox(height: 12),
          Row(children: [
            IconButton(
              tooltip: 'Önceki ay',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => setState(() => _ay = DateTime(_ay.year, _ay.month - 1)),
            ),
            Expanded(
              child: Text('${miladiAylar[_ay.month - 1]} ${_ay.year}',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: r.yazi)),
            ),
            IconButton(
              tooltip: 'Sonraki ay',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => setState(() => _ay = DateTime(_ay.year, _ay.month + 1)),
            ),
          ]),
          Kutu(
            padding: const EdgeInsets.all(8),
            child: GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 0.8,
              children: [
                for (final g in kisaGunAdlari)
                  Center(child: Text(g, style: TextStyle(fontSize: 12, color: r.soluk))),
                for (var i = 0; i < bosluk; i++) const SizedBox(),
                for (var d = 1; d <= gunSayisi; d++)
                  () {
                    final gun = DateTime(_ay.year, _ay.month, d);
                    final h = _h.hicri(gun);
                    final buGun = gun == bugun;
                    final dini = ozel.containsKey(gun);
                    return Container(
                      margin: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: buGun ? r.ana : (dini ? r.krem : null),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text('$d',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700, color: buGun ? r.anaUstu : r.yazi)),
                        Text(h.gun == 1 ? hicriAylar[h.ay - 1].substring(0, 3) : '${h.gun}',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: h.gun == 1 ? FontWeight.w800 : FontWeight.w600,
                                color: buGun ? r.anaSoluk : (dini ? r.kremBaslik : ana))),
                      ]),
                    );
                  }(),
              ],
            ),
          ),
          if (buAyinGunleri.isNotEmpty) ...[
            const SizedBox(height: 16),
            Kutu(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(children: [for (final d in buAyinGunleri) DiniGunSatiri(d, bugun)]),
            ),
          ],
        ]),
      ),
    );
  }
}

class DiniGunSatiri extends StatelessWidget {
  const DiniGunSatiri(this.d, this.bugun, {super.key});
  final DiniGun d;
  final DateTime bugun;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final kalan = d.tarih.difference(bugun).inDays;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(d.ad, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: r.yazi)),
            const SizedBox(height: 2),
            Text('${gunAyHafta(d.tarih)}${d.gece ? ' (gecesi)' : ''}', style: TextStyle(fontSize: 13, color: r.soluk)),
          ]),
        ),
        Text(kalan == 0 ? 'Bugün' : (kalan == 1 ? 'Yarın' : '$kalan gün'),
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: kalan <= 1 ? Theme.of(context).colorScheme.primary : r.soluk)),
      ]),
    );
  }
}

/// Önümüzdeki bir yılın dini günleri ve kandilleri.
class DiniGunlerEkrani extends StatelessWidget {
  const DiniGunlerEkrani({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final now = DateTime.now();
    final bugun = DateTime(now.year, now.month, now.day);
    final liste = yaklasanDiniGunler(HicriHesap.diyanetle(store.gunler), now);
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 24), children: [
          const SayfaBasligi('Dini günler'),
          const SizedBox(height: 8),
          Kutu(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: [for (final d in liste) DiniGunSatiri(d, bugun)]),
          ),
          const SizedBox(height: 10),
          Text('Tarihler Diyanet takvimine göre hesaplanır; resmî ilanla bir gün fark olabilir.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: r.soluk)),
        ]),
      ),
    );
  }
}
