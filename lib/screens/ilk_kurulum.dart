import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../services/bildirimler.dart';
import '../services/diyanet_api.dart';
import '../services/senkron.dart';
import '../services/store.dart';
import 'konum_secici.dart';

/// İlk açılış: cinsiyet, konum ve izinler.
class IlkKurulum extends StatefulWidget {
  const IlkKurulum({super.key, required this.store, required this.bitti});
  final Store store;
  final VoidCallback bitti;

  @override
  State<IlkKurulum> createState() => _IlkKurulumState();
}

class _IlkKurulumState extends State<IlkKurulum> {
  int _adim = 0;
  String? _cinsiyet;
  Konum? _konum;
  bool _bekle = false;
  String? _hata;

  Future<void> _bitir() async {
    setState(() {
      _bekle = true;
      _hata = null;
    });
    final s = widget.store;
    s.cinsiyet = _cinsiyet;
    s.konum = _konum;
    try {
      await Senkron.vakitleriIndir(s, DiyanetApi());
    } catch (e) {
      setState(() {
        _bekle = false;
        _hata = 'Vakitler indirilemedi. İnternet bağlantınızı kontrol edip tekrar deneyin.\n$e';
      });
      return;
    }
    await Bildirimler.izinIste();
    s.onboarded = true;
    await Senkron.planla(s);
    await Senkron.arkaPlanGoreviniKur();
    widget.bitti();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final adimlar = [
      _Adim(
        baslik: 'Mihrabım\'a hoş geldiniz',
        aciklama: 'Uygulamayı size göre ayarlayabilmemiz için seçin. '
            'Kadın kullanıcılar için özel gün modu ve takibi açılır.',
        icerik: RadioGroup<String>(
          groupValue: _cinsiyet,
          onChanged: (v) => setState(() => _cinsiyet = v),
          child: Column(children: [
            for (final (k, ad) in [('kadin', 'Kadın'), ('erkek', 'Erkek')])
              RadioListTile<String>(value: k, title: Text(ad)),
          ]),
        ),
        devam: _cinsiyet == null ? null : () => setState(() => _adim = 1),
      ),
      _Adim(
        baslik: 'Konum',
        aciklama: 'Vakitler Diyanet İşleri Başkanlığı\'nın ilçe bazlı verisinden alınır.',
        icerik: Column(children: [
          if (_konum != null)
            ListTile(leading: const Icon(Icons.place), title: Text(_konum!.label)),
          OutlinedButton(
            onPressed: () async {
              final k = await KonumSecici.ac(context);
              if (k != null) setState(() => _konum = k);
            },
            child: Text(_konum == null ? 'Konum seç' : 'Değiştir'),
          ),
        ]),
        devam: _konum == null ? null : () => setState(() => _adim = 2),
      ),
      _Adim(
        baslik: 'İzinler',
        aciklama: 'Vakit girince haber verebilmemiz için bildirim izni, tam saatinde '
            'çalabilmesi için de "Alarmlar ve hatırlatıcılar" izni gerekiyor. '
            'Xiaomi, Huawei gibi telefonlarda pil tasarrufunu bu uygulama için kapatmanız önerilir.',
        icerik: Column(children: [
          if (_bekle) const CircularProgressIndicator(),
          if (_hata != null)
            Text(_hata!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ]),
        devam: _bekle ? null : _bitir,
        devamYazi: 'İzin ver ve başla',
      ),
    ];
    final a = adimlar[_adim];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LinearProgressIndicator(value: (_adim + 1) / adimlar.length),
              const SizedBox(height: 32),
              Text(a.baslik, style: t.headlineMedium),
              const SizedBox(height: 12),
              Text(a.aciklama, style: t.bodyLarge),
              const SizedBox(height: 24),
              a.icerik,
              const Spacer(),
              Row(children: [
                if (_adim > 0)
                  TextButton(
                    onPressed: _bekle ? null : () => setState(() => _adim--),
                    child: const Text('Geri'),
                  ),
                const Spacer(),
                FilledButton(onPressed: a.devam, child: Text(a.devamYazi)),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _Adim {
  _Adim({
    required this.baslik,
    required this.aciklama,
    required this.icerik,
    required this.devam,
    this.devamYazi = 'Devam',
  });
  final String baslik, aciklama, devamYazi;
  final Widget icerik;
  final VoidCallback? devam;
}
