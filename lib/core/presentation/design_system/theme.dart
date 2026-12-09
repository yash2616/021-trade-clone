import 'package:flutter/material.dart';

import 'tokens.dart';

ThemeData tradeTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: ink, brightness: brightness)
      .copyWith(
        primary: dark ? const Color(0xffbeb4ff) : const Color(0xff5343d9),
        onPrimary: dark ? ink : Colors.white,
        surface: dark ? const Color(0xff10111b) : Colors.white,
        onSurface: dark ? const Color(0xfff5f5ff) : const Color(0xff171828),
        onSurfaceVariant: dark
            ? const Color(0xffb1b4cc)
            : const Color(0xff656a81),
        outlineVariant: dark
            ? const Color(0xff292b3b)
            : const Color(0xffe9eaf2),
      );
  return ThemeData(
    fontFamily: 'Inter',
    colorScheme: scheme,
    chipTheme: ChipThemeData(
      side: BorderSide.none,
      shape: const StadiumBorder(),
      selectedColor: scheme.primary,
      backgroundColor: scheme.surfaceContainerLow,
      labelStyle: WidgetStateTextStyle.resolveWith(
        (states) => TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    dialogTheme: DialogThemeData(backgroundColor: scheme.surface),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: scheme.surface),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),

    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarThemeData(
      centerTitle: false,
      backgroundColor: scheme.surface,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'Inter',
        fontSize: 26,
        letterSpacing: -1.0,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      space: 1,
      thickness: 1,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 66,
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primary.withValues(alpha: .1),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
          size: 23,
        ),
      ),
      elevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

extension Palette on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  Color get quiet => colors.brightness == Brightness.dark
      ? const Color(0xff1b1d2c)
      : const Color(0xfff5f6fb);
  Color move(int delta) => delta == 0
      ? colors.onSurfaceVariant
      : delta > 0
      ? (colors.brightness == Brightness.dark ? mint : const Color(0xff007353))
      : (colors.brightness == Brightness.dark
            ? const Color(0xffff998d)
            : const Color(0xffc2384c));
}
