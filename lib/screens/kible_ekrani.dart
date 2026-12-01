import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../core/hicri.dart';
import '../services/diyanet_api.dart';
import '../services/konum_servisi.dart';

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
  String? _hata;
  bool _hizali = false;

  @override
  void initState() {
    super.initState();
    _konum();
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
      setState(() => _kible = kibleAcisi(pos.latitude, pos.longitude));
    } catch (e) {
      setState(() => _hata = 'Konum alınamadı: $e');
    }
  }

  void _hesapla() {
    if (_acc == null || _mag == null) return;
    final y = pusulaYonu(_acc!, _mag!);
    if (y == null) return;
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
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Kıble')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _hata != null
              ? Text(_hata!, textAlign: TextAlign.center)
              : _yon == null || _kible == null
                  ? const CircularProgressIndicator()
                  : Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(
                        _hizali ? 'Kıble yönündesiniz' : 'Telefonu düz tutup çevirin',
                        style: t.titleLarge?.copyWith(color: _hizali ? cs.primary : null),
                      ),
                      const SizedBox(height: 32),
                      SizedBox.square(
                        dimension: 280,
                        child: Transform.rotate(
                          angle: -_yon! * math.pi / 180,
                          child: CustomPaint(
                            painter: _Kadran(_kible!, cs, _hizali),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      Text('Kıble açısı: ${_kible!.round()}° (kuzeyden)', style: t.bodyLarge),
                      const SizedBox(height: 8),
                      Text(
                        'Doğru sonuç için telefonu metal eşyalardan uzak tutun. Yön kayıyorsa '
                        'telefonu havada 8 çizerek pusulayı kalibre edin.',
                        textAlign: TextAlign.center,
                        style: t.bodySmall,
                      ),
                    ]),
        ),
      ),
    );
  }
}

class _Kadran extends CustomPainter {
  _Kadran(this.kible, this.cs, this.hizali);
  final double kible;
  final ColorScheme cs;
  final bool hizali;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(c, r, Paint()..color = cs.surfaceContainerHighest);
    canvas.drawCircle(
        c, r, Paint()..color = cs.outline..style = PaintingStyle.stroke..strokeWidth = 2);
    for (var i = 0; i < 360; i += 15) {
      final a = i * math.pi / 180;
      final uzun = i % 90 == 0;
      final p1 = c + Offset(math.sin(a), -math.cos(a)) * r;
      final p2 = c + Offset(math.sin(a), -math.cos(a)) * (r - (uzun ? 18 : 8));
      canvas.drawLine(p1, p2, Paint()..color = cs.outline..strokeWidth = uzun ? 3 : 1);
    }
    final tp = TextPainter(
      text: TextSpan(text: 'K', style: TextStyle(color: cs.error, fontWeight: FontWeight.bold, fontSize: 18)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c + Offset(-tp.width / 2, -r + 22));

    final a = kible * math.pi / 180;
    final yon = Offset(math.sin(a), -math.cos(a));
    final renk = hizali ? cs.primary : cs.tertiary;
    canvas.drawLine(c, c + yon * (r - 30), Paint()..color = renk..strokeWidth = 6..strokeCap = StrokeCap.round);
    canvas.drawCircle(c + yon * (r - 30), 14, Paint()..color = renk);
    canvas.drawCircle(c, 6, Paint()..color = cs.onSurface);
  }

  @override
  bool shouldRepaint(_Kadran o) => o.kible != kible || o.hizali != hizali;
}
