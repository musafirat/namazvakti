import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../core/schedule.dart';
import '../services/bildirimler.dart';
import '../services/cihaz.dart';
import '../services/diyanet_api.dart';
import '../services/konum_servisi.dart';
import '../services/senkron.dart';
import '../services/store.dart';
import '../ui/tema.dart';
import 'konum_secici.dart';

/// İlk açılış: konum, profil ve izinler (3 adım).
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
  List<Map<String, dynamic>>? _ham;
  bool _bitiyor = false;

  Future<void> _bitir() async {
    setState(() => _bitiyor = true);
    final s = widget.store;
    s.cinsiyet = _cinsiyet;
    s.konum = _konum;
    s.ev = _konum;
    s.vakitlerHam = _ham!;
    s.sonGuncelleme = DateTime.now();
    s.onboarded = true;
    await Senkron.planla(s);
    await Senkron.arkaPlanGoreviniKur();
    widget.bitti();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final adim = switch (_adim) {
      0 => _KonumAdimi(
          konum: _konum,
          ham: _ham,
          secildi: (k, ham) => setState(() {
            _konum = k;
            _ham = ham;
          }),
          devam: () => setState(() => _adim = 1),
        ),
      1 => _ProfilAdimi(
          cinsiyet: _cinsiyet,
          secildi: (c) => setState(() => _cinsiyet = c),
          devam: () => setState(() => _adim = 2),
        ),
      _ => _IzinAdimi(bekle: _bitiyor, basla: _bitir),
    };
    return PopScope(
      canPop: _adim == 0,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) setState(() => _adim--);
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                          color: i <= _adim ? r.ana : r.cizgi, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                ],
              ]),
              const SizedBox(height: 24),
              Expanded(child: adim),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Adım başlığı: "ADIM 1 / 3", büyük başlık, açıklama.
class _Baslik extends StatelessWidget {
  const _Baslik(this.no, this.baslik, this.aciklama);
  final int no;
  final String baslik, aciklama;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('ADIM $no / 3',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 1, color: r.soluk)),
      const SizedBox(height: 10),
      Text(baslik, style: TextStyle(fontSize: 28, height: 1.2, fontWeight: FontWeight.w800, color: r.yazi)),
      const SizedBox(height: 10),
      Text(aciklama, style: TextStyle(fontSize: 15, height: 1.5, color: r.soluk)),
    ]);
  }
}

/// Alttaki koyu "Devam" düğmesi.
class _KoyuDugme extends StatelessWidget {
  const _KoyuDugme(this.yazi, this.onPressed);
  final String yazi;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return FilledButton(
      style: FilledButton.styleFrom(
          backgroundColor: r.koyuDugme,
          foregroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1B2421) : Colors.white),
      onPressed: onPressed,
      child: Text(yazi),
    );
  }
}

class _KonumAdimi extends StatefulWidget {
  const _KonumAdimi({required this.konum, required this.ham, required this.secildi, required this.devam});
  final Konum? konum;
  final List<Map<String, dynamic>>? ham;
  final void Function(Konum, List<Map<String, dynamic>>) secildi;
  final VoidCallback devam;

  @override
  State<_KonumAdimi> createState() => _KonumAdimiState();
}

class _KonumAdimiState extends State<_KonumAdimi> {
  final _api = DiyanetApi();
  List<Place>? _iller, _ilceler;
  Place? _il, _ilce;
  bool _bekle = false;
  String? _hata;

  @override
  void initState() {
    super.initState();
    _illeriYukle();
  }

  Future<void> _illeriYukle() async {
    try {
      final l = await _api.sehirler(DiyanetApi.turkiyeId);
      if (mounted) setState(() => _iller = l);
    } catch (_) {
      if (mounted) setState(() => _hata = 'Liste alınamadı. İnternet bağlantınızı kontrol edin.');
    }
  }

  Future<void> _ilSec(Place? il) async {
    setState(() {
      _il = il;
      _ilce = null;
      _ilceler = null;
    });
    if (il == null) return;
    try {
      final l = await _api.ilceler(il.id);
      if (mounted && _il == il) setState(() => _ilceler = l);
    } catch (_) {
      if (mounted) setState(() => _hata = 'İlçeler alınamadı.');
    }
  }

