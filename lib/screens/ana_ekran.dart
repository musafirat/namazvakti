import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/cami.dart' show mesafe;
import '../core/gunluk.dart';
import '../core/icerik.dart';
import '../core/models.dart';
import '../core/schedule.dart';
import '../core/tarih.dart';
import '../services/diyanet_api.dart';
import '../services/senkron.dart';
import '../services/store.dart';
import '../ui/parcalar.dart';
import '../ui/tema.dart';
import 'ozel_gun_ekrani.dart';
import 'seyahat_ekrani.dart';
import 'sozluk_ekrani.dart';
import 'yemek_ekrani.dart';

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
  Sozluk? _sozluk;
  Yemekler? _yemekler;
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
    Sozluk.yukle().then((x) => setState(() => _sozluk = x));
    Yemekler.yukle().then((x) => setState(() => _yemekler = x));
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

  Future<void> _ac(Widget w) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final gunler = s.gunler;
    final bugun = DateTime(_now.year, _now.month, _now.day);
    final bugunVakit = gunler.where((d) => d.date == bugun).firstOrNull;
    final sirada = siradakiVakit(gunler, _now);
    final mevcut = mevcutVakit(gunler, _now);
    final metin = mevcut == null ? null : _icerik?.sec(mevcut.vakit, _now);
    final onceki = s.seyahatOnceki;
    final kelime = _sozluk?.gunun(_now);
    final yemek = _yemekler?.gunun(_now);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _yenile,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            children: [
              Row(children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _ac(SeyahatEkrani(store: s)),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Flexible(
                            child: Text(s.konum?.label ?? 'Mihrabım',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: r.yazi)),
                          ),
                          const SizedBox(width: 6),
                          Icon(Icons.keyboard_arrow_down, size: 18, color: r.yazi),
                        ]),
                        const SizedBox(height: 2),
                        Text(
                          [gunAyHafta(_now), if (bugunVakit != null && bugunVakit.hijri.isNotEmpty) bugunVakit.hijri]
                              .join(' · '),
                          style: TextStyle(fontSize: 13, color: r.soluk),
                        ),
                      ]),
                    ),
                  ),
                ),
                if (s.kadin)
                  Material(
                    color: s.ozelGunAktif ? r.gulZemin : r.kart,
                    shape: StadiumBorder(side: BorderSide(color: s.ozelGunAktif ? r.gul : r.cizgi)),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => _ac(OzelGunEkrani(store: s)),
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.dark_mode_outlined, size: 16, color: r.gul),
                          const SizedBox(width: 6),
                          Text(
                            s.ozelGunAktif ? '${s.modAdi} · ${s.ozelGunler.last.gunSayisi(_now)}. gün' : s.modAdi,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: r.gul),
                          ),
                        ]),
                      ),
                    ),
                  ),
              ]),
              const SizedBox(height: 16),
              if (onceki != null && s.konum != null) ...[
                SeyahatKarti(store: s, onceki: onceki, degisti: () => setState(() {})),
                const SizedBox(height: 16),
              ],
              if (sirada != null)
                _SayacKarti(
                  gunler: gunler,
                  sirada: sirada,
                  mevcut: mevcut,
                  now: _now,
                  onceden: s.vakitAyarlari[sirada.vakit]!.oncedenDk,
                )
              else
                Kutu(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _senkron
                        ? 'Vakitler yükleniyor...'
                        : 'Vakit verisi yok. İnternete bağlanıp aşağı çekerek yenileyin.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: r.yazi),
                  ),
                ),
              const SizedBox(height: 16),
              if (bugunVakit != null)
                Kutu(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  yaricap: 20,
                  child: Column(children: [
                    for (final v in Vakit.values)
                      _VakitSatiri(
                        ad: v.ad,
                        saat: saat(bugunVakit.times[v]!),
                        simdi: mevcut?.vakit == v && mevcut?.day == bugunVakit,
                        gecti: !bugunVakit.times[v]!.isAfter(_now),
                      ),
                  ]),
                ),
              if (bugunVakit?.yaklasik == true)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Diyanet verisi bitti ve internet yok. Vakitler telefonda yaklaşık hesaplandı, '
                    'birkaç dakika fark olabilir.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: r.kremBaslik),
                  ),
                ),
              if (metin != null) ...[
                const SizedBox(height: 16),
                Kutu(
                  renk: r.krem,
                  yaricap: 20,
                  padding: const EdgeInsets.all(18),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Etiket('${mevcut!.vakit.ad} vaktinin ${metin.tur == 'Ayet' ? 'ayeti' : 'hadisi'}',
                        renk: r.kremBaslik),
                    const SizedBox(height: 8),
                    Text('“${metin.metin}”', style: TextStyle(fontSize: 15, height: 1.5, color: r.kremYazi)),
                    const SizedBox(height: 8),
                    Text(metin.kaynak,
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: r.kremBaslik)),
                  ]),
                ),
              ],
              if (kelime != null) ...[
                const SizedBox(height: 12),
                _GununKarti(
                  etiket: 'Günün kelimesi',
                  onTap: () => _ac(const SozlukEkrani()),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(kelime.kelime, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: r.yazi)),
                    const SizedBox(height: 4),
                    Text(kelime.anlam, style: TextStyle(fontSize: 14, height: 1.45, color: r.soluk)),
                  ]),
                ),
              ],
              if (yemek != null) ...[
                const SizedBox(height: 12),
                _GununKarti(
                  etiket: 'Günün yemeği',
                  onTap: () => _ac(YemekEkrani(yemek: yemek)),
                  child: Row(children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: r.acikYesil, borderRadius: BorderRadius.circular(12)),
                      child: Icon(Icons.restaurant_outlined, size: 20, color: Theme.of(context).colorScheme.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(yemek.ad, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: r.yazi)),
                        const SizedBox(height: 2),
                        Text('${yemek.tur} · Tarifi gör', style: TextStyle(fontSize: 13, color: r.soluk)),
                      ]),
                    ),
                  ]),
                ),
              ],
              if (s.sonGuncelleme != null)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text(
                    'Kaynak: Diyanet İşleri Başkanlığı · Son güncelleme '
                    '${iki(s.sonGuncelleme!.day)}.${iki(s.sonGuncelleme!.month)} ${saat(s.sonGuncelleme!)}',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: r.soluk),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ana ekrandaki dokunulabilir günlük kart (günün kelimesi, günün yemeği).
