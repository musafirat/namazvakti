import 'package:material_ui/material_ui.dart';

import '../core/hicri.dart';
import '../core/models.dart';
import '../core/takip.dart';
import '../core/tarih.dart';
import '../services/senkron.dart';
import '../services/store.dart';
import '../ui/parcalar.dart';
import '../ui/tema.dart';

const _gulAcik = Color(0xFFF0D3DD);
const _bos = Color(0xFFF0ECE4);
const _kenar = Color(0xFFC9C2B4);

/// Namaz kaydı, kaza ve oruç takibi.
class TakipEkrani extends StatefulWidget {
  const TakipEkrani({super.key, required this.store});
  final Store store;

  @override
  State<TakipEkrani> createState() => _TakipEkraniState();
}

class _TakipEkraniState extends State<TakipEkrani> {
  int _sekme = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
          const SayfaBasligi('Takip', geri: false),
          const SizedBox(height: 12),
          Segment<int>(
            secenekler: const [(0, 'Namaz'), (1, 'Kaza'), (2, 'Oruç')],
            secili: _sekme,
            dolu: false,
            degisti: (i) => setState(() => _sekme = i),
          ),
          const SizedBox(height: 16),
          switch (_sekme) {
            0 => _NamazSekmesi(store: s),
            1 => _KazaSekmesi(store: s),
            _ => _OrucSekmesi(store: s),
          },
        ]),
      ),
    );
  }
}

