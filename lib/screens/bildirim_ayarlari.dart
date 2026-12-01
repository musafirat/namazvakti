import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../services/bildirimler.dart';
import '../services/cihaz.dart';
import '../services/senkron.dart';
import '../services/store.dart';
import '../ui/parcalar.dart';
import '../ui/tema.dart';

/// Uygulamayla gelen ses (res/raw/dergah.mp3).
const dergahUri = 'android.resource://com.musafirat.namaz_vakti/raw/dergah';
const dergahAd = 'Dergâh eşiği';

/// Vakit bildirimleri: her vakit için açılır kart.
class BildirimAyarlari extends StatefulWidget {
  const BildirimAyarlari({super.key, required this.store});
  final Store store;

  @override
  State<BildirimAyarlari> createState() => _BildirimAyarlariState();
}

class _BildirimAyarlariState extends State<BildirimAyarlari> {
  Store get s => widget.store;
  Vakit? _acik;
  bool? _izinTamam;

  @override
  void initState() {
    super.initState();
    _izinOku();
  }

  @override
  void dispose() {
    Cihaz.sesDur().ignore();
    super.dispose();
  }

  Future<void> _izinOku() async {
    final ok = await Bildirimler.bildirimIzniVar() && await Bildirimler.tamZamanliIzinVar();
    if (mounted) setState(() => _izinTamam = ok);
  }

  Future<void> _kaydet(Vakit v, VakitAyari a) async {
    setState(() => s.vakitAyarlari = {...s.vakitAyarlari, v: a});
    await Senkron.planla(s);
  }

  Future<void> _sesSec() async {
    final secim = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.library_music_outlined),
            title: const Text('Telefondan ses dosyası seç'),
            onTap: () => Navigator.pop(context, 'sec'),
          ),
          ListTile(
            leading: const Icon(Icons.music_note_outlined),
            title: const Text(dergahAd),
            subtitle: const Text('Uygulamayla gelen ses'),
            onTap: () => Navigator.pop(context, 'dergah'),
          ),
          ListTile(
            leading: const Icon(Icons.alarm),
            title: Text(ios ? 'iPhone\'un bildirim sesi' : 'Telefonun alarm sesi'),
            onTap: () => Navigator.pop(context, 'alarm'),
          ),
        ]),
      ),
    );
    if (secim == 'alarm') {
      s.ezanSesiKaydet(null, null);
    } else if (secim == 'dergah') {
      s.ezanSesiKaydet(dergahUri, dergahAd);
    } else if (secim == 'sec') {
      try {
        final ses = await Cihaz.sesSec();
        if (ses == null) return;
        s.ezanSesiKaydet(ses.$1, ses.$2);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Ses dosyası açılamadı.')));
        }
        return;
      }
    } else {
      return;
    }
    setState(() {});
    await Senkron.planla(s);
  }

  String _ozet(VakitAyari a) => a.mod == UyariModu.kapali
      ? 'Kapalı'
      : '${a.mod.kisaAd} · ${a.oncedenDk == 0 ? 'hatırlatma kapalı' : '${a.oncedenDk} dk önce hatırlat'}';

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final ayarlar = s.vakitAyarlari;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 24), children: [
          const SayfaBasligi('Vakit bildirimleri'),
          const SizedBox(height: 8),
          if (_izinTamam == false)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Kutu(
                renk: r.krem,
                child: Row(children: [
                  Expanded(
                    child: Text(
                        ios
                            ? 'Bildirim izni kapalı; uyarılar gelmeyebilir.'
                            : 'Bildirim ya da tam zamanlı alarm izni kapalı; uyarılar gelmeyebilir.',
                        style: TextStyle(fontSize: 14, color: r.kremYazi)),
                  ),
                  TextButton(
                    onPressed: () async {
                      await Bildirimler.izinIste();
                      await _izinOku();
                      await Senkron.planla(s);
                    },
                    child: const Text('İzin ver'),
                  ),
                ]),
              ),
            ),
          for (final v in Vakit.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _acik == v
                  ? _AcikKart(
                      vakit: v,
                      ayar: ayarlar[v]!,
                      kapat: () => setState(() => _acik = null),
                      degisti: (a) => _kaydet(v, a),
                      sesAd: s.ezanSesiAd,
                      sesUri: s.ezanSesi,
                      sesSec: _sesSec,
                    )
                  : Material(
                      color: r.kart,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => setState(() => _acik = v),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          child: Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(v.ad,
                                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: r.yazi)),
                                const SizedBox(height: 2),
                                Text(_ozet(ayarlar[v]!), style: TextStyle(fontSize: 13, color: r.soluk)),
                              ]),
                            ),
                            Icon(Icons.keyboard_arrow_down, color: r.soluk),
                          ]),
                        ),
                      ),
                    ),
            ),
          if (ios)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
              child: Text('iPhone\'da bildirim sesi en fazla 30 saniye çalar; seçilen ezanın başı kullanılır.',
                  style: TextStyle(fontSize: 12, color: r.soluk)),
            ),
          // iOS kilit ekranı sayacına ve telefonu sessize almaya izin vermiyor.
          if (!ios) ...[
          const SizedBox(height: 6),
          Kutu(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: [
              AnahtarSatiri(
                baslik: 'Ekran kapalıyken geri sayım',
                alt: 'Kilit ekranında ve üst çubukta sıradaki vakte kalan süre',
                deger: s.geriSayimBildirimi,
                degisti: (v) async {
                  setState(() => s.geriSayimBildirimi = v);
                  await Senkron.planla(s);
                },
              ),
              AnahtarSatiri(
                baslik: 'Vakitte otomatik sessiz',
                alt: 'Vakit girince telefon ${s.sessizSure} dk titreşimde kalır',
                deger: s.otomatikSessiz,
                degisti: (v) async {
                  setState(() => s.otomatikSessiz = v);
                  await Senkron.planla(s);
                },
              ),
              if (s.otomatikSessiz)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final dk in const [10, 15, 20, 30, 45])
                      Secim('$dk dk', secili: s.sessizSure == dk, onTap: () async {
                        setState(() => s.sessizSure = dk);
                        await Senkron.planla(s);
                      }),
                  ]),
                ),
            ]),
          ),
          ],
          if (s.kadin)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
              child: Text('${s.modAdi} açıkken namaz bildirimleri susar; Ramazan\'da imsak ve iftar çalar.',
                  style: TextStyle(fontSize: 12, color: r.soluk)),
            ),
        ]),
      ),
    );
  }
}

