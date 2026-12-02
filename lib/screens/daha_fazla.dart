import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/hicri.dart';
import '../core/tarih.dart';
import '../services/store.dart';
import '../ui/parcalar.dart';
import '../ui/tema.dart';
import 'ayarlar_ekrani.dart';
import 'bildirim_ayarlari.dart';
import 'cami_haritasi.dart';
import 'dualar_ekrani.dart';
import 'esma_ekrani.dart';
import 'hakkinda.dart';
import 'hicri_takvim.dart';
import 'imsakiye.dart';
import 'seyahat_ekrani.dart';
import 'sozluk_ekrani.dart';
import 'sureler_ekrani.dart';
import 'zikirmatik.dart';

const hutbeAdresi = 'https://dinhizmetleri.diyanet.gov.tr/kategoriler/yayinlarimiz/hutbeler/t%C3%BCrk%C3%A7e';

class DahaFazla extends StatefulWidget {
  const DahaFazla({super.key, required this.store});
  final Store store;

  @override
  State<DahaFazla> createState() => _DahaFazlaState();
}

class _DahaFazlaState extends State<DahaFazla> {
  Store get store => widget.store;

  Future<void> _ac(Widget w) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    if (mounted) setState(() {});
  }

  Future<void> _dualar() async {
    final secim = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: const Text('Namaz sonrası tesbihat'), onTap: () => Navigator.pop(context, 0)),
          ListTile(title: const Text('Namaz duaları'), onTap: () => Navigator.pop(context, 1)),
        ]),
      ),
    );
    if (secim == 0) await _ac(const TesbihatEkrani());
    if (secim == 1) await _ac(const DualarEkrani());
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final h = HicriHesap.diyanetle(store.gunler);
    final now = DateTime.now();
    final bugunH = h.hicri(now);
    final yaklasan = yaklasanDiniGunler(h, now).firstOrNull;
    final ogeler = <(String, String, VoidCallback)>[
      ('İmsakiye', 'İ', () => _ac(Imsakiye(store: store))),
      ('Hicri takvim', 'H', () => _ac(HicriTakvim(store: store))),
      ('Dini günler', 'D', () => _ac(DiniGunlerEkrani(store: store))),
      ('Cuma hutbesi', 'C', () => launchUrl(Uri.parse(hutbeAdresi), mode: LaunchMode.externalApplication)),
      ('Esmaü’l-Hüsna', '99', () => _ac(const EsmaEkrani())),
      ('Sureler', 'K', () => _ac(const SurelerEkrani())),
      ('İslami sözlük', 'Sö', () => _ac(const SozlukEkrani())),
      ('Dualar ve tesbihat', 'T', _dualar),
      ('Yakın camiler', 'Y', () => _ac(const CamiHaritasi())),
      ('Zikirmatik', 'Z', () => _ac(const Zikirmatik())),
      ('Seyahat modu', 'S', () => _ac(SeyahatEkrani(store: store))),
      ('Bildirimler', 'B', () => _ac(BildirimAyarlari(store: store))),
      ('Ayarlar', 'A', () => _ac(AyarlarEkrani(store: store))),
    ];
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
          const SayfaBasligi('Daha fazla', geri: false),
          const SizedBox(height: 12),
          Material(
            color: r.krem,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _ac(DiniGunlerEkrani(store: store)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(color: r.kart, borderRadius: BorderRadius.circular(14)),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text('${bugunH.gun}',
                          style: TextStyle(fontSize: 18, height: 1, fontWeight: FontWeight.w800, color: r.kremBaslik)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(hicriAylar[bugunH.ay - 1],
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: r.kremBaslik)),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Yaklaşan dini gün',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: r.kremBaslik)),
                      const SizedBox(height: 2),
                      Text(
                        yaklasan == null
                            ? '-'
                            : '${yaklasan.ad} · ${() {
                                final k = yaklasan.tarih.difference(DateTime(now.year, now.month, now.day)).inDays;
                                return k == 0 ? 'bugün' : k == 1 ? 'yarın' : gunAy(yaklasan.tarih);
                              }()}',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: r.kremYazi),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: 104,
            children: [
              for (final (ad, isaret, f) in ogeler)
                Material(
                  color: r.kart,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: f,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: r.acikYesil, borderRadius: BorderRadius.circular(12)),
                          child: Text(isaret,
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Theme.of(context).colorScheme.primary)),
                        ),
                        const SizedBox(height: 10),
                        Text(ad,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: TextStyle(fontSize: 12, height: 1.25, fontWeight: FontWeight.w700, color: r.yazi)),
                      ]),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Center(
            child: TextButton(
              onPressed: () => _ac(const Hakkinda()),
              child: const Text('Hakkında'),
            ),
          ),
        ]),
      ),
    );
  }
}
