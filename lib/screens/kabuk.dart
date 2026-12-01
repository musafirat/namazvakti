import 'package:material_ui/material_ui.dart';

import '../services/store.dart';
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.schedule), label: 'Vakitler'),
          NavigationDestination(icon: Icon(Icons.checklist), label: 'Takip'),
          NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'Kıble'),
          NavigationDestination(icon: Icon(Icons.more_horiz), label: 'Daha fazla'),
        ],
      ),
    );
  }
}
