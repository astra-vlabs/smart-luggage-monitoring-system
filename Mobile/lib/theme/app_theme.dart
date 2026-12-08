// Design tokens mapped from DESIGN.md (Airbnb-style system).
// Cereal VF is unavailable, so we use Inter — the substitute named in DESIGN.md.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Color tokens from DESIGN.md `colors:`.
class AppColors {
  static const primary = Color(0xFFFF385C); // Rausch
  static const primaryActive = Color(0xFFE00B41);
  static const primaryDisabled = Color(0xFFFFD1DA);
  static const errorText = Color(0xFFC13515);

  static const ink = Color(0xFF222222);
  static const body = Color(0xFF3F3F3F);
  static const muted = Color(0xFF6A6A6A);
  static const mutedSoft = Color(0xFF929292);

  static const hairline = Color(0xFFDDDDDD);
  static const hairlineSoft = Color(0xFFEBEBEB);
  static const borderStrong = Color(0xFFC1C1C1);

  static const canvas = Color(0xFFFFFFFF);
  static const surfaceSoft = Color(0xFFF7F7F7);
  static const surfaceStrong = Color(0xFFF2F2F2);
  static const onPrimary = Color(0xFFFFFFFF);

  // Status semantics for this app (not in DESIGN.md, derived from the palette).
  static const secure = Color(0xFF1F8F4E); // green for "secure"
  static const alert = primary; // tamper uses Rausch — the brand voltage
}

/// Corner radii from DESIGN.md `rounded:`.
class AppRadius {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 14.0;
  static const lg = 20.0;
  static const xl = 32.0;
  static const full = 9999.0;
}

/// Spacing scale from DESIGN.md `spacing:` (4px base).
class AppSpacing {
  static const xxs = 2.0;
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const base = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
  static const section = 64.0;
}

/// The single shadow tier from DESIGN.md `Elevation` (card hover float).
const List<BoxShadow> kCardShadow = [
  BoxShadow(color: Color(0x05000000), blurRadius: 0, spreadRadius: 1),
  BoxShadow(color: Color(0x0A000000), offset: Offset(0, 2), blurRadius: 6),
  BoxShadow(color: Color(0x1A000000), offset: Offset(0, 4), blurRadius: 8),
];

class AppTheme {
  static ThemeData get light {
    final textTheme = GoogleFonts.interTextTheme().apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    );

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.canvas,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        surface: AppColors.canvas,
        onSurface: AppColors.ink,
      ),
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          minimumSize: const Size.fromHeight(48), // DESIGN.md button height
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  // Typography helpers from DESIGN.md `typography:` scale.
  static TextStyle displayXl(Color c) =>
      GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w700, color: c);
  static TextStyle displaySm(Color c) => GoogleFonts.inter(
      fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: -0.18, color: c);
  static TextStyle ratingDisplay(Color c) => GoogleFonts.inter(
      fontSize: 64, fontWeight: FontWeight.w700, letterSpacing: -1, color: c);
  static TextStyle titleMd(Color c) =>
      GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: c);
  static TextStyle bodyMd(Color c) =>
      GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w400, color: c);
  static TextStyle bodySm(Color c) =>
      GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w400, color: c);
  static TextStyle caption(Color c) =>
      GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: c);
  static TextStyle uppercaseTag(Color c) => GoogleFonts.inter(
      fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: c);
}
