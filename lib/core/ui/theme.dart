import 'package:flutter/material.dart';

import '../branding/branding.dart';

/// The design system: one theme built from the SACCO's own colors. Material 3, large touch
/// targets (48 dp minimum), clear focus and error states, and text that follows the system font scale.
class AppTheme {
  const AppTheme._();

  static ThemeData build(Branding b, {Brightness brightness = Brightness.light}) {
    final scheme = ColorScheme.fromSeed(seedColor: b.primary, secondary: b.secondary, brightness: brightness);
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(12));
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(centerTitle: false, backgroundColor: scheme.surface, foregroundColor: scheme.onSurface, elevation: 0, scrolledUnderElevation: 1),
      inputDecorationTheme: InputDecorationTheme(border: border, enabledBorder: border, focusedBorder: border.copyWith(borderSide: BorderSide(color: scheme.primary, width: 2)), errorBorder: border.copyWith(borderSide: BorderSide(color: scheme.error)), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16)),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(minimumSize: const Size(48, 48))),
      cardTheme: CardThemeData(elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: scheme.outlineVariant)), margin: EdgeInsets.zero),
      listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4), minVerticalPadding: 8),
      chipTheme: ChipThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), side: BorderSide(color: scheme.outlineVariant)),
      textTheme: Typography.material2021().black.apply(displayColor: scheme.onSurface, bodyColor: scheme.onSurface).copyWith(titleLarge: const TextStyle(fontWeight: FontWeight.w700), titleMedium: const TextStyle(fontWeight: FontWeight.w600), headlineSmall: const TextStyle(fontWeight: FontWeight.w700)),
      navigationBarTheme: NavigationBarThemeData(labelBehavior: NavigationDestinationLabelBehavior.alwaysShow, height: 72, indicatorColor: scheme.primaryContainer),
    );
  }
}

class Spacing {
  const Spacing._();
  static const double xs = 4, sm = 8, md = 16, lg = 24, xl = 32;
  static const EdgeInsets page = EdgeInsets.all(20);
}