  /// Seçilen konumun vakitlerini indirir; onay satırı bugünkü imsakı gösterir.
  Future<void> _uygula(Konum k) async {
    setState(() {
      _bekle = true;
      _hata = null;
    });
    try {
      final ham = await _api.vakitlerHam(k.ilceId);
      if (ham.isEmpty) throw Exception();
      final kk = await KonumServisi.koordinatEkle(k);
      widget.secildi(kk, ham);
    } catch (_) {
      _hata = 'Vakitler indirilemedi. İnternet bağlantınızı kontrol edip tekrar deneyin.';
    }
    if (mounted) setState(() => _bekle = false);
  }

  Future<void> _gps() async {
    setState(() {
      _bekle = true;
      _hata = null;
    });
    try {
      final servis = KonumServisi(_api);
      final pos = await servis.konumAl();
      final k = pos == null ? null : await servis.enYakinIlce(pos);
      if (k == null) {
        setState(() {
          _bekle = false;
          _hata = 'Konum bulunamadı. Konum iznini ve GPS\'i kontrol edin ya da listeden seçin.';
        });
        return;
      }
      _il = _iller?.where((p) => p.id == k.sehirId).firstOrNull;
      if (_il != null) {
        _ilceler = await _api.ilceler(_il!.id);
        _ilce = _ilceler!.where((p) => p.id == k.ilceId).firstOrNull;
      }
      await _uygula(k);
    } catch (_) {
      setState(() {
        _bekle = false;
        _hata = 'Bağlantı hatası. Listeden seçmeyi deneyin.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final ham = widget.ham;
    String? imsak;
    if (ham != null) {
      final now = DateTime.now();
      for (final row in ham) {
        try {
          final d = PrayerDay.fromApi(row);
          if (d.date == DateTime(now.year, now.month, now.day)) imsak = saat(d.times[Vakit.imsak]!);
        } catch (_) {}
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: ListView(children: [
          const _Baslik(1, 'Hangi şehirdesiniz?',
              'Vakitler Diyanet İşleri Başkanlığı verisiyle, bulunduğunuz ilçeye göre gösterilir.'),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _bekle ? null : _gps,
            icon: const Icon(Icons.my_location),
            label: const Text('Konumumu otomatik bul'),
          ),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: Divider(color: r.cizgi)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('ya da listeden seçin', style: TextStyle(fontSize: 13, color: r.soluk)),
            ),
            Expanded(child: Divider(color: r.cizgi)),
          ]),
          const SizedBox(height: 24),
          _Acilir(
            etiket: 'İl',
            liste: _iller,
            secili: _il,
            degisti: _bekle ? null : _ilSec,
          ),
          const SizedBox(height: 14),
          _Acilir(
            etiket: 'İlçe',
            liste: _ilceler,
            secili: _ilce,
            degisti: _bekle || _il == null
                ? null
                : (p) {
                    if (p == null) return;
                    setState(() => _ilce = p);
                    _uygula(Konum(
                        ulkeId: DiyanetApi.turkiyeId,
                        sehirId: _il!.id,
                        ilceId: p.id,
                        sehir: _il!.name,
                        ilce: p.name));
                  },
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _bekle
                  ? null
                  : () async {
                      final k = await KonumSecici.ac(context);
                      if (k != null) {
                        setState(() {
                          _il = null;
                          _ilce = null;
                        });
                        await _uygula(k);
                      }
                    },
              child: const Text('Yurt dışındayım'),
            ),
          ),
          if (_bekle) const Padding(padding: EdgeInsets.all(8), child: Center(child: CircularProgressIndicator())),
          if (_hata != null)
            Text(_hata!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 14)),
          if (!_bekle && widget.konum != null && ham != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(color: r.acikYesil, borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                Icon(Icons.check, color: r.ana, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${widget.konum!.label}${imsak == null ? '' : ' · Bugün imsak $imsak'}',
                    style: TextStyle(fontSize: 14, height: 1.4, fontWeight: FontWeight.w600, color: Theme.of(context).brightness == Brightness.dark ? r.yazi : r.ana),
                  ),
                ),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      _KoyuDugme('Devam', widget.konum != null && ham != null && !_bekle ? widget.devam : null),
    ]);
  }
}

