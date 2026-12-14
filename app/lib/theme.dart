import 'package:flutter/material.dart';

/// "Premium night" theme: deep navy, frosted-glass cards, mint-to-gold accents.
class Brand {
  // Accents
  static const green = Color(0xFF2EE59D); // mint (main accent)
  static const gold = Color(0xFFFFC53D);
  static const onAccent = Color(0xFF04140D); // text/icons on mint or gold
  static const greenDark = Color(0xFF1BB07A);
  static const greenSoft = Color(0x262EE59D); // mint tint
  static const goldSoft = Color(0x26FFC53D); // gold tint
  static const accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [green, Color(0xFF9BEA6A), gold],
  );

  // Surfaces
  static const bg = Color(0xFF080C16);
  static const surface = Color(0xFF111A2B); // solid: sheets, dialogs, menus
  static const card = Color(0xFF0F1626); // calm solid card
  static const card2 = Color(0xFF18233A); // solid raised (snackbars, chips)
  static const line = Color(0xFF1C2638); // hairline

  // Text
  static const ink = Color(0xFFF4F7FB);
  static const ink2 = Color(0xFFB8C2D3);
  static const muted = Color(0xFF7C8699);

  // Status
  static const good = Color(0xFF2EE59D);
  static const ok = Color(0xFFFFB547);
  static const work = Color(0xFFFF6B6B);
  static const blue = Color(0xFF6EA8FF);

  static Color forStatus(String s) => switch (s) {
        'good' => good,
        'ok' => ok,
        'work' => work,
        _ => muted,
      };

  static Color forScore(num? s) {
    if (s == null) return muted;
    if (s >= 85) return gold;
    if (s >= 70) return green;
    if (s >= 55) return blue;
    return muted;
  }

  static String tierFor(num? s) {
    if (s == null) return 'Not scored';
    if (s >= 85) return 'Exceptional';
    if (s >= 70) return 'High potential';
    if (s >= 55) return 'Promising';
    return 'Developing';
  }
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.green,
    brightness: Brightness.dark,
    primary: Brand.green,
    onPrimary: Brand.onAccent,
    secondary: Brand.gold,
    surface: Brand.surface,
    onSurface: Brand.ink,
  );
  const t = TextStyle(color: Brand.ink, fontFamily: 'Outfit');
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: 'Outfit',
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent, // the glow background shows through
    canvasColor: Brand.surface,
    dividerColor: Brand.line,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: Brand.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(color: Brand.ink, fontSize: 17, fontWeight: FontWeight.w600, fontFamily: 'Outfit'),
    ),
    textTheme: TextTheme(
      displayLarge: t.copyWith(fontSize: 72, fontWeight: FontWeight.w700, height: 1, letterSpacing: -2),
      displaySmall: t.copyWith(fontSize: 34, fontWeight: FontWeight.w600, height: 1.12, letterSpacing: -.8),
      headlineSmall: t.copyWith(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -.6),
      titleLarge: t.copyWith(fontSize: 21, fontWeight: FontWeight.w600, letterSpacing: -.2),
      titleMedium: t.copyWith(fontSize: 16.5, fontWeight: FontWeight.w600),
      bodyLarge: t.copyWith(fontSize: 16, height: 1.5, color: Brand.ink2),
      bodyMedium: t.copyWith(fontSize: 14.5, height: 1.5, color: Brand.ink2),
      bodySmall: t.copyWith(fontSize: 13, color: Brand.muted, height: 1.4),
      labelLarge: t.copyWith(fontSize: 15.5, fontWeight: FontWeight.w600),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Brand.green,
        foregroundColor: Brand.onAccent,
        minimumSize: const Size(64, 58),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        textStyle: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, fontFamily: 'Outfit'),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Brand.ink,
        backgroundColor: Brand.card,
        minimumSize: const Size(64, 58),
        side: const BorderSide(color: Brand.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, fontFamily: 'Outfit'),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
            foregroundColor: Brand.green,
            textStyle: const TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Outfit'))),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: Brand.card,
        foregroundColor: Brand.muted,
        selectedBackgroundColor: Brand.green,
        selectedForegroundColor: Brand.onAccent,
        side: const BorderSide(color: Brand.line),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontFamily: 'Outfit'),
      ),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: Brand.card,
      selectedColor: Brand.greenSoft,
      side: BorderSide(color: Brand.line),
      labelStyle: TextStyle(color: Brand.ink, fontFamily: 'Outfit', fontWeight: FontWeight.w500),
    ),
    sliderTheme: const SliderThemeData(activeTrackColor: Brand.green, thumbColor: Brand.green, inactiveTrackColor: Brand.line),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: Brand.green),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

InputDecoration field(String label, {IconData? icon, String? hint}) => InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: Brand.muted),
      prefixIcon: icon == null ? null : Icon(icon, color: Brand.muted),
      filled: true,
      fillColor: Brand.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Brand.line)),
      enabledBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Brand.line)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Brand.green, width: 1.6)),
    );
