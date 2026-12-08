
import 'package:flutter/material.dart';

abstract final class AppColors {
  static const accent = Color(0xFF387ED1);
  static const buy = Color(0xFF387ED1);
  static const sell = Color(0xFFE2553F);
  static const up = Color(0xFF1E9E5A);
  static const down = Color(0xFFDF514C);
  static const text = Color(0xFF2F2F2F);
  static const muted = Color(0xFF8A8A8A);
  static const divider = Color(0xFFEDEDED);
  static const surface = Color(0xFFF7F7F7);
}

const numStyle = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);

Color changeColor(num sign) =>
    sign > 0 ? AppColors.up : (sign < 0 ? AppColors.down : AppColors.muted);

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      primary: AppColors.accent,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: Colors.white,
    splashFactory: InkRipple.splashFactory,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: AppColors.text, displayColor: AppColors.text),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.text,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: AppColors.text),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.divider, thickness: 1, space: 1),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: AppColors.accent,
      unselectedItemColor: AppColors.muted,
      type: BottomNavigationBarType.fixed,
      selectedLabelStyle: TextStyle(fontSize: 11),
      unselectedLabelStyle: TextStyle(fontSize: 11),
      elevation: 0,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(4))),
      isDense: true,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
