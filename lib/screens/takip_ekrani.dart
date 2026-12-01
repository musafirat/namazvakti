import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../core/takip.dart';
import '../services/store.dart';
import 'ozel_gun_ekrani.dart' show tarih;

const _gunAdlari = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

/// Namaz kaydı, kaza ve oruç takibi.
class TakipEkrani extends StatelessWidget {
  const TakipEkrani({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Takip'),
          bottom: const TabBar(tabs: [Tab(text: 'Namaz'), Tab(text: 'Kaza'), Tab(text: 'Oruç')]),
        ),
        body: TabBarView(children: [
          _NamazSekmesi(store: store),
          _KazaSekmesi(store: store),
          _OrucSekmesi(store: store),
        ]),
      ),
    );
  }
}

class _NamazSekmesi extends StatefulWidget {
  const _NamazSekmesi({required this.store});
  final Store store;

  @override
  State<_NamazSekmesi> createState() => _NamazSekmesiState();
}

class _NamazSekmesiState extends State<_NamazSekmesi> {
  Store get s => widget.store;
  DateTime _gun = gunBasi(DateTime.now());

  void _isaretle(Vakit v, bool kilindi) {
    final kayit = s.namazKaydi;
    final liste = [...?kayit[gunAnahtari(_gun)]]..remove(v.name);
    if (kilindi) liste.add(v.name);
    kayit[gunAnahtari(_gun)] = liste;
    setState(() => s.namazKaydi = kayit);
  }

  /// İşaretlenmemiş namazları kaza sayacına ekler; aynı gün iki kez eklenmez.
  void _kazayaEkle(List<Vakit> eksik) {
    final kayit = s.namazKaydi;
    final kaza = s.kaza;
    final liste = [...?kayit[gunAnahtari(_gun)]];
    for (final v in eksik) {
      kaza[v.name] = (kaza[v.name] ?? 0) + 1;
      liste.add('k:${v.name}');
    }
    kayit[gunAnahtari(_gun)] = liste;
    setState(() {
      s.kaza = kaza;
      s.namazKaydi = kayit;
    });
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final bugun = gunBasi(now);
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final kayit = s.namazKaydi;
    final gunKaydi = kayit[gunAnahtari(_gun)] ?? const [];
    final ozel = s.kadin && ozelGunde(s.ozelGunler, _gun, now);
    final ozet = haftalikOzet(kayit: kayit, ozelGunler: s.kadin ? s.ozelGunler : const [], now: now);
    final eksik = [
      for (final v in farzlar)
        if (!gunKaydi.contains(v.name) && !gunKaydi.contains('k:${v.name}')) v,
    ];

    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => setState(() => _gun = DateTime(_gun.year, _gun.month, _gun.day - 1)),
        ),
        Expanded(
          child: Text(_gun == bugun ? 'Bugün' : tarih(_gun),
              textAlign: TextAlign.center, style: t.titleMedium),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: _gun == bugun
              ? null
              : () => setState(() => _gun = DateTime(_gun.year, _gun.month, _gun.day + 1)),
        ),
      ]),
      if (ozel)
        const Card(
          child: ListTile(
            leading: Icon(Icons.favorite),
            title: Text('Özel gün'),
            subtitle: Text('Bu gün namaz takibine dahil edilmez.'),
          ),
        )
      else
        Card(
          child: Column(children: [
            for (final v in farzlar)
              CheckboxListTile(
                title: Text(namazAdi(v)),
                subtitle: gunKaydi.contains('k:${v.name}') ? const Text('Kazaya eklendi') : null,
                value: gunKaydi.contains(v.name),
                onChanged: gunKaydi.contains('k:${v.name}')
                    ? null
                    : (k) => _isaretle(v, k ?? false),
              ),
          ]),
        ),
      if (!ozel && _gun.isBefore(bugun) && eksik.isNotEmpty)
        OutlinedButton(
          onPressed: () => _kazayaEkle(eksik),
          child: Text('Kılınmayan ${eksik.length} namazı kazaya ekle'),
        ),
      const SizedBox(height: 24),
      Text('Son 7 gün', style: t.titleMedium),
      const SizedBox(height: 12),
      SizedBox(
        height: 140,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final g in ozet)
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text(g.ozelGun ? '-' : '${g.kilinan}', style: t.labelMedium),
                const SizedBox(height: 4),
                Container(
                  height: g.ozelGun ? 4 : 4 + 80 * g.kilinan / farzlar.length,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: g.ozelGun ? cs.tertiary : cs.primary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 4),
                Text(_gunAdlari[g.gun.weekday - 1], style: t.labelSmall),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 8),
      Text(
        () {
          final sayilan = ozet.where((g) => !g.ozelGun).toList();
          final toplam = sayilan.fold(0, (a, g) => a + g.kilinan);
          return 'Bu hafta ${sayilan.length * farzlar.length} namazdan $toplam tanesi kılındı.';
        }(),
        textAlign: TextAlign.center,
      ),
    ]);
  }
}

