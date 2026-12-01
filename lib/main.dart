import 'package:material_ui/material_ui.dart';

import 'screens/kabuk.dart';
import 'screens/ilk_kurulum.dart';
import 'services/bildirimler.dart';
import 'services/senkron.dart';
import 'services/store.dart';
import 'ui/tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await Store.open();
  temaModu.value = temaModuCoz(store.tema);
  await Bildirimler.init();
  if (store.onboarded) await Senkron.arkaPlanGoreviniKur();
  runApp(NamazVaktiApp(store: store));
}

class NamazVaktiApp extends StatefulWidget {
  const NamazVaktiApp({super.key, required this.store});
  final Store store;

  @override
  State<NamazVaktiApp> createState() => _NamazVaktiAppState();
}

class _NamazVaktiAppState extends State<NamazVaktiApp> {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: temaModu,
      builder: (context, mod, _) => MaterialApp(
        title: 'Mihrabım',
        debugShowCheckedModeBanner: false,
        theme: tema(Brightness.light),
        darkTheme: tema(Brightness.dark),
        themeMode: mod,
        home: widget.store.onboarded
            ? Kabuk(store: widget.store)
            : IlkKurulum(store: widget.store, bitti: () => setState(() {})),
      ),
    );
  }
}