/// Küçük renk açıklaması.
class _Aciklama extends StatelessWidget {
  const _Aciklama(this.ogeler);
  final List<(String, Color?, Color?)> ogeler; // ad, dolgu, kenar

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Wrap(spacing: 16, runSpacing: 6, children: [
      for (final (ad, dolgu, kenar) in ogeler)
        Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: dolgu,
              borderRadius: BorderRadius.circular(3),
              border: kenar == null ? null : Border.all(color: kenar, width: 1.5),
            ),
          ),
          const SizedBox(width: 6),
          Text(ad, style: TextStyle(fontSize: 12, color: r.soluk)),
        ]),
    ]);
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
    final r = context.renk;
    final ana = Theme.of(context).colorScheme.primary;
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();
    final bugun = gunBasi(now);
    final kayit = s.namazKaydi;
    final gunKaydi = kayit[gunAnahtari(_gun)] ?? const [];
    final ozelGunler = s.kadin ? s.ozelGunler : const <OzelGunDonemi>[];
    final ozel = ozelGunde(ozelGunler, _gun, now);
    final gunVakit = s.gunler.where((d) => d.date == _gun).firstOrNull;
    final eksik = [
      for (final v in farzlar)
        if (!gunKaydi.contains(v.name) && !gunKaydi.contains('k:${v.name}')) v,
    ];
    final hafta = [for (var i = 6; i >= 0; i--) DateTime(bugun.year, bugun.month, bugun.day - i)];
    final bugunVakit = s.gunler.where((d) => d.date == bugun).firstOrNull;
    var vaktinde = 0, kazaSay = 0;
    for (final g in hafta) {
      final l = kayit[gunAnahtari(g)] ?? const [];
      vaktinde += farzlar.where((v) => l.contains(v.name)).length;
      kazaSay += farzlar.where((v) => l.contains('k:${v.name}')).length;
    }
    final baslikStil = TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: .8, color: r.soluk);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Kutu(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 4, 0),
            child: Row(children: [
              Expanded(
                child: Text(_gun == bugun ? 'BUGÜN' : gunAyHafta(_gun).toUpperCase(), style: baslikStil),
              ),
              IconButton(
                tooltip: 'Önceki gün',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => setState(() => _gun = DateTime(_gun.year, _gun.month, _gun.day - 1)),
              ),
              IconButton(
                tooltip: 'Sonraki gün',
                icon: const Icon(Icons.chevron_right),
                onPressed: _gun == bugun
                    ? null
                    : () => setState(() => _gun = DateTime(_gun.year, _gun.month, _gun.day + 1)),
              ),
            ]),
          ),
          if (ozel)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Text('Özel gün: bu gün namaz takibine dahil edilmez.',
                  style: TextStyle(fontSize: 14, color: r.gul)),
            )
          else
            for (final v in farzlar)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(children: [
                  Expanded(
                    child: Text(namazAdi(v),
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: r.yazi)),
                  ),
                  if (gunKaydi.contains('k:${v.name}'))
                    Text('Kazaya eklendi',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: r.kremBaslik))
                  else if (gunKaydi.contains(v.name))
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: const StadiumBorder(),
                          textStyle:
                              const TextStyle(fontFamily: 'Manrope', fontSize: 13, fontWeight: FontWeight.w700)),
                      onPressed: () => _isaretle(v, false),
                      icon: const Icon(Icons.check, size: 16),
                      label: const Text('Kıldım'),
                    )
                  else
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          foregroundColor: r.yazi,
                          backgroundColor: r.kart,
                          side: BorderSide(color: r.cizgi),
                          shape: const StadiumBorder(),
                          textStyle:
                              const TextStyle(fontFamily: 'Manrope', fontSize: 13, fontWeight: FontWeight.w700)),
                      // Vakti girmemiş namaz işaretlenmez.
                      onPressed: gunVakit != null && gunVakit.times[v]!.isAfter(now) ? null : () => _isaretle(v, true),
                      child: const Text('İşaretle'),
                    ),
                ]),
              ),
          if (!ozel && _gun.isBefore(bugun) && eksik.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: OutlinedButton(
                onPressed: () => _kazayaEkle(eksik),
                child: Text('Kılınmayan ${eksik.length} namazı kazaya ekle'),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 16),
      Kutu(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Expanded(child: Text('SON 7 GÜN', style: baslikStil)),
            Text('$vaktinde vaktinde · $kazaSay kaza',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ana)),
          ]),
          const SizedBox(height: 14),
          Table(
            columnWidths: const {0: FixedColumnWidth(52)},
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(children: [
                const SizedBox(),
                for (final g in hafta)
                  InkWell(
                    onTap: () => setState(() => _gun = g),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                        g == bugun ? 'Bugün' : kisaGunAdlari[g.weekday - 1],
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: g == bugun || g == _gun ? FontWeight.w800 : FontWeight.w400,
                          color: g == bugun ? ana : r.soluk,
                        ),
                      ),
                      ),
                    ),
                  ),
              ]),
              for (final v in farzlar)
                TableRow(children: [
                  Text(namazAdi(v), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: r.yazi)),
                  for (final g in hafta)
                    () {
                      final l = kayit[gunAnahtari(g)] ?? const [];
                      Color? dolgu;
                      Color? kenar;
                      if (ozelGunde(ozelGunler, g, now)) {
                        dolgu = koyu ? r.gulZemin : _gulAcik;
                      } else if (l.contains(v.name)) {
                        dolgu = r.ana;
                      } else if (l.contains('k:${v.name}')) {
                        dolgu = r.amber;
                      } else if (g == bugun && (bugunVakit == null || bugunVakit.times[v]!.isAfter(now))) {
                        dolgu = koyu ? r.segment : _bos;
                      } else {
                        kenar = koyu ? r.cizgi : _kenar;
                      }
                      return Padding(
                        padding: const EdgeInsets.all(3),
                        child: AspectRatio(
                          aspectRatio: 1.25,
                          child: Container(
                            decoration: BoxDecoration(
                              color: dolgu,
                              borderRadius: BorderRadius.circular(6),
                              border: kenar == null ? null : Border.all(color: kenar, width: 1.5),
                            ),
                          ),
                        ),
                      );
                    }(),
                ]),
            ],
          ),
          const SizedBox(height: 14),
          _Aciklama([
            ('Vaktinde', r.ana, null),
            ('Kaza', r.amber, null),
            ('Kılınmadı', null, koyu ? r.cizgi : _kenar),
            if (s.kadin) ('Özel gün', koyu ? r.gulZemin : _gulAcik, null),
          ]),
        ]),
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

  String get _ay {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}';
  }

  void _degistir(String tur, int fark) {
    final k = s.kaza;
    final once = k[tur] ?? 0;
    k[tur] = (once + fark).clamp(0, 999999);
    // Bir azaltmak bir kaza kılındı demek.
    if (fark == -1 && once > 0) {
      final m = s.kazaKilinan;
      m[_ay] = (m[_ay] ?? 0) + 1;
      s.kazaKilinan = m;
    }
    setState(() => s.kaza = k);
  }

  Future<int?> _sayiSor(String baslik, String etiket, {int? deger}) {
    final c = TextEditingController(text: deger?.toString());
    return showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(baslik),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(labelText: etiket),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
          TextButton(onPressed: () => Navigator.pop(context, int.tryParse(c.text)), child: const Text('Kaydet')),
        ],
      ),
    );
  }

  Future<void> _sayiGir(String tur) async {
    final sonuc = await _sayiSor('${kazaAdi(tur)} kazası', 'Borç sayısı', deger: s.kaza[tur] ?? 0);
    if (sonuc == null) return;
    final k = s.kaza;
    k[tur] = sonuc.clamp(0, 999999);
    setState(() => s.kaza = k);
  }

  Future<void> _yilHesapla() async {
    final yil = await _sayiSor('Geçmiş borcu hesapla', 'Kaç yıllık namaz kılınmadı?');
    if (yil == null || yil <= 0 || !mounted) return;
    final gun = yil * 365;
    final evet = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$yil yıl = $gun gün'),
        content: Text('Beş vakit ve vitir için her birine $gun eklenecek.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Vazgeç')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ekle')),
        ],
      ),
    );
    if (evet != true) return;
    final k = s.kaza;
    for (final t in kazaTurleri) {
      k[t] = (k[t] ?? 0) + gun;
    }
    setState(() => s.kaza = k);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final kaza = s.kaza;
    final toplam = kaza.values.fold(0, (a, b) => a + b);
    final buAy = s.kazaKilinan[_ay] ?? 0;
    final ay = (toplam / 3 / 30).ceil();
    final tahmin = toplam == 0
        ? 'Kaza borcunuz yok'
        : 'günde 3 ile yaklaşık ${ay >= 24 ? '${(ay / 12).round()} yıl' : '$ay ay'}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: r.ana, borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Kalan kaza namazı', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: r.anaSoluk)),
          const SizedBox(height: 6),
          Text(_binlik(toplam),
              style: TextStyle(fontSize: 48, height: 1, fontWeight: FontWeight.w800, color: r.anaUstu)),
          const SizedBox(height: 6),
          Text(buAy > 0 ? 'Bu ay $buAy kaza kıldınız · $tahmin' : tahmin,
              style: TextStyle(fontSize: 13, color: r.anaSoluk)),
        ]),
      ),
      const SizedBox(height: 16),
      Kutu(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: [
          for (final tur in kazaTurleri)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
              child: Row(children: [
                Expanded(
                  child: Text(kazaAdi(tur),
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: r.yazi)),
                ),
                _KareDugme(
                  etiket: 'Bir azalt',
                  yazi: '−',
                  zemin: r.kart,
                  renk: r.yazi,
                  kenar: r.cizgi,
                  onTap: (kaza[tur] ?? 0) > 0 ? () => _degistir(tur, -1) : null,
                ),
                InkWell(
                  onTap: () => _sayiGir(tur),
                  child: SizedBox(
                    width: 60,
                    child: Text(_binlik(kaza[tur] ?? 0),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: r.yazi,
                            fontFeatures: const [FontFeature.tabularFigures()])),
                  ),
                ),
                _KareDugme(
                  etiket: 'Bir ekle',
                  yazi: '+',
                  zemin: r.acikYesil,
                  renk: Theme.of(context).colorScheme.primary,
                  onTap: () => _degistir(tur, 1),
                ),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      Text(
        '“−” bir kaza kıldığınızda, “+” kaçırdığınız bir namaz için. Sayıya dokunarak toplu girebilirsiniz.',
        style: TextStyle(fontSize: 13, height: 1.5, color: r.soluk),
      ),
      const SizedBox(height: 12),
      Kutu(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: AnahtarSatiri(
          baslik: 'Kılınmayanları kazaya ekle',
          alt: 'Namaz kaydında işaretlenmeyen vakitler ertesi gün kendiliğinden eklenir',
          deger: s.kazaOtomatik,
          degisti: (v) => setState(() => s.kazaOtomatik = v),
        ),
      ),
      const SizedBox(height: 16),
      OutlinedButton(onPressed: _yilHesapla, child: const Text('Geçmiş borcu yıl olarak hesapla')),
    ]);
  }
}

