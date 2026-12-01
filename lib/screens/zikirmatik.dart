import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Zikirmatik extends StatefulWidget {
  const Zikirmatik({super.key});

  @override
  State<Zikirmatik> createState() => _ZikirmatikState();
}

class _ZikirmatikState extends State<Zikirmatik> {
  SharedPreferences? _p;
  int _sayi = 0, _hedef = 33, _toplam = 0;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) => setState(() {
          _p = p;
          _sayi = p.getInt('zikirSayi') ?? 0;
          _hedef = p.getInt('zikirHedef') ?? 33;
          _toplam = p.getInt('zikirToplam') ?? 0;
        }));
  }

  void _kaydet() {
    _p?.setInt('zikirSayi', _sayi);
    _p?.setInt('zikirHedef', _hedef);
    _p?.setInt('zikirToplam', _toplam);
  }

  void _say() {
    setState(() {
      _sayi++;
      _toplam++;
    });
    if (_hedef > 0 && _sayi % _hedef == 0) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    _kaydet();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Zikirmatik'), actions: [
        IconButton(
          tooltip: 'Sıfırla',
          icon: const Icon(Icons.restart_alt),
          onPressed: () {
            setState(() => _sayi = 0);
            _kaydet();
          },
        ),
      ]),
      body: Column(children: [
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          for (final h in const [33, 99, 100, 0])
            ChoiceChip(
              label: Text(h == 0 ? 'Hedefsiz' : '$h'),
              selected: _hedef == h,
              onSelected: (_) {
                setState(() => _hedef = h);
                _kaydet();
              },
            ),
        ]),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _say,
            child: Center(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(shape: BoxShape.circle, color: cs.primaryContainer),
                alignment: Alignment.center,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('$_sayi',
                      style: t.displayLarge?.copyWith(fontWeight: FontWeight.bold)),
                  if (_hedef > 0) Text('Tur: ${_sayi ~/ _hedef} · ${_sayi % _hedef}/$_hedef'),
                ]),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text('Toplam: $_toplam · Ekranın herhangi bir yerine dokunarak sayın',
              style: t.bodySmall),
        ),
      ]),
    );
  }
}
