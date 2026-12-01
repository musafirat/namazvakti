import 'package:material_ui/material_ui.dart';

import '../services/store.dart';
import '../ui/tema.dart';
import 'ana_ekran.dart';
import 'daha_fazla.dart';
import 'kible_ekrani.dart';
import 'takip_ekrani.dart';

/// Alt menülü ana iskelet.
class Kabuk extends StatefulWidget {
  const Kabuk({super.key, required this.store});
  final Store store;

  @override
  State<Kabuk> createState() => _KabukState();
}

class _KabukState extends State<Kabuk> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _i, children: [
        AnaEkran(store: widget.store),
        TakipEkrani(store: widget.store),
        // Kıble sensörleri sadece sekme açıkken çalışsın.
        _i == 2 ? const KibleEkrani() : const SizedBox(),
        DahaFazla(store: widget.store),
      ]),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: context.renk.cizgi.withValues(alpha: .6)))),
        child: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.schedule_rounded), label: 'Vakitler'),
          NavigationDestination(icon: Icon(Icons.fact_check_outlined), label: 'Takip'),
          NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'Kıble'),
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'Daha fazla'),
        ],
        ),
      ),
    );
  }
}
