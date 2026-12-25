import 'package:flutter/material.dart';

class BeeColors {
  static const Color navy = Color(0xFF142B3B);
  static const Color navyLight = Color(0xFF1E3F56);
  static const Color navyDark = Color(0xFF0D1E2A);

  static const Color honey = Color(0xFFF5B942);
  static const Color honeyLight = Color(0xFFF8CB6E);
  static const Color honeyDark = Color(0xFFD99C24);
  static const Color honeySoft = Color(0xFFFFF8E6);

  static const Color lightGrey = Color(0xFFEAF0F3);
  static const Color surface = Color(0xFFF4F7F9);
  static const Color border = Color(0xFFDCE5EA);
  static const Color white = Color(0xFFFFFFFF);

  static const Color textPrimary = Color(0xFF142B3B);
  static const Color textSecondary = Color(0xFF526575);
  static const Color textMuted = Color(0xFF7B8E9D);

  static const Color emerald = Color(0xFF047857);
  static const Color emeraldSoft = Color(0xFFECFDF5);
  static const Color rose = Color(0xFFBE123C);
  static const Color roseSoft = Color(0xFFFFF1F2);
  static const Color amber = Color(0xFFB45309);
  static const Color amberSoft = Color(0xFFFFFBEB);
  static const Color sky = Color(0xFF0369A1);
  static const Color skySoft = Color(0xFFF0F9FF);
}

class BeeTypography {
  static const String headingFont = 'Saira';
  static const String bodyFont = 'Lexend';

  static TextStyle heading({
    double size = 20,
    FontWeight weight = FontWeight.w800,
    Color color = BeeColors.navy,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: headingFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle body({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = BeeColors.textPrimary,
    double? height,
  }) {
    return TextStyle(
      fontFamily: bodyFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }
}

class Bee2BixTheme {
  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    fontFamily: BeeTypography.bodyFont,
    scaffoldBackgroundColor: BeeColors.surface,
    colorScheme: ColorScheme.fromSeed(
      seedColor: BeeColors.navy,
      primary: BeeColors.navy,
      onPrimary: Colors.white,
      secondary: BeeColors.honey,
      onSecondary: BeeColors.navyDark,
      surface: BeeColors.white,
      onSurface: BeeColors.textPrimary,
      error: BeeColors.rose,
      onError: Colors.white,
    ),
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        fontFamily: BeeTypography.headingFont,
        fontWeight: FontWeight.w800,
        color: BeeColors.navy,
      ),
      displayMedium: TextStyle(
        fontFamily: BeeTypography.headingFont,
        fontWeight: FontWeight.w800,
        color: BeeColors.navy,
      ),
      headlineLarge: TextStyle(
        fontFamily: BeeTypography.headingFont,
        fontWeight: FontWeight.w800,
        color: BeeColors.navy,
      ),
      headlineMedium: TextStyle(
        fontFamily: BeeTypography.headingFont,
        fontWeight: FontWeight.w700,
        color: BeeColors.navy,
      ),
      headlineSmall: TextStyle(
        fontFamily: BeeTypography.headingFont,
        fontWeight: FontWeight.w700,
        color: BeeColors.navy,
      ),
      titleLarge: TextStyle(
        fontFamily: BeeTypography.headingFont,
        fontWeight: FontWeight.w700,
        color: BeeColors.navy,
      ),
      titleMedium: TextStyle(
        fontFamily: BeeTypography.bodyFont,
        fontWeight: FontWeight.w600,
        color: BeeColors.navy,
      ),
      bodyLarge: TextStyle(
        fontFamily: BeeTypography.bodyFont,
        color: BeeColors.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontFamily: BeeTypography.bodyFont,
        color: BeeColors.textPrimary,
      ),
      bodySmall: TextStyle(
        fontFamily: BeeTypography.bodyFont,
        color: BeeColors.textSecondary,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: BeeColors.white,
      foregroundColor: BeeColors.navy,
      elevation: 0,
      scrolledUnderElevation: 1,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: BeeTypography.headingFont,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        color: BeeColors.navy,
      ),
    ),
    cardTheme: CardThemeData(
      color: BeeColors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: BeeColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: BeeColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: const TextStyle(
        fontFamily: BeeTypography.bodyFont,
        fontSize: 13.5,
        color: BeeColors.textMuted,
      ),
      labelStyle: const TextStyle(
        fontFamily: BeeTypography.bodyFont,
        fontSize: 13,
        color: BeeColors.textSecondary,
        fontWeight: FontWeight.w500,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: BeeColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: BeeColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: BeeColors.navy, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: BeeColors.rose),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: BeeColors.navy,
        foregroundColor: BeeColors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: const TextStyle(
          fontFamily: BeeTypography.headingFont,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: BeeColors.navy,
        side: const BorderSide(color: BeeColors.border, width: 1.2),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: const TextStyle(
          fontFamily: BeeTypography.headingFont,
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: BeeColors.navy,
      contentTextStyle: const TextStyle(
        fontFamily: BeeTypography.bodyFont,
        color: Colors.white,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: BeeColors.lightGrey,
      thickness: 1,
    ),
  );
}