String _binlik(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

class _KareDugme extends StatelessWidget {
  const _KareDugme(
      {required this.etiket, required this.yazi, required this.zemin, required this.renk, this.kenar, this.onTap});
  final String etiket, yazi;
  final Color zemin, renk;
  final Color? kenar;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        label: etiket,
        button: true,
        child: Material(
          color: zemin,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: kenar == null ? BorderSide.none : BorderSide(color: kenar!),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: Text(yazi,
                    style: TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w700, color: onTap == null ? renk.withValues(alpha: .3) : renk)),
              ),
            ),
          ),
        ),
      );
}

class _OrucSekmesi extends StatefulWidget {
  const _OrucSekmesi({required this.store});
  final Store store;

  @override
  State<_OrucSekmesi> createState() => _OrucSekmesiState();
}

class _OrucSekmesiState extends State<_OrucSekmesi> {
  Store get s => widget.store;

  /// Boş → tuttum → tutamadım → boş. Tutamadım kaza orucuna eklenir, geri alınınca düşülür.
  void _dokun(DateTime gun) {
    final m = s.ramazanOrucu;
    final k = gunAnahtari(gun);
    final onceki = m[k];
    final yeni = switch (onceki) { null => true, true => false, false => null };
    if (yeni == false) s.kazaOruc = s.kazaOruc + 1;
    if (onceki == false) s.kazaOruc = s.kazaOruc - 1;
    if (yeni == null) {
      m.remove(k);
    } else {
      m[k] = yeni;
    }
    setState(() => s.ramazanOrucu = m);
  }

