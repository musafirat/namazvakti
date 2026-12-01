import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../services/bildirimler.dart';
import '../services/cihaz.dart';
import '../services/senkron.dart';
import '../services/store.dart';
import '../ui/parcalar.dart';
import '../ui/tema.dart';

/// Uygulamayla gelen sesler (android/app/src/main/res/raw).
const _raw = 'android.resource://com.musafirat.namaz_vakti/raw';
const dergahUri = '$_raw/dergah';
const dergahAd = 'Dergâh eşiği';
const sesGalerisi = [
  (dergahUri, dergahAd),
  ('$_raw/bip', 'Bip bip'),
  ('$_raw/dingdong', 'Ding dong'),
  ('$_raw/can', 'Çan'),
  ('$_raw/ucnota', 'Üç nota'),
];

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

  /// [v] vaktinin vakit ([onceden] false) ya da önceden uyarısı için ses seçtirir.
  Future<void> _sesSec(Vakit v, bool onceden) async {
    final secim = await showModalBottomSheet<(String?, String?)>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (!ios)
              for (final (uri, ad) in sesGalerisi)
                ListTile(
                  leading: const Icon(Icons.music_note_outlined),
                  title: Text(ad),
                  trailing: IconButton(
                    tooltip: 'Dinle',
                    icon: const Icon(Icons.play_arrow_rounded),
                    onPressed: () => Cihaz.sesCal(uri).catchError((_) {}),
                  ),
                  onTap: () => Navigator.pop(context, (uri, ad)),
                ),
            ListTile(
              leading: const Icon(Icons.alarm),
              title: Text(ios ? 'iPhone\'un bildirim sesi' : 'Telefonun alarm sesi'),
              onTap: () => Navigator.pop(context, (null, null)),
            ),
            ListTile(
              leading: const Icon(Icons.library_music_outlined),
              title: const Text('Telefondan ses dosyası seç'),
              onTap: () => Navigator.pop(context, ('sec', null)),
            ),
          ]),
        ),
      ),
    );
    Cihaz.sesDur().ignore();
    if (secim == null) return;
    var (uri, ad) = secim;
    if (uri == 'sec') {
      try {
        final ses = await Cihaz.sesSec();
        if (ses == null) return;
        (uri, ad) = ses;
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Ses dosyası açılamadı.')));
        }
        return;
      }
    }
    // Vakit sesi için eski genel ezan sesi ayarı da güncellenir; seçilmemiş vakitler onu kullanır.
    if (!onceden && uri == null) s.ezanSesiKaydet(null, null);
    await _kaydet(v, s.vakitAyarlari[v]!.sesli(onceden, uri, ad));
  }

  String _ozet(VakitAyari a) => [
        a.mod == UyariModu.kapali ? 'Vaktinde kapalı' : a.mod.kisaAd,
        a.oncedenDk == 0 || a.oncedenMod == UyariModu.kapali ? 'hatırlatma kapalı' : '${a.oncedenDk} dk önce hatırlat',
      ].join(' · ');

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
                      genelSes: s.ezanSesi,
                      genelSesAd: s.ezanSesiAd,
                      sesSec: (onceden) => _sesSec(v, onceden),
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
          const SizedBox(height: 6),
          Kutu(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: AnahtarSatiri(
              baslik: 'Cuma sureleri hatırlatması',
              alt: 'Perşembe akşamı Yâsîn ve Mülk, cuma sabahı Kehf',
              deger: s.cumaSureleri,
              degisti: (v) async {
                setState(() => s.cumaSureleri = v);
                await Senkron.planla(s);
              },
            ),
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
    required this.genelSes,
    required this.genelSesAd,
    required this.sesSec,
  });
  final String? genelSes, genelSesAd;
  final ValueChanged<bool> sesSec;
  final Vakit vakit;
  final VakitAyari ayar;
  final VoidCallback kapat;
  final ValueChanged<VakitAyari> degisti;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final altBaslik = TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: r.soluk);

    Widget sesSatiri(bool onceden) {
      final uri = onceden ? ayar.oncedenSes : (ayar.ses ?? genelSes);
      final ad = onceden ? ayar.oncedenSesAd : (ayar.ses == null ? genelSesAd : ayar.sesAd);
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(children: [
          Expanded(
            child: InkWell(
              onTap: () => sesSec(onceden),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Ses', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: r.yazi)),
                const SizedBox(height: 2),
                Text(ad ?? (ios ? 'iPhone\'un bildirim sesi' : 'Telefonun alarm sesi'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: r.soluk)),
              ]),
            ),
          ),
          TextButton(onPressed: () => sesSec(onceden), child: const Text('Değiştir')),
          IconButton.filledTonal(
            tooltip: 'Sesi dinle',
            style: IconButton.styleFrom(
                backgroundColor: r.acikYesil,
                foregroundColor: Theme.of(context).colorScheme.primary,
                fixedSize: const Size(44, 44)),
            onPressed: () async {
              try {
                await Cihaz.sesCal(uri);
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
      );
    }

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
        Text('Vaktinde', style: altBaslik),
        const SizedBox(height: 8),
        Segment<UyariModu>(
          secenekler: [for (final m in UyariModu.values) (m, m.kisaAd)],
          secili: ayar.mod,
          degisti: (m) => degisti(ayar.copyWith(mod: m)),
        ),
        if (ayar.mod == UyariModu.ezan) sesSatiri(false),
        const SizedBox(height: 14),
        Divider(color: r.segment, height: 1),
        const SizedBox(height: 14),
        Text('Vaktinden önce', style: altBaslik),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final dk in VakitAyari.oncedenSecenekleri)
            Secim(dk == 0 ? 'Kapalı' : '$dk dk',
                secili: ayar.oncedenDk == dk, onTap: () => degisti(ayar.copyWith(oncedenDk: dk))),
        ]),
        if (ayar.oncedenDk > 0) ...[
          const SizedBox(height: 10),
          Segment<UyariModu>(
            secenekler: const [
              (UyariModu.ezan, 'Seçili ses'),
              (UyariModu.uyari, 'Kısa uyarı'),
              (UyariModu.sessiz, 'Sessiz'),
            ],
            secili: ayar.oncedenMod == UyariModu.kapali ? UyariModu.uyari : ayar.oncedenMod,
            degisti: (m) => degisti(ayar.copyWith(oncedenMod: m)),
          ),
          if (ayar.oncedenMod == UyariModu.ezan) sesSatiri(true),
        ],
      ]),
    );
  }
}
