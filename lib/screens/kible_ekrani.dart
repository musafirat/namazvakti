import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../core/cami.dart' show mesafe;
import '../core/hicri.dart';
import '../services/cihaz.dart';
import '../services/diyanet_api.dart';
import '../services/konum_servisi.dart';
import '../ui/parcalar.dart';
import '../ui/tema.dart';

/// Pusula: ivmeölçer ve manyetometreden eğime göre düzeltilmiş yön.
/// Android'in getRotationMatrix/getOrientation hesabıyla aynıdır.
double? pusulaYonu(List<double> a, List<double> m) {
  final hx = m[1] * a[2] - m[2] * a[1];
  final hy = m[2] * a[0] - m[0] * a[2];
  final hz = m[0] * a[1] - m[1] * a[0];
  final hn = math.sqrt(hx * hx + hy * hy + hz * hz);
  final an = math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2]);
  if (hn < 0.1 || an < 0.1) return null;
  final ax = a[0] / an, az = a[2] / an;
  final hxn = hx / hn, hyn = hy / hn, hzn = hz / hn;
  final my = az * hxn - ax * hzn;
  return (math.atan2(hyn, my) * 180 / math.pi + 360) % 360;
}

class KibleEkrani extends StatefulWidget {
  const KibleEkrani({super.key});

  @override
  State<KibleEkrani> createState() => _KibleEkraniState();
}

class _KibleEkraniState extends State<KibleEkrani> {
  StreamSubscription? _a, _m;
  List<double>? _acc, _mag;
  double? _yon, _kible;
  int? _km;
  String? _hata;
  bool _hizali = false;

  @override
  void initState() {
    super.initState();
    _konum();
    if (ios) {
      // iPhone'da sistemin kalibre ettiği yön daha doğru.
      _m = Cihaz.pusula().listen(_yonGeldi,
          onError: (_) => setState(() => _hata = 'Bu telefonda pusula sensörü yok.'));
      return;
    }
    _a = accelerometerEventStream().listen((e) {
      _acc = [e.x, e.y, e.z];
      _hesapla();
    }, onError: (_) => setState(() => _hata = 'Bu telefonda ivme sensörü yok.'));
    _m = magnetometerEventStream().listen((e) {
      _mag = [e.x, e.y, e.z];
      _hesapla();
    }, onError: (_) => setState(() => _hata = 'Bu telefonda pusula sensörü yok.'));
  }

  Future<void> _konum() async {
    try {
      final pos = await KonumServisi(DiyanetApi()).konumAl();
      if (pos == null) {
        setState(() => _hata = 'Kıble yönü için konum izni ve GPS gerekli.');
        return;
      }
      setState(() {
        _kible = kibleAcisi(pos.latitude, pos.longitude);
        _km = (mesafe(pos.latitude, pos.longitude, kabeEnlem, kabeBoylam) / 1000).round();
      });
    } catch (e) {
      setState(() => _hata = 'Konum alınamadı: $e');
    }
  }

  void _hesapla() {
    if (_acc == null || _mag == null) return;
    final y = pusulaYonu(_acc!, _mag!);
    if (y != null) _yonGeldi(y);
  }

  void _yonGeldi(double y) {
    // Titremeyi azaltmak için yumuşatma (açı farkı -180..180 aralığında).
    final once = _yon ?? y;
    final fark = ((y - once + 540) % 360) - 180;
    final yeni = (once + fark * 0.15 + 360) % 360;
    final hizali = _kible != null && (((_kible! - yeni + 540) % 360) - 180).abs() < 4;
    if (hizali && !_hizali) HapticFeedback.mediumImpact();
    setState(() {
      _yon = yeni;
      _hizali = hizali;
    });
  }