class _GununKarti extends StatelessWidget {
  const _GununKarti({required this.etiket, required this.onTap, required this.child});
  final String etiket;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Material(
      color: r.kart,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Etiket(etiket),
                const SizedBox(height: 8),
                child,
              ]),
            ),
            Icon(Icons.chevron_right, color: r.soluk),
          ]),
        ),
      ),
    );
  }
}

class _SayacKarti extends StatelessWidget {
  const _SayacKarti(
      {required this.gunler, required this.sirada, required this.mevcut, required this.now, required this.onceden});
  final List<PrayerDay> gunler;
  final VakitAni sirada;
  final VakitAni? mevcut;
  final DateTime now;
  final int onceden;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    // Çubuk, bir önceki vakitten sıradaki vakte geçen süreyi gösterir.
    double oran = 0;
    if (mevcut != null) {
      final toplam = sirada.time.difference(mevcut!.time).inSeconds;
      if (toplam > 0) oran = now.difference(mevcut!.time).inSeconds / toplam;
    }
    final alt = [
      if (mevcut != null) '${mevcut!.vakit.ad} vakti',
      if (onceden > 0) '$onceden dk önce ${sirada.vakit.ad.toLowerCase()} hatırlatması',
    ].join(' · ');
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(color: r.ana, borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Expanded(
            child: Text(hedefYazi(sirada.vakit),
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: r.anaSoluk)),
          ),
          Text(saat(sirada.time), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: r.anaUstu)),
        ]),
        const SizedBox(height: 14),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            kalanSure(sirada.time.difference(now)),
            style: TextStyle(
              fontSize: 56,
              height: 1,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
              color: r.anaUstu,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Cubuk(oran: oran, zemin: const Color(0xFF2E6E68), dolgu: r.amber),
        if (alt.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(alt, style: TextStyle(fontSize: 13, color: r.anaSoluk)),
        ],
      ]),
    );
  }
}

