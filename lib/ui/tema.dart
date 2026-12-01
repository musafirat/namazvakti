import 'package:material_ui/material_ui.dart';

/// Tasarımdaki renkler. Açık ve koyu tema için iki takım.
@immutable
class Renk extends ThemeExtension<Renk> {
  const Renk({
    required this.zemin,
    required this.kart,
    required this.yazi,
    required this.soluk,
    required this.cizgi,
    required this.ana,
    required this.anaUstu,
    required this.anaSoluk,
    required this.acikYesil,
    required this.amber,
    required this.krem,
    required this.kremYazi,
    required this.kremBaslik,
    required this.gul,
    required this.gulZemin,
    required this.koyuDugme,
    required this.segment,
    required this.gecmis,
  });

  final Color zemin, kart, yazi, soluk, cizgi;
  final Color ana, anaUstu, anaSoluk, acikYesil, amber;
  final Color krem, kremYazi, kremBaslik, gul, gulZemin, koyuDugme, segment, gecmis;

  static const acik = Renk(
    zemin: Color(0xFFF5F2EC),
    kart: Color(0xFFFFFFFF),
    yazi: Color(0xFF1B2421),
    soluk: Color(0xFF5B6661),
    cizgi: Color(0xFFD9D3C7),
    ana: Color(0xFF12544F),
    anaUstu: Color(0xFFFFFFFF),
    anaSoluk: Color(0xFFCFE3E0),
    acikYesil: Color(0xFFE3EEEC),
    amber: Color(0xFFE8B25C),
    krem: Color(0xFFFBF4E8),
    kremYazi: Color(0xFF2A2620),
    kremBaslik: Color(0xFF8A5410),
    gul: Color(0xFF8E3452),
    gulZemin: Color(0xFFF6E9EE),
    koyuDugme: Color(0xFF1B2421),
    segment: Color(0xFFEAE5DB),
    gecmis: Color(0xFF6E7873),
  );

  static const koyu = Renk(
    zemin: Color(0xFF141A19),
    kart: Color(0xFF1F2826),
    yazi: Color(0xFFF1EEE8),
    soluk: Color(0xFFAEB9B5),
    cizgi: Color(0xFF3A4643),
    ana: Color(0xFF12544F),
    anaUstu: Color(0xFFFFFFFF),
    anaSoluk: Color(0xFFCFE3E0),
    acikYesil: Color(0xFF1E3B38),
    amber: Color(0xFFE8B25C),
    krem: Color(0xFF2A2620),
    kremYazi: Color(0xFFF1E9DA),
    kremBaslik: Color(0xFFE8B25C),
    gul: Color(0xFFE59BB4),
    gulZemin: Color(0xFF3A2430),
    koyuDugme: Color(0xFFE8B25C),
    segment: Color(0xFF26302E),
    gecmis: Color(0xFF8A9590),
  );

  @override
  Renk copyWith() => this;

  @override
  Renk lerp(Renk? other, double t) => t < 0.5 ? this : (other ?? this);
}

extension RenkErisim on BuildContext {
  Renk get renk => Theme.of(this).extension<Renk>()!;
}

ThemeData tema(Brightness b) {
  final r = b == Brightness.dark ? Renk.koyu : Renk.acik;
  final base = ThemeData(
    brightness: b,
    fontFamily: 'Manrope',
    colorScheme: ColorScheme.fromSeed(
      seedColor: r.ana,
      brightness: b,
      primary: b == Brightness.dark ? const Color(0xFF7CC2B8) : r.ana,
      surface: r.zemin,
    ),
    scaffoldBackgroundColor: r.zemin,
    extensions: [r],
  );
  return base.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: r.zemin,
      foregroundColor: r.yazi,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
          fontFamily: 'Manrope', fontSize: 22, fontWeight: FontWeight.w800, color: r.yazi),
    ),
    cardTheme: CardThemeData(
      color: r.kart,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: r.ana,
        foregroundColor: r.anaUstu,
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontFamily: 'Manrope', fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: r.ana,
        side: BorderSide(color: b == Brightness.dark ? r.soluk : r.ana),
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontFamily: 'Manrope', fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    dividerTheme: DividerThemeData(color: r.cizgi, space: 1),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? r.anaUstu : null),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? r.ana : null),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: r.kart,
      indicatorColor: Colors.transparent,
      height: 72,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontFamily: 'Manrope',
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
            color: s.contains(WidgetState.selected) ? (b == Brightness.dark ? r.amber : r.ana) : r.soluk,
          )),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? (b == Brightness.dark ? r.amber : r.ana) : r.soluk,
          )),
    ),
  );
}

/// Seçili tema; ayarlardan değişince uygulama hemen yenilenir.
final temaModu = ValueNotifier<ThemeMode>(ThemeMode.system);

ThemeMode temaModuCoz(String? s) => switch (s) {
      'acik' => ThemeMode.light,
      'koyu' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