  @override
  void dispose() {
    _a?.cancel();
    _m?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final ana = Theme.of(context).colorScheme.primary;
    final km = _km;
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
          const SayfaBasligi('Kıble', geri: false),
          const SizedBox(height: 12),
          if (_hata != null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(_hata!, textAlign: TextAlign.center, style: TextStyle(color: r.yazi)),
            )
          else if (_kible == null)
            const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator()))
          else ...[
            Text('${_kible!.round()}°',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 44, height: 1, fontWeight: FontWeight.w800, color: ana)),
            const SizedBox(height: 4),
            Text(
              '${yonAdi(_kible!)}${km == null ? '' : ' · Kâbe\'ye ${_binlik(km)} km'}',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: r.soluk),
            ),
            const SizedBox(height: 20),
            Center(
              child: SizedBox.square(
                dimension: 300,
                child: _yon == null
                    ? const Center(child: CircularProgressIndicator())
                    : Transform.rotate(
                        angle: -_yon! * math.pi / 180,
                        child: CustomPaint(painter: _Kadran(_kible!, r, ana)),
                      ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: _hizali ? ana : r.acikYesil,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(children: [
                Icon(_hizali ? Icons.check_circle : Icons.check, color: _hizali ? r.anaUstu : ana, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _hizali
                        ? 'Kıble yönündesiniz.'
                        : 'Telefonu düz tutun. Ok Kâbe simgesini gösterdiğinde titreşir.',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _hizali ? r.anaUstu : (Theme.of(context).brightness == Brightness.dark ? r.yazi : ana)),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 20),
            Text(
              'Pusula yanlış gösteriyorsa telefonu havada 8 çizerek kalibre edin. Metal eşyalardan uzak durun.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, height: 1.5, color: r.soluk),
            ),
          ],
        ]),
      ),
    );
  }
}

String _binlik(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

/// Açının ana/ara yön adı.
String yonAdi(double aci) {
  const adlar = ['Kuzey', 'Kuzeydoğu', 'Doğu', 'Güneydoğu', 'Güney', 'Güneybatı', 'Batı', 'Kuzeybatı'];
  return adlar[((aci % 360) / 45).round() % 8];
}

/// Tasarımdaki pusula: beyaz kadran, K/D/G/B, yeşil ok ve ucunda Kâbe simgesi.
class _Kadran extends CustomPainter {
  _Kadran(this.kible, this.r, this.ana);
  final double kible;
  final Renk r;
  final Color ana;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 300; // tasarım 300 birim
    final c = size.center(Offset.zero);
    canvas.drawCircle(c, 140 * s, Paint()..color = r.kart);
    canvas.drawCircle(c, 140 * s, Paint()..color = r.cizgi..style = PaintingStyle.stroke..strokeWidth = 2 * s);
    canvas.drawCircle(c, 112 * s, Paint()..color = r.segment..style = PaintingStyle.stroke..strokeWidth = 1.5 * s);
    final cizgi = Paint()
      ..color = const Color(0xFFB9B1A2)
      ..strokeWidth = 2 * s
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2;
      final y = Offset(math.sin(a), -math.cos(a));
      canvas.drawLine(c + y * 136 * s, c + y * 122 * s, cizgi);
    }
    void harf(String h, int i, Color renk, FontWeight w) {
      final a = i * math.pi / 2;
      final tp = TextPainter(
        text: TextSpan(text: h, style: TextStyle(fontFamily: 'Manrope', color: renk, fontWeight: w, fontSize: 16 * s)),
        textDirection: TextDirection.ltr,
      )..layout();
      final p = c + Offset(math.sin(a), -math.cos(a)) * 106 * s;
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(a);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    harf('K', 0, r.yazi, FontWeight.w800);
    harf('D', 1, r.soluk, FontWeight.w700);
    harf('G', 2, r.soluk, FontWeight.w700);
    harf('B', 3, r.soluk, FontWeight.w700);

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(kible * math.pi / 180);
    canvas.scale(s);
    // Ok (merkez 0,0; tasarımdaki 150,150).
    final ok = Path()
      ..moveTo(0, -104)
      ..lineTo(13, 0)
      ..lineTo(0, 12)
      ..lineTo(-13, 0)
      ..close();
    canvas.drawPath(ok, Paint()..color = ana);
    // Kâbe: siyah kare, altın kuşak.
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-12, -130, 24, 24), const Radius.circular(4)),
        Paint()..color = const Color(0xFF1B2421));
    canvas.drawRect(const Rect.fromLTWH(-12, -123, 24, 4), Paint()..color = const Color(0xFFE8B25C));
    canvas.restore();
    canvas.drawCircle(c, 8 * s, Paint()..color = r.yazi);
  }

  @override
  bool shouldRepaint(_Kadran o) => o.kible != kible || o.r != r;
}
