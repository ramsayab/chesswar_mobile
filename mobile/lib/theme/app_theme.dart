import 'package:flutter/material.dart';

class AppColors {
  static const Color ink = Color(0xFF294538);
  static const Color inkDark = Color(0xFF182B23);
  static const Color muted = Color(0xFF77776A);
  static const Color line = Color(0xFFE0D5C0);
  static const Color pale = Color(0xFFF2EBDD);
  static const Color cardBg = Color(0xFFFBF6EA);
  static const Color coral = Color(0xFFD65F3D);
  static const Color lime = Color(0xFFD0DE83);
  static const Color gold = Color(0xFFD1AE55);
  static const Color goldLight = Color(0xFFF2E5C5);
  static const Color goldDark = Color(0xFF9A7530);
  static const Color danger = Color(0xFFB64235);
  static const Color white = Color(0xFFFFFBF2);
  static const Color boardLight = Color(0xFFEED8B5);
  static const Color boardDark = Color(0xFFB58A68);
  static const Color boardCoordinate = Color(0xFF8E684B);
  static const Color boardCoordinateOnDark = Color(0xFFF3DDBB);
}

ThemeData buildAppTheme() {
  const primary = AppColors.inkDark;
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: AppColors.coral,
      surface: AppColors.white,
      error: AppColors.danger,
    ),
    scaffoldBackgroundColor: AppColors.pale,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.white,
      foregroundColor: primary,
      elevation: 0,
      centerTitle: false,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.white,
      indicatorColor: AppColors.goldLight,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.line),
      ),
    ),
  );
}
