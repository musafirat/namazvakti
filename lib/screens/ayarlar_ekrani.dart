import 'package:material_ui/material_ui.dart';

import '../services/cihaz.dart';
import '../services/senkron.dart';
import '../services/store.dart';
import '../ui/parcalar.dart';
import '../ui/tema.dart';
import 'bildirim_ayarlari.dart';
import 'seyahat_ekrani.dart';

/// Genel ayarlar.
class AyarlarEkrani extends StatefulWidget {
  const AyarlarEkrani({super.key, required this.store});
  final Store store;

  @override
  State<AyarlarEkrani> createState() => _AyarlarEkraniState();
}

class _AyarlarEkraniState extends State<AyarlarEkrani> {
  Store get s => widget.store;

  Future<void> _ac(Widget w) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    if (mounted) setState(() {});
  }

  Future<void> _modAdiDegistir() async {
    final c = TextEditingController(text: s.modAdi);
    final yeni = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Özel gün modunun adı'),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: 20,
          decoration: const InputDecoration(helperText: 'Ekranlarda bu ad görünür.'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, Store.varsayilanModAdi), child: const Text('Varsayılan')),
          TextButton(onPressed: () => Navigator.pop(context, c.text), child: const Text('Kaydet')),
        ],
      ),
    );
    if (yeni != null && mounted) setState(() => s.modAdi = yeni);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    Widget gecis(String baslik, String alt, Widget hedef) => ListTile(
          title: Text(baslik, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: r.yazi)),
          subtitle: Text(alt, style: TextStyle(fontSize: 13, color: r.soluk)),
          trailing: Icon(Icons.chevron_right, color: r.soluk),
          onTap: () => _ac(hedef),
        );
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 24), children: [
          const SayfaBasligi('Ayarlar'),
          const SizedBox(height: 8),
          Kutu(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: [
              gecis('Konum', s.konum?.label ?? '-', SeyahatEkrani(store: s)),
              gecis('Vakit bildirimleri', 'Ezan, hatırlatma, geri sayım', BildirimAyarlari(store: s)),
              gecis('Temalar', 'Uygulama ve widget görünümü', TemaEkrani(store: s)),
            ]),
          ),
          const SizedBox(height: 20),
          Padding(padding: const EdgeInsets.only(left: 4, bottom: 10), child: Etiket('Kullanıcı')),
          Segment<String?>(
            secenekler: const [('kadin', 'Kadın'), ('erkek', 'Erkek'), (null, 'Belirtilmedi')],
            secili: s.cinsiyet,
            degisti: (v) async {
              setState(() => s.cinsiyet = v);
              await Senkron.planla(s);
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text('Kadın seçilirse ${s.modAdi} (özel gün modu) ve takibi açılır. Bilgi sadece telefonda kalır.',
                style: TextStyle(fontSize: 12, color: r.soluk)),
          ),
          if (s.kadin) ...[
            const SizedBox(height: 12),
            Kutu(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: ListTile(
                title: Text('Özel gün modunun adı',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: r.yazi)),
                subtitle: Text(s.modAdi, style: TextStyle(fontSize: 13, color: r.soluk)),
                trailing: Icon(Icons.edit_outlined, color: r.soluk),
                onTap: _modAdiDegistir,
              ),
            ),
          ],
          const SizedBox(height: 24),
          Text(
            'Vakitler: Diyanet İşleri Başkanlığı. Telefonda yaklaşık 30 günlük veri saklanır; '
            'veri biterse ve internet yoksa vakitler yaklaşık hesaplanır.',
            style: TextStyle(fontSize: 12, height: 1.5, color: r.soluk),
          ),
        ]),
      ),
    );
  }
}

/// Uygulama ve widget teması.
class TemaEkrani extends StatefulWidget {
  const TemaEkrani({super.key, required this.store});
  final Store store;

  @override
  State<TemaEkrani> createState() => _TemaEkraniState();
}

class _TemaEkraniState extends State<TemaEkrani> {
  Store get s => widget.store;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 24), children: [
          const SayfaBasligi('Temalar'),
          const SizedBox(height: 8),
          Padding(padding: const EdgeInsets.only(left: 4, bottom: 10), child: Etiket('Uygulama')),
          Segment<String>(
            secenekler: const [('sistem', 'Telefona göre'), ('acik', 'Açık'), ('koyu', 'Koyu')],
            secili: s.tema,
            degisti: (v) {
              setState(() => s.tema = v);
              temaModu.value = temaModuCoz(v);
            },
          ),
          // iPhone widget'ı henüz yok.
          if (!ios) ...[
          const SizedBox(height: 24),
          Padding(padding: const EdgeInsets.only(left: 4, bottom: 10), child: Etiket('Ana ekran widget\'ları')),
          Segment<String>(
            secenekler: const [('acik', 'Açık'), ('koyu', 'Koyu')],
            secili: s.widgetTema,
            degisti: (v) async {
              setState(() => s.widgetTema = v);
              await Senkron.planla(s);
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text('Widget\'ı eklemek için ana ekranda boş bir yere basılı tutup "Widget\'lar"dan Mihrabım\'ı seçin.',
                style: TextStyle(fontSize: 12, color: r.soluk)),
          ),
          ],
        ]),
      ),
    );
  }
}
