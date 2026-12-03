import 'package:flutter/material.dart';

class FieldColors {
  const FieldColors._();

  static const Color brandForest = Color(0xFF1B4332);
  static const Color actionEmerald = Color(0xFF2D6A4F);
  static const Color lightForest = Color(0xFFE9F5EE);
  static const Color alertAmber = Color(0xFFB45309);
  static const Color lightAmber = Color(0xFFFEF3C7);
  static const Color dangerCrimson = Color(0xFF9B2226);
  static const Color lightCrimson = Color(0xFFFEE2E2);
  static const Color bgCanvas = Color(0xFFF6F7F5);
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color borderSubtle = Color(0xFFD1D5DB);
}

class FieldTheme {
  const FieldTheme._();

  static ThemeData build() {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: FieldColors.bgCanvas,
      colorScheme: ColorScheme.fromSeed(
        seedColor: FieldColors.brandForest,
        primary: FieldColors.brandForest,
        secondary: FieldColors.actionEmerald,
        error: FieldColors.dangerCrimson,
        surface: FieldColors.cardSurface,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: FieldColors.brandForest,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: FieldColors.cardSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: FieldColors.borderSubtle, width: 1.2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: FieldColors.brandForest,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: FieldColors.borderSubtle, width: 1.4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: FieldColors.borderSubtle, width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: FieldColors.brandForest, width: 2.0),
        ),
      ),
    );
  }
}
