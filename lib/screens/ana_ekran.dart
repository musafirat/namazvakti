import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/icerik.dart';
import '../core/models.dart';
import '../core/schedule.dart';
import '../services/senkron.dart';
import '../services/store.dart';
import 'ayarlar_ekrani.dart';
import 'ozel_gun_ekrani.dart';

class AnaEkran extends StatefulWidget {
  const AnaEkran({super.key, required this.store});
  final Store store;

  @override
  State<AnaEkran> createState() => _AnaEkranState();
}

class _AnaEkranState extends State<AnaEkran> with WidgetsBindingObserver {
  late Timer _timer;
  DateTime _now = DateTime.now();
  Icerik? _icerik;
  bool _senkron = false;

  Store get s => widget.store;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _now = DateTime.now());
    });
    Senkron.icerik().then((i) => setState(() => _icerik = i));
    _yenile();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _yenile();
  }

  Future<void> _yenile() async {
    if (_senkron) return;
    setState(() => _senkron = true);
    await Senkron.calistir();
    if (mounted) setState(() => _senkron = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final gunler = s.gunler;
    final bugun = DateTime(_now.year, _now.month, _now.day);
    final bugunVakit = gunler.where((d) => d.date == bugun).firstOrNull;
    final sirada = siradakiVakit(gunler, _now);
    final mevcut = mevcutVakit(gunler, _now);
    final metin = mevcut == null ? null : _icerik?.sec(mevcut.vakit, _now);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.konum?.label ?? 'Namaz Vakti'),
        actions: [
          if (s.kadin)
            IconButton(
              tooltip: 'Özel gün',
              icon: Icon(s.ozelGunAktif ? Icons.favorite : Icons.favorite_border),
              onPressed: () async {
                await Navigator.push(context,
                    MaterialPageRoute(builder: (_) => OzelGunEkrani(store: s)));
                setState(() {});
              },
            ),
          IconButton(
            tooltip: 'Ayarlar',
            icon: const Icon(Icons.settings),
            onPressed: () async {
              await Navigator.push(context,
                  MaterialPageRoute(builder: (_) => AyarlarEkrani(store: s)));
              setState(() {});
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _yenile,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (bugunVakit != null)
              Text(bugunVakit.hijri, textAlign: TextAlign.center, style: t.titleMedium),
            const SizedBox(height: 12),
            if (sirada != null)
              Card(
                color: cs.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Column(children: [
                    Text('${sirada.vakit.ad} vaktine kalan', style: t.titleMedium),
                    const SizedBox(height: 8),
                    Text(
                      kalanSure(sirada.time.difference(_now)),
                      style: t.displayMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                  ]),
                ),
              )
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _senkron
                        ? 'Vakitler yükleniyor...'
                        : 'Vakit verisi yok. İnternete bağlanıp aşağı çekerek yenileyin.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            if (s.ozelGunAktif)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.notifications_off),
                  title: const Text('Özel gün modu açık'),
                  subtitle: Text('${s.ozelGunler.last.gunSayisi(_now)}. gün. '
                      'Namaz bildirimleri susturuldu.'),
                ),
              ),
            const SizedBox(height: 8),
            if (bugunVakit != null)
              Card(
                child: Column(children: [
                  for (final v in Vakit.values)
                    ListTile(
                      selected: mevcut?.vakit == v && mevcut?.day == bugunVakit,
                      title: Text(v.ad),
                      trailing: Text(saat(bugunVakit.times[v]!), style: t.titleLarge),
                    ),
                ]),
              ),
            if (metin != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(metin.tur, style: t.labelLarge?.copyWith(color: cs.primary)),
                    const SizedBox(height: 8),
                    Text(metin.metin, style: t.bodyLarge),
                    const SizedBox(height: 8),
                    Text(metin.kaynak, style: t.bodySmall),
                  ]),
                ),
              ),
            if (s.sonGuncelleme != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'Kaynak: Diyanet İşleri Başkanlığı · Son güncelleme: '
                  '${iki(s.sonGuncelleme!.day)}.${iki(s.sonGuncelleme!.month)} ${saat(s.sonGuncelleme!)}',
                  textAlign: TextAlign.center,
                  style: t.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
