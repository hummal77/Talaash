import 'package:flutter/material.dart';

/// "Stadium night" theme: near-black, neon-lime accent, big confident numbers.
class Brand {
  // Accent (named green for historic reasons: it is the app's main accent)
  static const green = Color(0xFFC8F31D); // neon lime
  static const onAccent = Color(0xFF0B0F14); // text/icons on lime
  static const greenDark = Color(0xFF9DC20F);
  static const greenSoft = Color(0xFF232D10); // lime tint on dark
  static const gold = Color(0xFFFFC53D);
  static const goldSoft = Color(0xFF2B2410);

  // Surfaces and text
  static const bg = Color(0xFF0B0F14);
  static const card = Color(0xFF151B23);
  static const card2 = Color(0xFF1C232D);
  static const line = Color(0xFF242C37);
  static const ink = Color(0xFFF2F5F7);
  static const ink2 = Color(0xFFC3CBD3);
  static const muted = Color(0xFF8A96A3);

  // Status
  static const good = Color(0xFFC8F31D);
  static const ok = Color(0xFFFF9F43);
  static const work = Color(0xFFFF6B5B);
  static const blue = Color(0xFF4DA3FF);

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
    surface: Brand.bg,
    onSurface: Brand.ink,
  );
  const t = TextStyle(color: Brand.ink);
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: Brand.bg,
    canvasColor: Brand.bg,
    dividerColor: Brand.line,
    appBarTheme: const AppBarTheme(
      backgroundColor: Brand.bg,
      foregroundColor: Brand.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(color: Brand.ink, fontSize: 17, fontWeight: FontWeight.w700),
    ),
    textTheme: TextTheme(
      displayLarge: t.copyWith(fontSize: 72, fontWeight: FontWeight.w800, height: 1, letterSpacing: -2),
      displaySmall: t.copyWith(fontSize: 34, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: -.8),
      headlineSmall: t.copyWith(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -.4),
      titleLarge: t.copyWith(fontSize: 20, fontWeight: FontWeight.w700),
      titleMedium: t.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
      bodyLarge: t.copyWith(fontSize: 16, height: 1.5, color: Brand.ink2),
      bodyMedium: t.copyWith(fontSize: 14, height: 1.5, color: Brand.ink2),
      bodySmall: const TextStyle(fontSize: 12.5, color: Brand.muted, height: 1.4),
      labelLarge: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Brand.green,
        foregroundColor: Brand.onAccent,
        minimumSize: const Size(64, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Brand.ink,
        backgroundColor: Brand.card,
        minimumSize: const Size(64, 56),
        side: const BorderSide(color: Brand.line, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: Brand.green)),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: Brand.card,
        foregroundColor: Brand.muted,
        selectedBackgroundColor: Brand.green,
        selectedForegroundColor: Brand.onAccent,
        side: const BorderSide(color: Brand.line),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Brand.line)),
      enabledBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Brand.line)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Brand.green, width: 2)),
    );
