import 'package:material_ui/material_ui.dart';

import '../core/hicri.dart';
import '../core/models.dart';
import '../core/schedule.dart';
import '../core/takip.dart';
import '../core/tarih.dart';
import '../services/cihaz.dart';
import '../services/senkron.dart';
import '../services/store.dart';
import '../ui/parcalar.dart';
import '../ui/tema.dart';

String tarih(DateTime d) => '${iki(d.day)}.${iki(d.month)}.${d.year}';

/// Özel gün modu ve takibi. Veriler sadece telefonda tutulur.
class OzelGunEkrani extends StatefulWidget {
  const OzelGunEkrani({super.key, required this.store});
  final Store store;

  @override
  State<OzelGunEkrani> createState() => _OzelGunEkraniState();
}

class _OzelGunEkraniState extends State<OzelGunEkrani> {
  Store get s => widget.store;

  Future<DateTime?> _gunSec(DateTime ilk) => showDatePicker(
        context: context,
        initialDate: ilk,
        firstDate: DateTime.now().subtract(const Duration(days: 20)),
        lastDate: DateTime.now(),
        helpText: 'Başlangıç günü',
      );

  Future<void> _basla() async {
    final secilen = await _gunSec(DateTime.now());
    if (secilen == null) return;
    s.ozelGunler = [...s.ozelGunler, OzelGunDonemi(secilen, null)];
    setState(() {});
    await Senkron.planla(s);
  }

  Future<void> _bitir() async {
    final now = DateTime.now();
    final list = s.ozelGunler;
    final d = OzelGunDonemi(list.last.start, now);
    list[list.length - 1] = d;
    s.ozelGunler = list;
    // Ramazan'a denk gelen günler kaza orucuna eklenir.
    final ramazan = ramazanGunleri(d.start, now, HicriHesap.diyanetle(s.gunler));
    if (ramazan.isNotEmpty) {
      final m = s.ramazanOrucu;
      final eklenen = ozelGunOruclari(m, ramazan);
      s.ramazanOrucu = m;
      s.kazaOruc = s.kazaOruc + eklenen;
      if (eklenen > 0 && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$eklenen gün kaza orucuna eklendi.')));
      }
    }
    setState(() {});
    await Senkron.planla(s);
  }

  Future<void> _baslangiciDegistir() async {
    final list = s.ozelGunler;
    final secilen = await _gunSec(list.last.start);
    if (secilen == null) return;
    list[list.length - 1] = OzelGunDonemi(secilen, null);
    setState(() => s.ozelGunler = list);
  }

  Future<void> _sil(int i) async {
    final evet = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bu kayıt silinsin mi?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Vazgeç')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sil')),
        ],
      ),
    );
    if (evet != true) return;
    final list = s.ozelGunler..removeAt(i);
    setState(() => s.ozelGunler = list);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final now = DateTime.now();
    final aktif = s.ozelGunAktif;
    final tum = s.ozelGunler;
    final bitmis = tum.where((d) => d.end != null).toList();
    final ortalama = bitmis.isEmpty
        ? null
        : (bitmis.map((d) => d.gunSayisi(now)).reduce((a, b) => a + b) / bitmis.length).round();
    final gun = aktif ? tum.last.gunSayisi(now) : 0;
    const acikGul = Color(0xFFF3D6E0);
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final dugmeRenk = koyu ? r.gul : const Color(0xFF2B1C22);

    Widget durum(IconData ikon, String ad, String deger, Color renk) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            Icon(ikon, size: 20, color: r.soluk),
            const SizedBox(width: 12),
            Expanded(child: Text(ad, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: r.yazi))),
            Text(deger, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: renk)),
          ]),
        );

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), children: [
              const SayfaBasligi('Özel gün modu'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: const Color(0xFF8E3452), borderRadius: BorderRadius.circular(24)),
                child: aktif
                    ? Column(children: [
                        InkWell(
                          onTap: _baslangiciDegistir,
                          child: Text('${gunAy(tum.last.start)}\'dan beri',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: acikGul)),
                        ),
                        const SizedBox(height: 14),
                        Text('$gun. gün',
                            style: const TextStyle(
                                fontSize: 64, height: 1, fontWeight: FontWeight.w800, color: Colors.white)),
                        const SizedBox(height: 14),
                        Row(children: [
                          for (var i = 0; i < 10; i++) ...[
                            if (i > 0) const SizedBox(width: 5),
                            Expanded(
                              child: Container(
                                height: 8,
                                decoration: BoxDecoration(
                                  color: i < gun ? Colors.white : const Color(0xFFB5607C),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ],
                        ]),
                        if (ortalama != null) ...[
                          const SizedBox(height: 14),
                          Text('Ortalama süreniz $ortalama gün',
                              style: const TextStyle(fontSize: 13, color: acikGul)),
                        ],
                      ])
                    : Column(children: [
                        const Text('Mod kapalı',
                            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white)),
                        const SizedBox(height: 10),
                        Text(
                          ortalama == null
                              ? 'Başladığında açın; namaz bildirimleri susar ve gün sayılır.'
                              : 'Ortalama süreniz $ortalama gün',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14, height: 1.5, color: acikGul),
                        ),
                      ]),
              ),
              const SizedBox(height: 16),
              Kutu(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(children: [
                  durum(Icons.notifications_off_outlined, 'Namaz bildirimleri', aktif ? 'Sessiz' : 'Açık',
                      aktif ? r.gul : Theme.of(context).colorScheme.primary),
                  durum(Icons.restaurant_outlined, 'İmsak ve iftar hatırlatması', 'Açık',
                      Theme.of(context).colorScheme.primary),
                  if (!ios) durum(Icons.lock_clock_outlined, 'Kilit ekranı sayacı', s.geriSayimBildirimi ? 'Açık' : 'Kapalı',
                      Theme.of(context).colorScheme.primary),
                ]),
              ),
              if (tum.any((d) => d.end != null)) ...[
                const SizedBox(height: 16),
                Kutu(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Etiket('Geçmiş', renk: koyu ? r.soluk : const Color(0xFF6B4553)),
                    const SizedBox(height: 4),
                    for (var i = tum.length - 1; i >= 0; i--)
                      if (tum[i].end != null)
                        InkWell(
                          onLongPress: () => _sil(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(children: [
                              Expanded(
                                child: Text(aralik(tum[i].start, tum[i].end!),
                                    style: TextStyle(fontSize: 14, color: r.yazi)),
                              ),
                              Text('${tum[i].gunSayisi(now)} gün',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: r.yazi)),
                            ]),
                          ),
                        ),
                  ]),
                ),
              ],
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Ramazan\'da bu günlerde tutulamayan oruçlar kaza listesine kendiliğinden eklenir.',
                  style: TextStyle(fontSize: 13, height: 1.5, color: koyu ? r.soluk : const Color(0xFF6B4553)),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: dugmeRenk, foregroundColor: Colors.white),
              onPressed: aktif ? _bitir : _basla,
              child: Text(aktif ? 'Modu bitir' : 'Modu başlat'),
            ),
          ),
        ]),
      ),
    );
  }
}