class _KazaSekmesi extends StatefulWidget {
  const _KazaSekmesi({required this.store});
  final Store store;

  @override
  State<_KazaSekmesi> createState() => _KazaSekmesiState();
}

class _KazaSekmesiState extends State<_KazaSekmesi> {
  Store get s => widget.store;

  void _degistir(String tur, int fark) {
    final k = s.kaza;
    k[tur] = ((k[tur] ?? 0) + fark).clamp(0, 999999);
    setState(() => s.kaza = k);
  }

  Future<void> _sayiGir(String tur) async {
    final c = TextEditingController(text: '${s.kaza[tur] ?? 0}');
    final sonuc = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${kazaAdi(tur)} kazası'),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Borç sayısı'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () => Navigator.pop(context, int.tryParse(c.text)),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    if (sonuc == null) return;
    _degistir(tur, sonuc - (s.kaza[tur] ?? 0));
  }

  @override
  Widget build(BuildContext context) {
    final kaza = s.kaza;
    final toplam = kaza.values.fold(0, (a, b) => a + b);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Toplam kaza borcu: $toplam',
          textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 4),
      const Text('Kıldıkça eksiye basın. Sayıya dokunarak toplu girebilirsiniz.',
          textAlign: TextAlign.center),
      const SizedBox(height: 12),
      Card(
        child: Column(children: [
          for (final tur in kazaTurleri)
            ListTile(
              title: Text(kazaAdi(tur)),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  tooltip: 'Kıldım',
                  onPressed: (kaza[tur] ?? 0) > 0 ? () => _degistir(tur, -1) : null,
                ),
                InkWell(
                  onTap: () => _sayiGir(tur),
                  child: SizedBox(
                    width: 56,
                    child: Text('${kaza[tur] ?? 0}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  tooltip: 'Ekle',
                  onPressed: () => _degistir(tur, 1),
                ),
              ]),
            ),
        ]),
      ),
    ]);
  }
}

class _OrucSekmesi extends StatefulWidget {
  const _OrucSekmesi({required this.store});
  final Store store;

  @override
  State<_OrucSekmesi> createState() => _OrucSekmesiState();
}

class _OrucSekmesiState extends State<_OrucSekmesi> {
  Store get s => widget.store;

  /// Tutamadım işaretlenen gün kaza orucuna eklenir, geri alınırsa düşülür.
  void _isaretle(DateTime gun, bool tuttu) {
    final m = s.ramazanOrucu;
    final anahtar = gunAnahtari(gun);
    final onceki = m[anahtar];
    if (onceki == tuttu) return;
    if (tuttu == false) s.kazaOruc = s.kazaOruc + 1;
    if (onceki == false) s.kazaOruc = s.kazaOruc - 1;
    m[anahtar] = tuttu;
    setState(() => s.ramazanOrucu = m);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final t = Theme.of(context).textTheme;
    final ramazan = s.gunler.where((d) => d.isRamazan && !d.date.isAfter(now)).toList();
    final kayit = s.ramazanOrucu;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Card(
        child: ListTile(
          title: const Text('Kaza orucu borcu'),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
              icon: const Icon(Icons.remove_circle_outline),
              tooltip: 'Tuttum',
              onPressed: s.kazaOruc > 0 ? () => setState(() => s.kazaOruc = s.kazaOruc - 1) : null,
            ),
            Text('${s.kazaOruc}', style: t.titleLarge),
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => setState(() => s.kazaOruc = s.kazaOruc + 1),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 16),
      Text('Ramazan', style: t.titleMedium),
      const SizedBox(height: 8),
      if (ramazan.isEmpty)
        const Text('Ramazan günleri, Ramazan ayı geldiğinde burada listelenir.')
      else
        for (final d in ramazan.reversed)
          ListTile(
            title: Text('${tarih(d.date)} · ${d.hijri}'),
            subtitle: s.kadin && ozelGunde(s.ozelGunler, d.date, now)
                ? const Text('Özel gün: kazası tutulur')
                : null,
            trailing: SegmentedButton<bool>(
              emptySelectionAllowed: true,
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: true, label: Text('Tuttum')),
                ButtonSegment(value: false, label: Text('Tutamadım')),
              ],
              selected: {if (kayit[gunAnahtari(d.date)] != null) kayit[gunAnahtari(d.date)]!},
              onSelectionChanged: (sec) {
                if (sec.isNotEmpty) _isaretle(d.date, sec.first);
              },
            ),
          ),
    ]);
  }
}
