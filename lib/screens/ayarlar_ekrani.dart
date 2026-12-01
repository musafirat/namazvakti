import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../services/bildirimler.dart';
import '../services/diyanet_api.dart';
import '../services/senkron.dart';
import '../services/store.dart';
import 'konum_secici.dart';

class AyarlarEkrani extends StatefulWidget {
  const AyarlarEkrani({super.key, required this.store});
  final Store store;

  @override
  State<AyarlarEkrani> createState() => _AyarlarEkraniState();
}

class _AyarlarEkraniState extends State<AyarlarEkrani> {
  Store get s => widget.store;
  bool? _bildirimIzni, _tamZamanliIzin;

  @override
  void initState() {
    super.initState();
    _izinleriOku();
  }

  Future<void> _izinleriOku() async {
    final b = await Bildirimler.bildirimIzniVar();
    final t = await Bildirimler.tamZamanliIzinVar();
    if (mounted) {
      setState(() {
        _bildirimIzni = b;
        _tamZamanliIzin = t;
      });
    }
  }

  Future<void> _kaydet(void Function() degisiklik) async {
    setState(degisiklik);
    await Senkron.planla(s);
  }

  Future<void> _vakitAyari(Vakit v) async {
    final ayarlar = s.vakitAyarlari;
    var ayar = ayarlar[v]!;
    final sonuc = await showModalBottomSheet<VakitAyari>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => SafeArea(
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(16), children: [
            Text(v.ad, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text('Vakit girince'),
            Wrap(spacing: 8, children: [
              for (final m in UyariModu.values)
                ChoiceChip(
                  label: Text(m.ad),
                  selected: ayar.mod == m,
                  onSelected: (_) => setSheet(() => ayar = ayar.copyWith(mod: m)),
                ),
            ]),
            const SizedBox(height: 16),
            const Text('Önceden uyarı'),
            Wrap(spacing: 8, children: [
              for (final dk in VakitAyari.oncedenSecenekleri)
                ChoiceChip(
                  label: Text(dk == 0 ? 'Yok' : '$dk dk'),
                  selected: ayar.oncedenDk == dk,
                  onSelected: (_) => setSheet(() => ayar = ayar.copyWith(oncedenDk: dk)),
                ),
            ]),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(context, ayar),
              child: const Text('Kaydet'),
            ),
          ]),
        ),
      ),
    );
    if (sonuc == null) return;
    await _kaydet(() => s.vakitAyarlari = {...ayarlar, v: sonuc});
  }

  Future<void> _konumDegistir() async {
    final k = await KonumSecici.ac(context);
    if (k == null) return;
    final eski = s.konum;
    s.konum = k;
    try {
      await Senkron.vakitleriIndir(s, DiyanetApi());
    } catch (e) {
      s.konum = eski;
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Vakitler indirilemedi: $e')));
      }
      return;
    }
    await _kaydet(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ayarlar = s.vakitAyarlari;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(children: [
        if (_bildirimIzni == false || _tamZamanliIzin == false)
          Card(
            margin: const EdgeInsets.all(12),
            child: ListTile(
              leading: const Icon(Icons.warning_amber),
              title: const Text('Bazı izinler eksik'),
              subtitle: Text(_bildirimIzni == false
                  ? 'Bildirim izni kapalı, uyarılar gelmez.'
                  : 'Tam zamanlı alarm izni kapalı, uyarılar gecikebilir.'),
              trailing: TextButton(
                onPressed: () async {
                  await Bildirimler.izinIste();
                  await _izinleriOku();
                  await Senkron.planla(s);
                },
                child: const Text('İzin ver'),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text('Vakit bildirimleri', style: t.titleSmall),
        ),
        for (final v in Vakit.values)
          ListTile(
            title: Text(v.ad),
            subtitle: Text(ayarlar[v]!.mod.ad +
                (ayarlar[v]!.oncedenDk > 0 ? ' · ${ayarlar[v]!.oncedenDk} dk önce uyar' : '')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _vakitAyari(v),
          ),
        const Divider(),
        SwitchListTile(
          title: const Text('Ekran kapalıyken geri sayım'),
          subtitle: const Text('Kilit ekranında ve bildirim panelinde sıradaki vakte kalan süre'),
          value: s.geriSayimBildirimi,
          onChanged: (v) => _kaydet(() => s.geriSayimBildirimi = v),
        ),
        SwitchListTile(
          title: const Text('Seyahat modu'),
          subtitle: const Text('Başka bir ilçeye geçince vakitler kendiliğinden güncellenir'),
          value: s.seyahatModu,
          onChanged: (v) => _kaydet(() => s.seyahatModu = v),
        ),
        SwitchListTile(
          title: const Text('Vakitte otomatik sessiz'),
          subtitle: Text('Vakit girince telefon ${s.sessizSure} dakika titreşimde kalır, '
              'sonra eski haline döner'),
          value: s.otomatikSessiz,
          onChanged: (v) => _kaydet(() => s.otomatikSessiz = v),
        ),
        if (s.otomatikSessiz)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(spacing: 8, children: [
              for (final dk in const [10, 15, 20, 30, 45])
                ChoiceChip(
                  label: Text('$dk dk'),
                  selected: s.sessizSure == dk,
                  onSelected: (_) => _kaydet(() => s.sessizSure = dk),
                ),
            ]),
          ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.place),
          title: const Text('Konum'),
          subtitle: Text(s.konum?.label ?? '-'),
          onTap: _konumDegistir,
        ),
        ListTile(
          leading: const Icon(Icons.person),
          title: const Text('Kullanıcı'),
          subtitle: Text(s.kadin ? 'Kadın (özel gün modu açık)' : 'Erkek'),
          onTap: () => _kaydet(() => s.cinsiyet = s.kadin ? 'erkek' : 'kadin'),
        ),
      ]),
    );
  }
}
