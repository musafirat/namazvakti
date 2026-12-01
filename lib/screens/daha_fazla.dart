import 'package:material_ui/material_ui.dart';

import '../services/store.dart';
import 'ayarlar_ekrani.dart';
import 'dualar_ekrani.dart';
import 'esma_ekrani.dart';
import 'hicri_takvim.dart';
import 'imsakiye.dart';
import 'zikirmatik.dart';

class DahaFazla extends StatelessWidget {
  const DahaFazla({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    void ac(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    return Scaffold(
      appBar: AppBar(title: const Text('Daha fazla')),
      body: ListView(children: [
        ListTile(
          leading: const Icon(Icons.table_chart_outlined),
          title: const Text('İmsakiye'),
          onTap: () => ac(Imsakiye(store: store)),
        ),
        ListTile(
          leading: const Icon(Icons.calendar_month_outlined),
          title: const Text('Hicri takvim ve dini günler'),
          onTap: () => ac(HicriTakvim(store: store)),
        ),
        ListTile(
          leading: const Icon(Icons.touch_app_outlined),
          title: const Text('Zikirmatik'),
          onTap: () => ac(const Zikirmatik()),
        ),
        ListTile(
          leading: const Icon(Icons.repeat),
          title: const Text('Namaz sonrası tesbihat'),
          onTap: () => ac(const TesbihatEkrani()),
        ),
        ListTile(
          leading: const Icon(Icons.menu_book_outlined),
          title: const Text('Dualar'),
          onTap: () => ac(const DualarEkrani()),
        ),
        ListTile(
          leading: const Icon(Icons.auto_awesome_outlined),
          title: const Text("Esmaü'l-Hüsna"),
          onTap: () => ac(const EsmaEkrani()),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.settings_outlined),
          title: const Text('Ayarlar'),
          onTap: () => ac(AyarlarEkrani(store: store)),
        ),
      ]),
    );
  }
}
