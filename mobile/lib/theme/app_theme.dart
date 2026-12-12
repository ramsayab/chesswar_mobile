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

class HomeMetrics {
  static const double pageGutter = 22;
  static const double heroRadius = 26;
  static const double cardRadius = 20;
  static const double buttonRadius = 16;
  static const Duration entranceDuration = Duration(milliseconds: 360);
  static const Duration pressDuration = Duration(milliseconds: 180);
}

class HomeColors {
  static const Color secondaryText = Color(0xFF626357);
  static const Color ctaTop = Color(0xFFBC492D);
  static const Color ctaBottom = Color(0xFFA93F27);
}

class HomeText {
  static const TextStyle brand = TextStyle(
    color: AppColors.inkDark,
    fontSize: 16,
    fontWeight: FontWeight.w900,
    letterSpacing: 1.55,
  );
  static const TextStyle eyebrow = TextStyle(
    color: HomeColors.secondaryText,
    fontSize: 9,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.45,
  );
  static const TextStyle badge = TextStyle(
    color: AppColors.ink,
    fontSize: 8,
    fontWeight: FontWeight.w900,
    letterSpacing: 1,
  );
  static const TextStyle heroEyebrow = TextStyle(
    color: AppColors.lime,
    fontSize: 9,
    fontWeight: FontWeight.w900,
    letterSpacing: 1.35,
  );
  static const TextStyle heroHeadline = TextStyle(
    fontFamily: 'serif',
    color: AppColors.white,
    fontSize: 31,
    height: 1.08,
    fontWeight: FontWeight.w800,
    letterSpacing: -.65,
  );
  static const TextStyle heroSubtitle = TextStyle(
    color: Color(0xFFE1E6DA),
    fontSize: 13,
    height: 1.5,
    fontWeight: FontWeight.w500,
  );
  static const TextStyle cta = TextStyle(
    color: AppColors.white,
    fontSize: 12,
    fontWeight: FontWeight.w900,
    letterSpacing: 1.05,
  );
  static const TextStyle resume = TextStyle(
    color: AppColors.white,
    fontSize: 11,
    fontWeight: FontWeight.w800,
    letterSpacing: .8,
  );
  static const TextStyle sectionTitle = TextStyle(
    color: AppColors.inkDark,
    fontSize: 10,
    fontWeight: FontWeight.w900,
    letterSpacing: 1.15,
  );
  static const TextStyle sectionDetail = TextStyle(
    color: HomeColors.secondaryText,
    fontSize: 9,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle menuTitle = TextStyle(
    color: AppColors.inkDark,
    fontSize: 13,
    fontWeight: FontWeight.w800,
    letterSpacing: -.1,
  );
  static const TextStyle menuTitleLight = TextStyle(
    color: AppColors.white,
    fontSize: 13,
    fontWeight: FontWeight.w800,
    letterSpacing: -.1,
  );
  static const TextStyle menuDetail = TextStyle(
    color: HomeColors.secondaryText,
    fontSize: 10,
    height: 1.4,
    fontWeight: FontWeight.w500,
  );
  static const TextStyle menuDetailLight = TextStyle(
    color: Color(0xFFD7DED2),
    fontSize: 10,
    height: 1.4,
    fontWeight: FontWeight.w500,
  );
  static const TextStyle progressTitle = TextStyle(
    color: AppColors.inkDark,
    fontSize: 13,
    fontWeight: FontWeight.w800,
  );
  static const TextStyle progressDetail = TextStyle(
    color: HomeColors.secondaryText,
    fontSize: 10,
    height: 1.35,
    fontWeight: FontWeight.w500,
  );
  static const TextStyle statValue = TextStyle(
    color: AppColors.inkDark,
    fontSize: 18,
    fontWeight: FontWeight.w900,
    letterSpacing: -.25,
  );
  static const TextStyle statLabel = TextStyle(
    color: HomeColors.secondaryText,
    fontSize: 8,
    fontWeight: FontWeight.w800,
    letterSpacing: .65,
  );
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
    navigationBarTheme: NavigationBarThemeData(
      height: 78,
      backgroundColor: AppColors.white,
      indicatorColor: AppColors.goldLight,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          color: selected ? AppColors.inkDark : HomeColors.secondaryText,
          fontSize: 10,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          letterSpacing: .2,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? AppColors.inkDark : HomeColors.secondaryText,
          size: selected ? 22 : 20,
        );
      }),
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