class _Acilir extends StatelessWidget {
  const _Acilir({required this.etiket, required this.liste, required this.secili, required this.degisti});
  final String etiket;
  final List<Place>? liste;
  final Place? secili;
  final ValueChanged<Place?>? degisti;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final kenar = OutlineInputBorder(
        borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: r.cizgi));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(etiket, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: r.soluk)),
      const SizedBox(height: 6),
      DropdownButtonFormField<int>(
        key: ValueKey('$etiket-${secili?.id}-${liste?.length}'),
        initialValue: secili?.id,
        isExpanded: true,
        menuMaxHeight: 420,
        borderRadius: BorderRadius.circular(14),
        decoration: InputDecoration(
          filled: true,
          fillColor: r.kart,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: kenar,
          enabledBorder: kenar,
          hintText: liste == null ? (degisti == null ? '' : 'Yükleniyor...') : 'Seçin',
        ),
        style: TextStyle(fontFamily: 'Manrope', fontSize: 16, color: r.yazi),
        items: [
          for (final p in liste ?? const <Place>[])
            DropdownMenuItem(value: p.id, child: Text(duzAd(p.name), overflow: TextOverflow.ellipsis)),
        ],
        onChanged: degisti == null || liste == null
            ? null
            : (id) => degisti!(liste!.where((p) => p.id == id).firstOrNull),
      ),
    ]);
  }
}

class _ProfilAdimi extends StatelessWidget {
  const _ProfilAdimi({required this.cinsiyet, required this.secildi, required this.devam});
  final String? cinsiyet;
  final ValueChanged<String?> secildi;
  final VoidCallback devam;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    Widget kart(String deger, String ad, IconData ikon) {
      final sec = cinsiyet == deger;
      final renk = sec ? r.ana : r.yazi;
      return Expanded(
        child: Semantics(
          selected: sec,
          button: true,
          child: Material(
            color: r.kart,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: sec ? r.ana : r.cizgi, width: sec ? 2 : 1),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => secildi(deger),
              child: SizedBox(
                height: 132,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(ikon, size: 32, color: renk),
                  const SizedBox(height: 10),
                  Text(ad, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: renk)),
                ]),
              ),
            ),
          ),
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: ListView(children: [
          const _Baslik(2, 'Uygulamayı size göre ayarlayalım',
              'Bu bilgi sadece telefonunuzda kalır. Kadın kullanıcılar için ${Store.varsayilanModAdi} açılır.'),
          const SizedBox(height: 24),
          Row(children: [
            kart('kadin', 'Kadın', Icons.face_3_outlined),
            const SizedBox(width: 12),
            kart('erkek', 'Erkek', Icons.face_outlined),
          ]),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: r.gulZemin, borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.dark_mode_outlined, color: r.gul, size: 20),
                const SizedBox(width: 10),
                Text(Store.varsayilanModAdi, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: r.gul)),
              ]),
              const SizedBox(height: 12),
              Text(
                'Mod açıkken namaz bildirimleri sessize alınır ve gün sayılır. '
                'Ramazan\'da imsak ve iftar hatırlatmaları çalışmaya devam eder.',
                style: TextStyle(fontSize: 14, height: 1.5, color: r.yazi),
              ),
              const SizedBox(height: 12),
              Text('Modu istediğiniz zaman ana ekrandan açıp kapatabilirsiniz.',
                  style: TextStyle(fontSize: 13, height: 1.5, color: r.soluk)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      _KoyuDugme('Devam', cinsiyet == null ? null : devam),
      const SizedBox(height: 10),
      SizedBox(
        height: 48,
        child: TextButton(
          style: TextButton.styleFrom(foregroundColor: r.soluk),
          onPressed: () {
            secildi(null);
            devam();
          },
          child: const Text('Belirtmek istemiyorum',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        ),
      ),
    ]);
  }
}

class _IzinAdimi extends StatefulWidget {
  const _IzinAdimi({required this.bekle, required this.basla});
  final bool bekle;
  final VoidCallback basla;

  @override
  State<_IzinAdimi> createState() => _IzinAdimiState();
}

