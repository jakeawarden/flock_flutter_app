import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const bg = Color(0xFFF3F4EF);
  static const card = Color(0xFFFDFCF8);
  static const ink = Color(0xFF1F3D2E);
  static const muted = Color(0xFF6B7A70);
  static const accent = Color(0xFFD9734E);
  static const sage = Color(0xFFDCE8D6);
  static const sageDark = Color(0xFF5B8C6A);
  static const sand = Color(0xFFCDA675);
  static const border = Color(0xFFE4E6DD);
  static const mapLand = Color(0xFFC9D8C5);
}

/// Serif heading style (matches the "Where will you wander next?" headings).
TextStyle serif(double size, {FontWeight weight = FontWeight.w700}) {
  return GoogleFonts.fraunces(
    fontSize: size,
    fontWeight: weight,
    color: AppColors.ink,
  );
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      primary: AppColors.accent,
      surface: AppColors.card,
    ),
    scaffoldBackgroundColor: AppColors.bg,
  );

  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: AppColors.border),
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: outline,
      enabledBorder: outline,
      focusedBorder: outline.copyWith(
        borderSide: const BorderSide(color: AppColors.accent, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.card,
      indicatorColor: AppColors.sage,
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ),
  );
}
