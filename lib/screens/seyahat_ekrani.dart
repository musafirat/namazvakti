import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../services/senkron.dart';
import '../services/store.dart';
import '../ui/parcalar.dart';
import '../ui/tema.dart';
import 'ana_ekran.dart' show SeyahatKarti;
import 'konum_secici.dart';

/// Seyahat modu: konum değişikliği, seferi bilgisi ve kayıtlı konumlar.
class SeyahatEkrani extends StatefulWidget {
  const SeyahatEkrani({super.key, required this.store});
  final Store store;

  @override
  State<SeyahatEkrani> createState() => _SeyahatEkraniState();
}

class _SeyahatEkraniState extends State<SeyahatEkrani> {
  Store get s => widget.store;
  bool _bekle = false;

  Future<void> _gec(Konum k) async {
    setState(() => _bekle = true);
    try {
      await Senkron.konumDegistir(s, k);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Vakitler indirilemedi. İnternet bağlantınızı kontrol edin.')));
      }
    }
    if (mounted) setState(() => _bekle = false);
  }

  Future<String?> _adSor(String baslik, {String? ad}) {
    final c = TextEditingController(text: ad);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(baslik),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Örn. Memleket, İş'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
          TextButton(
              onPressed: () => Navigator.pop(context, c.text.trim().isEmpty ? null : c.text.trim()),
              child: const Text('Kaydet')),
        ],
      ),
    );
  }

  Future<void> _ekle() async {
    final k = await KonumSecici.ac(context);
    if (k == null || !mounted) return;
    final ad = await _adSor('Konuma ad verin');
    if (ad == null) return;
    setState(() => s.kayitliKonumlar = [...s.kayitliKonumlar, (ad, k)]);
  }

  Future<void> _duzenle(int i) async {
    final l = s.kayitliKonumlar;
    final secim = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: const Text('Adını değiştir'), onTap: () => Navigator.pop(context, 'ad')),
          ListTile(title: const Text('Ev olarak ayarla'), onTap: () => Navigator.pop(context, 'ev')),
          ListTile(title: const Text('Sil'), onTap: () => Navigator.pop(context, 'sil')),
        ]),
      ),
    );
    if (secim == 'sil') {
      l.removeAt(i);
    } else if (secim == 'ev') {
      s.ev = l[i].$2;
    } else if (secim == 'ad') {
      final ad = await _adSor('Yeni ad', ad: l[i].$1);
      if (ad == null) return;
      l[i] = (ad, l[i].$2);
    } else {
      return;
    }
    setState(() => s.kayitliKonumlar = l);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final k = s.konum;
    final ev = s.ev;
    final onceki = s.seyahatOnceki;
    final kayitli = s.kayitliKonumlar;
    Widget satir(String ad, String etiket, {bool simdi = false, VoidCallback? onTap, VoidCallback? uzun}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: r.kart,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _bekle ? null : onTap,
              onLongPress: uzun,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(children: [
                  Expanded(
                    child: Text(ad, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: r.yazi)),
                  ),
                  Text(etiket,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: simdi ? Theme.of(context).colorScheme.primary : r.soluk)),
                ]),
              ),
            ),
          ),
        );

    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 24), children: [
          const SayfaBasligi('Seyahat modu'),
          const SizedBox(height: 8),
          if (onceki != null && k != null) ...[
            SeyahatKarti(store: s, onceki: onceki, degisti: () => setState(() {})),
            const SizedBox(height: 16),
          ],
          Kutu(
            renk: r.krem,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.info_outline, color: r.kremBaslik, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Diyanet\'e göre 90 km\'den uzağa gidip 15 günden az kalacaksanız seferi sayılırsınız. '
                  'Dört rekâtlı farzlar iki rekât kılınır.',
                  style: TextStyle(fontSize: 14, height: 1.5, color: r.kremYazi),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          Kutu(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: [
              AnahtarSatiri(
                baslik: 'Konumu kendiliğinden güncelle',
                alt: 'Şehir değişince haber ver',
                deger: s.seyahatModu,
                degisti: (v) => setState(() => s.seyahatModu = v),
              ),
              AnahtarSatiri(
                baslik: 'Seferi hatırlatması',
                alt: 'Vakit bildiriminde kısa not',
                deger: s.seferiHatirlatma,
                degisti: (v) async {
                  setState(() => s.seferiHatirlatma = v);
                  await Senkron.planla(s);
                },
              ),
            ]),
          ),
          if (s.seyahatModu)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
              child: Text(
                'Arka planda çalışması için konum izninde "Her zaman izin ver" seçilmelidir; '
                'aksi halde uygulama açıldığında kontrol edilir.',
                style: TextStyle(fontSize: 12, color: r.soluk),
              ),
            ),
          const SizedBox(height: 20),
          Padding(padding: const EdgeInsets.only(left: 4, bottom: 10), child: Etiket('Kayıtlı konumlar')),
          if (ev != null)
            satir(ev.label, ev.ilceId == k?.ilceId ? 'Ev · Şu an' : 'Ev',
                simdi: ev.ilceId == k?.ilceId, onTap: ev.ilceId == k?.ilceId ? null : () => _gec(ev)),
          if (k != null && k.ilceId != ev?.ilceId && !kayitli.any((e) => e.$2.ilceId == k.ilceId))
            satir(k.label, 'Şu an', simdi: true, onTap: () async {
              final ad = await _adSor('Bu konumu kaydet');
              if (ad != null) setState(() => s.kayitliKonumlar = [...s.kayitliKonumlar, (ad, k)]);
            }),
          for (var i = 0; i < kayitli.length; i++)
            if (kayitli[i].$2.ilceId != ev?.ilceId)
              satir(
                kayitli[i].$2.label,
                kayitli[i].$2.ilceId == k?.ilceId ? '${kayitli[i].$1} · Şu an' : kayitli[i].$1,
                simdi: kayitli[i].$2.ilceId == k?.ilceId,
                onTap: () => _gec(kayitli[i].$2),
                uzun: () => _duzenle(i),
              ),
          if (_bekle) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
          const SizedBox(height: 8),
          Text('Bir konuma dokununca vakitler oraya göre ayarlanır. Basılı tutarak düzenleyebilirsiniz.',
              style: TextStyle(fontSize: 12, color: r.soluk)),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _bekle
                ? null
                : () async {
                    final yeni = await KonumSecici.ac(context);
                    if (yeni != null) await _gec(yeni);
                  },
            icon: const Icon(Icons.edit_location_alt_outlined),
            label: const Text('Konumu değiştir'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _bekle ? null : _ekle,
            icon: const Icon(Icons.add_location_alt_outlined),
            label: const Text('Konum kaydet'),
          ),
        ]),
      ),
    );
  }
}