  Future<void> _kazaOrucu() async {
    final secim = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: const Text('Bir kaza orucu tuttum'), onTap: () => Navigator.pop(context, 'tut')),
          ListTile(title: const Text('Borca bir gün ekle'), onTap: () => Navigator.pop(context, 'ekle')),
          ListTile(title: const Text('Sayıları sıfırla'), onTap: () => Navigator.pop(context, 'sifir')),
        ]),
      ),
    );
    setState(() {
      switch (secim) {
        case 'tut' when s.kazaOruc > 0:
          s.kazaOruc = s.kazaOruc - 1;
          s.kazaOrucTutulan = s.kazaOrucTutulan + 1;
        case 'ekle':
          s.kazaOruc = s.kazaOruc + 1;
        case 'sifir':
          s.kazaOruc = 0;
          s.kazaOrucTutulan = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final now = DateTime.now();
    final bugun = gunBasi(now);
    final h = HicriHesap.diyanetle(s.gunler);
    final hb = h.hicri(bugun);
    final yil = hb.ay >= 9 ? hb.yil : hb.yil - 1;
    final bas = h.miladi(yil, 9, 1);
    final gunler = [
      for (var i = 0; i < 30; i++)
        if (h.hicri(bas.add(Duration(days: i))).ay == 9) DateTime(bas.year, bas.month, bas.day + i),
    ];
    final kayit = s.ramazanOrucu;
    final tutulan = gunler.where((g) => kayit[gunAnahtari(g)] == true).length;
    final ozelGunler = s.kadin ? s.ozelGunler : const <OzelGunDonemi>[];

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Kutu(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Expanded(
              child: Text('Ramazan $yil', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: r.yazi)),
            ),
            Text('$tutulan tutuldu',
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary)),
          ]),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 6,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 1.25,
            children: [
              for (var i = 0; i < gunler.length; i++)
                () {
                  final g = gunler[i];
                  final d = kayit[gunAnahtari(g)];
                  final gelecek = g.isAfter(bugun);
                  final ozel = ozelGunde(ozelGunler, g, now);
                  Color? zemin;
                  Color yazi = r.yazi;
                  Border? kenar;
                  if (d == true) {
                    zemin = r.ana;
                    yazi = r.anaUstu;
                  } else if (ozel) {
                    zemin = koyu ? r.gulZemin : _gulAcik;
                    yazi = r.gul;
                  } else if (d == false) {
                    zemin = r.amber;
                    yazi = const Color(0xFF2A2620);
                  } else if (gelecek) {
                    zemin = koyu ? r.segment : _bos;
                    yazi = r.soluk;
                  } else {
                    kenar = Border.all(color: koyu ? r.cizgi : _kenar, width: 1.5);
                  }
                  return Material(
                    color: zemin ?? Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: gelecek ? null : () => _dokun(g),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: kenar),
                        child: Text('${i + 1}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: yazi)),
                      ),
                    ),
                  );
                }(),
            ],
          ),
          const SizedBox(height: 14),
          _Aciklama([
            ('Tutuldu', r.ana, null),
            if (s.kadin) ('Özel gün', koyu ? r.gulZemin : _gulAcik, null),
            ('Tutulamadı', r.amber, null),
          ]),
          const SizedBox(height: 8),
          Text('Güne dokunun: bir kez tuttum, iki kez tutamadım.', style: TextStyle(fontSize: 12, color: r.soluk)),
        ]),
      ),
      const SizedBox(height: 16),
      Material(
        color: r.krem,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: _kazaOrucu,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Kaza orucu', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: r.kremYazi)),
                  const SizedBox(height: 2),
                  Text(s.kazaOruc > 0 ? 'Sonraki Ramazan\'a kadar' : 'Borç yok',
                      style: TextStyle(fontSize: 13, color: r.kremBaslik)),
                ]),
              ),
              Text('${s.kazaOrucTutulan} / ${s.kazaOrucTutulan + s.kazaOruc}',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: r.kremBaslik)),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 16),
      Kutu(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: [
          AnahtarSatiri(
            baslik: 'Pazartesi ve perşembe',
            alt: 'Nafile oruç hatırlatması',
            deger: s.nafilePztPer,
            degisti: (v) async {
              setState(() => s.nafilePztPer = v);
              await Senkron.planla(s);
            },
          ),
          AnahtarSatiri(
            baslik: 'Eyyâm-ı bîz',
            alt: 'Hicri ayın 13, 14, 15. günleri',
            deger: s.eyyamBiz,
            degisti: (v) async {
              setState(() => s.eyyamBiz = v);
              await Senkron.planla(s);
            },
          ),
        ]),
      ),
    ]);
  }
}
