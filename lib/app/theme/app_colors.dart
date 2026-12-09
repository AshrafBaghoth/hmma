import 'package:flutter/material.dart';

/// Official brand palette. Core identity is purple, black and white only.
abstract class AppColors {
  static const Color primary = Color(0xFF9400D3);
  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);

  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF7F5FA);

  static const Color textPrimary = Color(0xFF000000);
  static const Color textSecondary = Color(0xFF666666);

  static const Color border = Color(0xFFEAEAEA);
  static const Color error = Color(0xFFDC2626);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFF59E0B);

  static const Color primarySoft = Color(0xFFF3E6FB);
  static const Color primaryBorder = Color(0xFFE3CCF3);
}
