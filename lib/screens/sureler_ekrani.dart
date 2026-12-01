import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../ui/parcalar.dart';
import '../ui/tema.dart';

/// Sık okunan sureler: Arapça metin ve Diyanet meali (assets/sureler.json).
Future<Map<String, dynamic>> _yukle() async =>
    jsonDecode(await rootBundle.loadString('assets/sureler.json')) as Map<String, dynamic>;

class SurelerEkrani extends StatelessWidget {
  const SurelerEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder(
          future: _yukle(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final sureler = snap.data!['sureler'] as List;
            return ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 24), children: [
              const SayfaBasligi('Sureler'),
              const SizedBox(height: 8),
              Kutu(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(children: [
                  for (final su in sureler)
                    ListTile(
                      title: Text(su['ad'], style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: r.yazi)),
                      subtitle: Text(
                        [if (su['not'] != null) su['not'], '${(su['ayetler'] as List).length} âyet'].join(' · '),
                        style: TextStyle(fontSize: 13, color: r.soluk),
                      ),
                      trailing: Icon(Icons.chevron_right, color: r.soluk),
                      onTap: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => SureEkrani(sure: su as Map<String, dynamic>))),
                    ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                child: Text(snap.data!['_kaynak'], style: TextStyle(fontSize: 12, height: 1.4, color: r.soluk)),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

class SureEkrani extends StatelessWidget {
  const SureEkrani({super.key, required this.sure});
  final Map<String, dynamic> sure;

  static const _arapca = TextStyle(fontFamily: 'AmiriQuran', fontSize: 26, height: 2.1);

  /// Arapça rakamlarla âyet numarası.
  static String _no(int n) => n.toString().split('').map((c) => '٠١٢٣٤٥٦٧٨٩'[int.parse(c)]).join();

  @override
  Widget build(BuildContext context) {
    final r = context.renk;
    final ayetler = sure['ayetler'] as List;
    // Bölüm (Âyetü'l-Kürsî gibi) değilse ve Fâtiha değilse besmele başta gösterilir.
    final besmele = sure['no'] != 1 && ayetler.first[0] == 1;
    final ogeler = <Widget>[];
    var grupBasi = 0;
    for (var i = 0; i < ayetler.length; i++) {
      final [no as int, metin as String, meal as String] = ayetler[i];
      ogeler.add(Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        child: Text('$metin ﴿${_no(no)}﴾',
            textDirection: TextDirection.rtl, textAlign: TextAlign.right, style: _arapca.copyWith(color: r.yazi)),
      ));
      if (meal.isNotEmpty) {
        final ilk = ayetler[grupBasi][0] as int;
        ogeler.add(Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Text('${ilk == no ? '$no' : '$ilk-$no'}. $meal',
              style: TextStyle(fontSize: 15, height: 1.45, color: r.soluk)),
        ));
        ogeler.add(Divider(color: r.segment, height: 1, indent: 16, endIndent: 16));
        grupBasi = i + 1;
      }
    }
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 24), children: [
          SayfaBasligi(sure['ad']),
          if (sure['not'] != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(sure['not'], style: TextStyle(fontSize: 13, color: r.soluk)),
            ),
          Kutu(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (besmele)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                  child: Text('بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.center,
                      style: _arapca.copyWith(color: Theme.of(context).colorScheme.primary)),
                ),
              ...ogeler,
            ]),
          ),
        ]),
      ),
    );
  }
}
