import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

Future<Map<String, dynamic>> _yukle() async =>
    jsonDecode(await rootBundle.loadString('assets/dualar.json')) as Map<String, dynamic>;

class DualarEkrani extends StatelessWidget {
  const DualarEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Namaz duaları')),
      body: FutureBuilder(
        future: _yukle(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final list = snap.data!['dualar'] as List;
          return ListView(padding: const EdgeInsets.all(12), children: [
            for (final d in list)
              Card(
                child: ExpansionTile(
                  title: Text(d['ad'], style: t.titleMedium),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d['okunus'], style: t.bodyLarge),
                    const SizedBox(height: 12),
                    Text('Anlamı', style: t.labelLarge),
                    const SizedBox(height: 4),
                    Text(d['anlam']),
                  ],
                ),
              ),
          ]);
        },
      ),
    );
  }
}

/// Namaz sonrası tesbihat: adım adım, sayılı adımlarda dokunarak sayar.
class TesbihatEkrani extends StatefulWidget {
  const TesbihatEkrani({super.key});

  @override
  State<TesbihatEkrani> createState() => _TesbihatEkraniState();
}

class _TesbihatEkraniState extends State<TesbihatEkrani> {
  List? _adimlar;
  int _adim = 0, _sayi = 0;

  @override
  void initState() {
    super.initState();
    _yukle().then((j) => setState(() => _adimlar = j['tesbihat'] as List));
  }

  void _dokun() {
    final a = _adimlar!;
    if (_adim >= a.length) return;
    final hedef = a[_adim]['sayi'] as int;
    setState(() {
      _sayi++;
      if (_sayi >= hedef) {
        _adim++;
        _sayi = 0;
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final a = _adimlar;
    return Scaffold(
      appBar: AppBar(title: const Text('Tesbihat'), actions: [
        IconButton(
          tooltip: 'Baştan başla',
          icon: const Icon(Icons.restart_alt),
          onPressed: () => setState(() {
            _adim = 0;
            _sayi = 0;
          }),
        ),
      ]),
      body: a == null
          ? const Center(child: CircularProgressIndicator())
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _dokun,
              child: Column(children: [
                LinearProgressIndicator(value: _adim / a.length),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: _adim >= a.length
                          ? Text('Tesbihat tamamlandı. Allah kabul etsin.',
                              textAlign: TextAlign.center, style: t.headlineSmall)
                          : Column(mainAxisSize: MainAxisSize.min, children: [
                              Text(a[_adim]['ad'], style: t.titleLarge?.copyWith(color: cs.primary)),
                              const SizedBox(height: 16),
                              Text(a[_adim]['okunus'],
                                  textAlign: TextAlign.center, style: t.headlineSmall),
                              const SizedBox(height: 24),
                              if ((a[_adim]['sayi'] as int) > 1)
                                Text('$_sayi / ${a[_adim]['sayi']}',
                                    style: t.displayMedium?.copyWith(fontWeight: FontWeight.bold)),
                            ]),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _adim >= a.length ? '' : 'Saymak ya da sonraki adıma geçmek için ekrana dokunun',
                    style: t.bodySmall,
                  ),
                ),
              ]),
            ),
    );
  }
}