class _VakitSatiri extends StatelessWidget {
  const _VakitSatiri({required this.ad, required this.saat, required this.simdi, required this.gecti});
  final String ad, saat;
  final bool simdi, gecti;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final koyu = Theme.of(context).brightness == Brightness.dark;
    final renk = simdi ? (koyu ? r.amber : r.ana) : (gecti ? r.gecmis : r.yazi);
    final kalin = simdi ? FontWeight.w800 : (gecti ? FontWeight.w600 : FontWeight.w700);
    return Container(
      margin: EdgeInsets.symmetric(horizontal: simdi ? 8 : 0),
      padding: EdgeInsets.symmetric(horizontal: simdi ? 10 : 18, vertical: 10),
      decoration: simdi ? BoxDecoration(color: r.acikYesil, borderRadius: BorderRadius.circular(12)) : null,
      child: Row(children: [
        Expanded(
          child: Text(simdi ? '$ad · şimdi' : ad, style: TextStyle(fontSize: 15, fontWeight: kalin, color: renk)),
        ),
        Text(saat,
            style: TextStyle(
                fontSize: 16,
                fontWeight: gecti && !simdi ? FontWeight.w700 : FontWeight.w800,
                color: renk,
                fontFeatures: const [FontFeature.tabularFigures()])),
      ]),
    );
  }
}

/// Seyahatte konum değişince gösterilen kart: Tamam / önceki konumda kal.
class SeyahatKarti extends StatelessWidget {
  const SeyahatKarti({super.key, required this.store, required this.onceki, required this.degisti});
  final Store store;
  final Konum onceki;
  final VoidCallback degisti;

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final k = store.konum!;
    final ev = store.ev;
    final km = ev?.enlem != null && k.enlem != null
        ? (mesafe(ev!.enlem!, ev.boylam!, k.enlem!, k.boylam!) / 1000).round()
        : null;
    return Kutu(
      renk: r.ana,
      yaricap: 20,
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.near_me_outlined, color: r.amber, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Yeni konum: ${k.label}',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: r.anaUstu)),
          ),
        ]),
        const SizedBox(height: 8),
        Text(
          '${km != null && ev?.ilceId != k.ilceId ? 'Evinizden $km km uzaktasınız. ' : ''}'
          'Vakitler ve bildirimler ${yonelme(k.sehirAd)} göre ayarlandı.',
          style: TextStyle(fontSize: 14, height: 1.5, color: r.anaSoluk),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF12544F),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(fontFamily: 'Manrope', fontSize: 14, fontWeight: FontWeight.w800)),
              onPressed: () {
                store.seyahatOnceki = null;
                degisti();
              },
              child: const Text('Tamam'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF6FA39D)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(fontFamily: 'Manrope', fontSize: 14, fontWeight: FontWeight.w700)),
              onPressed: () async {
                store.seyahatYoksay = k.ilceId;
                store.konum = onceki;
                store.seyahatOnceki = null;
                degisti();
                try {
                  await Senkron.vakitleriIndir(store, DiyanetApi());
                } catch (_) {}
                await Senkron.planla(store);
                degisti();
              },
              child: Text('${bulunma(onceki.ilceAd)} kal', overflow: TextOverflow.ellipsis),
            ),
          ),
        ]),
      ]),
    );
  }
}
