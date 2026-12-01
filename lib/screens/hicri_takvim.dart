import 'package:material_ui/material_ui.dart';

import '../core/hicri.dart';
import '../services/store.dart';
import 'ozel_gun_ekrani.dart' show tarih;

const _gunler = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
const _miladiAylar = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
];

/// Miladi ay görünümünde hicri günler ve yaklaşan dini günler.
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
    final now = DateTime.now();
    final bugun = DateTime(now.year, now.month, now.day);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final diniGunler = yaklasanDiniGunler(_h, now);
    final ozelTarihler = {for (final d in diniGunler) d.tarih};
    final gunSayisi = DateUtils.getDaysInMonth(_ay.year, _ay.month);
    final bosluk = _ay.weekday - 1;

    return Scaffold(
      appBar: AppBar(title: const Text('Hicri takvim')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(_h.hicri(bugun).toString(), textAlign: TextAlign.center, style: t.headlineSmall),
        const SizedBox(height: 16),
        Row(children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () => setState(() => _ay = DateTime(_ay.year, _ay.month - 1)),
          ),
          Expanded(
            child: Text('${_miladiAylar[_ay.month - 1]} ${_ay.year}',
                textAlign: TextAlign.center, style: t.titleMedium),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () => setState(() => _ay = DateTime(_ay.year, _ay.month + 1)),
          ),
        ]),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.8,
          children: [
            for (final g in _gunler) Center(child: Text(g, style: t.labelSmall)),
            for (var i = 0; i < bosluk; i++) const SizedBox(),
            for (var d = 1; d <= gunSayisi; d++)
              () {
                final gun = DateTime(_ay.year, _ay.month, d);
                final h = _h.hicri(gun);
                final ozel = ozelTarihler.contains(gun);
                return Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: gun == bugun
                        ? cs.primaryContainer
                        : ozel
                            ? cs.tertiaryContainer
                            : null,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('$d', style: t.titleSmall),
                    Text(h.gun == 1 ? hicriAylar[h.ay - 1].substring(0, 3) : '${h.gun}',
                        style: t.labelSmall?.copyWith(color: cs.primary)),
                  ]),
                );
              }(),
          ],
        ),
        const SizedBox(height: 24),
        Text('Dini günler', style: t.titleMedium),
        const SizedBox(height: 4),
        Text(
          'Tarihler Diyanet takvimine göre hesaplanır; resmî ilanla bir gün fark olabilir.',
          style: t.bodySmall,
        ),
        for (final d in diniGunler)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(d.ad),
            subtitle: Text('${tarih(d.tarih)} ${_gunler[d.tarih.weekday - 1]}'
                '${d.gece ? ' (gecesi)' : ''}'),
            trailing: Text(() {
              final kalan = d.tarih.difference(bugun).inDays;
              return kalan == 0 ? 'Bugün' : '$kalan gün';
            }()),
          ),
      ]),
    );
  }
}
