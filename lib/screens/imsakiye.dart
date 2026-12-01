import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../core/schedule.dart';
import '../services/store.dart';

class Imsakiye extends StatelessWidget {
  const Imsakiye({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final bugun = DateTime(now.year, now.month, now.day);
    final gunler = store.gunler.where((d) => !d.date.isBefore(bugun)).toList();
    final ramazan = gunler.any((d) => d.isRamazan);
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(ramazan ? 'Ramazan İmsakiyesi' : 'İmsakiye')),
      body: gunler.isEmpty
          ? const Center(child: Text('Vakit verisi yok.'))
          : SingleChildScrollView(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 14,
                  headingRowHeight: 40,
                  columns: [
                    const DataColumn(label: Text('Tarih')),
                    for (final v in Vakit.values)
                      DataColumn(label: Text(v.ad), numeric: true),
                  ],
                  rows: [
                    for (final d in gunler)
                      DataRow(
                        color: WidgetStatePropertyAll(
                            d.date == bugun ? cs.primaryContainer : null),
                        cells: [
                          DataCell(Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${iki(d.date.day)}.${iki(d.date.month)}'),
                              Text(d.hijri, style: Theme.of(context).textTheme.bodySmall),
                            ],
                          )),
                          for (final v in Vakit.values) DataCell(Text(saat(d.times[v]!))),
                        ],
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
