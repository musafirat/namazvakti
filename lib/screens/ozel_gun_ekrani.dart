import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../core/schedule.dart';
import '../services/senkron.dart';
import '../services/store.dart';

/// Özel gün modu ve takibi. Veriler sadece telefonda tutulur.
class OzelGunEkrani extends StatefulWidget {
  const OzelGunEkrani({super.key, required this.store});
  final Store store;

  @override
  State<OzelGunEkrani> createState() => _OzelGunEkraniState();
}

String tarih(DateTime d) => '${iki(d.day)}.${iki(d.month)}.${d.year}';

class _OzelGunEkraniState extends State<OzelGunEkrani> {
  Store get s => widget.store;

  Future<void> _degistir() async {
    final now = DateTime.now();
    final list = s.ozelGunler;
    if (s.ozelGunAktif) {
      list[list.length - 1] = OzelGunDonemi(list.last.start, now);
    } else {
      final secilen = await showDatePicker(
        context: context,
        initialDate: now,
        firstDate: now.subtract(const Duration(days: 15)),
        lastDate: now,
        helpText: 'Başlangıç günü',
      );
      if (secilen == null) return;
      list.add(OzelGunDonemi(secilen, null));
    }
    s.ozelGunler = list;
    setState(() {});
    await Senkron.planla(s);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final list = s.ozelGunler.reversed.toList();
    final bitmis = s.ozelGunler.where((d) => d.end != null).toList();
    final ortalama = bitmis.isEmpty
        ? null
        : (bitmis.map((d) => d.gunSayisi(now)).reduce((a, b) => a + b) / bitmis.length)
            .toStringAsFixed(1);
    return Scaffold(
      appBar: AppBar(title: const Text('Özel gün')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Text(
                s.ozelGunAktif
                    ? 'Özel gün modu açık (${s.ozelGunler.last.gunSayisi(now)}. gün)'
                    : 'Özel gün modu kapalı',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                'Açıkken namaz bildirimleri susar. Ramazan\'da imsak ve iftar '
                'hatırlatmaları çalmaya devam eder.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _degistir,
                child: Text(s.ozelGunAktif ? 'Bitti' : 'Başladı'),
              ),
            ]),
          ),
        ),
        if (ortalama != null)
          ListTile(title: const Text('Ortalama süre'), trailing: Text('$ortalama gün')),
        if (list.isNotEmpty)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text('Geçmiş'),
          ),
        for (final d in list)
          ListTile(
            title: Text('${tarih(d.start)} - ${d.end == null ? 'devam ediyor' : tarih(d.end!)}'),
            trailing: Text('${d.gunSayisi(now)} gün'),
          ),
      ]),
    );
  }
}
