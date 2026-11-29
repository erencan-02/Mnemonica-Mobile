/// Colours and theme: the web app's green (motlin.com's palette) with Material 3.
library;

import 'package:material_ui/material_ui.dart';

const brandGreen = Color(0xFF2E8555);
const brandGreenDark = Color(0xFF25C2A0);

/// Feedback colours, as in the web app (Infima's success, warning and danger).
abstract final class Tone {
  static const success = Color(0xFF00A400);
  static const warning = Color(0xFFE6A700);
  static const danger = Color(0xFFFA383E);
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: dark ? brandGreenDark : brandGreen,
    brightness: brightness,
    primary: dark ? brandGreenDark : brandGreen,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? const Color(0xFF1B1B1D) : Colors.white,
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF242526) : Colors.white,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 1,
      centerTitle: true,
      titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: scheme.onSurface),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
    ),
  );
}
