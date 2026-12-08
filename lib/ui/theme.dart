import 'package:material_ui/material_ui.dart';

/// Trail-radio tokens from DESIGN.md.
abstract final class HoplineColors {
  static const field = Color(0xFF1B3A2F);
  static const amber = Color(0xFFE2A10A);
  static const paper = Color(0xFFF3EFE4);
  static const ink = Color(0xFF14201B);
  static const night = Color(0xFF101612);
  static const error = Color(0xFF8C2F2F);
  static const errorOnNight = Color(0xFFF0B4B0);
}

abstract final class HoplineTheme {
  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: HoplineColors.field,
      onPrimary: HoplineColors.paper,
      secondary: HoplineColors.amber,
      onSecondary: HoplineColors.ink,
      error: dark ? HoplineColors.errorOnNight : HoplineColors.error,
      onError: dark ? HoplineColors.ink : HoplineColors.paper,
      surface: dark ? HoplineColors.night : HoplineColors.paper,
      onSurface: dark ? HoplineColors.paper : HoplineColors.ink,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      fontFamily: 'SourceSans3',
    );
    return base.copyWith(
      textTheme: base.textTheme
          .apply(
            fontFamily: 'SourceSans3',
            bodyColor: scheme.onSurface,
            displayColor: scheme.onSurface,
          )
          .copyWith(
            headlineMedium: base.textTheme.headlineMedium?.copyWith(
              fontFamily: 'Fraunces',
              fontWeight: FontWeight.w600,
            ),
            titleLarge: base.textTheme.titleLarge?.copyWith(
              fontFamily: 'Fraunces',
            ),
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: HoplineColors.field,
        foregroundColor: HoplineColors.paper,
        titleTextStyle: const TextStyle(
          fontFamily: 'Fraunces',
          fontSize: 22,
          color: HoplineColors.paper,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: HoplineColors.amber.withValues(alpha: 0.35),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontFamily: 'SourceSans3', color: scheme.onSurface),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: HoplineColors.field,
          foregroundColor: HoplineColors.paper,
          minimumSize: const Size(48, 48),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF1A2620) : const Color(0xFFE7E1D4),
      ),
    );
  }
}

ThemeMode themeModeFromName(String? name) {
  switch (name) {
    case 'light':
      return ThemeMode.light;
    case 'dark':
      return ThemeMode.dark;
    default:
      return ThemeMode.system;
  }
}

Duration hopMotion(BuildContext context, Duration duration) {
  if (MediaQuery.of(context).disableAnimations) {
    return Duration.zero;
  }
  return duration;
}
