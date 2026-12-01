import 'package:material_ui/material_ui.dart';

import 'screens/ana_ekran.dart';
import 'screens/ilk_kurulum.dart';
import 'services/bildirimler.dart';
import 'services/senkron.dart';
import 'services/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await Store.open();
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
    ThemeData tema(Brightness b) => ThemeData(
          colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF0F766E), brightness: b),
        );
    return MaterialApp(
      title: 'Namaz Vakti',
      debugShowCheckedModeBanner: false,
      theme: tema(Brightness.light),
      darkTheme: tema(Brightness.dark),
      home: widget.store.onboarded
          ? AnaEkran(store: widget.store)
          : IlkKurulum(store: widget.store, bitti: () => setState(() {})),
    );
  }
}