class _IzinAdimiState extends State<_IzinAdimi> with WidgetsBindingObserver {
  bool _bildirim = false, _alarm = false, _pil = false, _konum = false, _dnd = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _kontrol();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Ayarlar ekranından dönünce durumları yenile.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _kontrol();
  }

  Future<void> _kontrol() async {
    final b = await Bildirimler.bildirimIzniVar();
    final a = await Bildirimler.tamZamanliIzinVar();
    final p = await Cihaz.pilKisitlamasiYok();
    final k = await Geolocator.checkPermission();
    final d = await Bildirimler.rahatsizEtmeyinVar();
    if (!mounted) return;
    setState(() {
      _bildirim = b;
      _alarm = a;
      _pil = p;
      _konum = k == LocationPermission.always || k == LocationPermission.whileInUse;
      _dnd = d;
    });
  }

  Future<void> _iste(Future<void> Function() f) async {
    await f();
    await _kontrol();
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: ListView(children: [
          _Baslik(3, 'Ezanı kaçırmamanız için',
              '${ios ? 'iPhone\'un' : 'Android\'in'} birkaç izni gerekiyor. Her birinin ne işe yaradığı altında yazıyor.'),
          const SizedBox(height: 22),
          _IzinSatiri(
              ikon: Icons.notifications_none,
              baslik: 'Bildirimler',
              alt: 'Ezan ve hatırlatma bildirimi',
              verildi: _bildirim,
              iste: () => _iste(Bildirimler.bildirimIzniIste)),
          // iOS'ta tam zamanlı alarm, pil ve Rahatsız Etmeyin izinleri yok.
          if (!ios) _IzinSatiri(
              ikon: Icons.alarm,
              baslik: 'Tam zamanlı alarm',
              alt: 'Ezan tam vaktinde çalsın',
              verildi: _alarm,
              iste: () => _iste(Bildirimler.tamZamanliIzniIste)),
          if (!ios) _IzinSatiri(
              ikon: Icons.battery_charging_full,
              baslik: 'Pil kısıtlaması yok',
              alt: 'Telefon uyurken de çalışsın',
              verildi: _pil,
              iste: () => _iste(Cihaz.pilIzniIste)),
          _IzinSatiri(
              ikon: Icons.place_outlined,
              baslik: 'Konum',
              alt: 'Seyahat modu ve kıble için',
              verildi: _konum,
              iste: () => _iste(() async => Geolocator.requestPermission())),
          if (!ios) _IzinSatiri(
              ikon: Icons.do_not_disturb_on_outlined,
              baslik: 'Rahatsız Etmeyin erişimi',
              alt: 'İsteğe bağlı · vakitte otomatik sessiz',
              verildi: _dnd,
              istege: true,
              iste: () => _iste(Bildirimler.rahatsizEtmeyinIste)),
        ]),
      ),
      const SizedBox(height: 12),
      if (widget.bekle)
        const Center(child: CircularProgressIndicator())
      else
        _KoyuDugme('Başla', widget.basla),
    ]);
  }
}

class _IzinSatiri extends StatelessWidget {
  const _IzinSatiri({
    required this.ikon,
    required this.baslik,
    required this.alt,
    required this.verildi,
    required this.iste,
    this.istege = false,
  });
  final IconData ikon;
  final String baslik, alt;
  final bool verildi, istege;
  final VoidCallback iste;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final dugmeStil = TextStyle(fontFamily: 'Manrope', fontSize: 13, fontWeight: FontWeight.w700);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: r.kart, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          Icon(ikon, color: r.ana, size: 24),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(baslik, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: r.yazi)),
              const SizedBox(height: 2),
              Text(alt, style: TextStyle(fontSize: 13, color: r.soluk)),
            ]),
          ),
          const SizedBox(width: 8),
          if (verildi)
            Text('Verildi', style: dugmeStil.copyWith(color: Theme.of(context).colorScheme.primary))
          else if (istege)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  textStyle: dugmeStil),
              onPressed: iste,
              child: const Text('İzin ver'),
            )
          else
            FilledButton(
              style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  textStyle: dugmeStil),
              onPressed: iste,
              child: const Text('İzin ver'),
            ),
        ]),
      ),
    );
  }
}