class _AcikKart extends StatelessWidget {
  const _AcikKart({
    required this.vakit,
    required this.ayar,
    required this.kapat,
    required this.degisti,
    required this.sesAd,
    required this.sesUri,
    required this.sesSec,
  });
  final String? sesAd, sesUri;
  final VoidCallback sesSec;
  final Vakit vakit;
  final VakitAyari ayar;
  final VoidCallback kapat;
  final ValueChanged<VakitAyari> degisti;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final altBaslik = TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: r.soluk);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: r.kart,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          onTap: kapat,
          child: Row(children: [
            Expanded(
              child: Text(vakit.ad, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: r.yazi)),
            ),
            Icon(Icons.keyboard_arrow_up, color: r.soluk),
          ]),
        ),
        const SizedBox(height: 16),
        Text('Vakit girince', style: altBaslik),
        const SizedBox(height: 8),
        Segment<UyariModu>(
          secenekler: [for (final m in UyariModu.values) (m, m.kisaAd)],
          secili: ayar.mod,
          degisti: (m) => degisti(ayar.copyWith(mod: m)),
        ),
        if (ayar.mod != UyariModu.kapali) ...[
          const SizedBox(height: 16),
          Text('Önceden hatırlat', style: altBaslik),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final dk in VakitAyari.oncedenSecenekleri)
              Secim(dk == 0 ? 'Kapalı' : '$dk dk',
                  secili: ayar.oncedenDk == dk, onTap: () => degisti(ayar.copyWith(oncedenDk: dk))),
          ]),
        ],
        if (ayar.mod == UyariModu.ezan) ...[
          const SizedBox(height: 14),
          Divider(color: r.segment, height: 1),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: InkWell(
                onTap: sesSec,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Ezan sesi', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: r.yazi)),
                  const SizedBox(height: 2),
                  Text(sesAd ?? 'Telefonun alarm sesi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: r.soluk)),
                ]),
              ),
            ),
            TextButton(onPressed: sesSec, child: const Text('Değiştir')),
            IconButton.filledTonal(
              tooltip: 'Ezan sesini dinle',
              style: IconButton.styleFrom(
                  backgroundColor: r.acikYesil,
                  foregroundColor: Theme.of(context).colorScheme.primary,
                  fixedSize: const Size(44, 44)),
              onPressed: () async {
                try {
                  await Cihaz.sesCal(sesUri);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(const SnackBar(content: Text('Ses çalınamadı. Başka bir ses seçmeyi deneyin.')));
                  }
                }
              },
              icon: const Icon(Icons.play_arrow_rounded),
            ),
          ]),
        ],
      ]),
    );
  }
}
