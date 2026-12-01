import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/cihaz.dart';
import '../ui/parcalar.dart';
import '../ui/tema.dart';

/// Hazır zikirler: ad ve tur hedefi (0 = hedefsiz).
const _zikirler = [
  ('Sübhânallah', 33),
  ('Elhamdülillah', 33),
  ('Allâhu ekber', 33),
  ('Serbest', 0),
];

class Zikirmatik extends StatefulWidget {
  const Zikirmatik({super.key});

  @override
  State<Zikirmatik> createState() => _ZikirmatikState();
}

class _ZikirmatikState extends State<Zikirmatik> {
  SharedPreferences? _p;
  int _secili = 0, _sayi = 0, _tur = 1, _toplam = 0;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) => setState(() {
          _p = p;
          _secili = (p.getInt('zikirSecili') ?? 0).clamp(0, _zikirler.length - 1);
          _sayi = p.getInt('zikirSayi') ?? 0;
          _tur = p.getInt('zikirTur') ?? 1;
          _toplam = p.getInt('zikirToplam') ?? 0;
        }));
    // Ses tuşları da sayar (yukarı +1, aşağı -1).
    Cihaz.sesTuslari((yon) => yon > 0 ? _say() : _geri());
  }

  @override
  void dispose() {
    Cihaz.sesTuslari(null);
    super.dispose();
  }

  void _kaydet() {
    _p?.setInt('zikirSecili', _secili);
    _p?.setInt('zikirSayi', _sayi);
    _p?.setInt('zikirTur', _tur);
    _p?.setInt('zikirToplam', _toplam);
  }

  void _say() {
    final hedef = _zikirler[_secili].$2;
    setState(() {
      _toplam++;
      if (hedef > 0 && _sayi + 1 >= hedef) {
        _sayi = 0;
        _tur++;
        HapticFeedback.heavyImpact();
      } else {
        _sayi++;
        HapticFeedback.selectionClick();
      }
    });
    _kaydet();
  }

  void _geri() {
    if (_sayi == 0) return;
    setState(() {
      _sayi--;
      _toplam--;
    });
    _kaydet();
  }

  void _sec(int i) {
    setState(() {
      _secili = i;
      _sayi = 0;
      _tur = 1;
    });
    _kaydet();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final ana = Theme.of(context).colorScheme.primary;
    final (ad, hedef) = _zikirler[_secili];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
          child: Column(children: [
            SayfaBasligi(
              'Zikirmatik',
              sag: IconButton.filled(
                tooltip: 'Sıfırla',
                style: IconButton.styleFrom(backgroundColor: r.kart, foregroundColor: r.yazi),
                icon: const Icon(Icons.restart_alt, size: 20),
                onPressed: () {
                  setState(() {
                    _sayi = 0;
                    _tur = 1;
                  });
                  _kaydet();
                },
              ),
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
              for (var i = 0; i < _zikirler.length; i++)
                Material(
                  color: i == _secili ? r.koyuDugme : r.kart,
                  shape: StadiumBorder(side: i == _secili ? BorderSide.none : BorderSide(color: r.cizgi)),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => _sec(i),
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Center(
                        widthFactor: 1,
                        child: Text(_zikirler[i].$1,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: i == _secili
                                  ? (Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1B2421) : Colors.white)
                                  : r.yazi)),
                      ),
                    ),
                  ),
                ),
            ]),
            const Spacer(),
            Text(ad, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: ana)),
            const SizedBox(height: 6),
            Text(hedef > 0 ? 'Tur $_tur · hedef $hedef' : 'Toplam $_toplam',
                style: TextStyle(fontSize: 15, color: r.soluk)),
            const SizedBox(height: 20),
            Semantics(
              button: true,
              label: 'Say',
              child: GestureDetector(
                onTap: _say,
                child: Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: r.ana,
                    border: Border.all(color: r.acikYesil, width: 10),
                  ),
                  alignment: Alignment.center,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('$_sayi',
                        style: TextStyle(
                            fontSize: 84,
                            height: 1,
                            fontWeight: FontWeight.w800,
                            color: r.anaUstu,
                            fontFeatures: const [FontFeature.tabularFigures()])),
                    const SizedBox(height: 4),
                    Text('dokunun', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: r.anaSoluk)),
                  ]),
                ),
              ),
            ),
            const Spacer(),
            Text(
              'Hedefe ulaşınca kısa titreşim.${ios ? '' : ' Ses tuşlarıyla da sayabilirsiniz.'}'
              '${hedef > 0 ? '\nBugüne kadar toplam $_toplam.' : ''}',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, height: 1.5, color: r.soluk),
            ),
          ]),
        ),
      ),
    );
  }
}
