import 'package:flutter/material.dart';
import 'package:real_beauty_ai/core/theme/colors.dart';

abstract final class AnalysisColors {
  static const canvas = AppColors.card;
  static const ink = AppColors.text;
  static const muted = Color(0xFF615A78);
  static const border = Color(0xFFE0DCF0);
  static const surface = Color(0xFFFAF9FE);
  static const accent = AppColors.primary;
  static const accentSoft = Color(0xFFF5F2FC);
  static const success = accent;
  static const warning = Color(0xFF895319);
  static const danger = Color(0xFFA73A39);
}

abstract final class AnalysisImages {
  static const face = 'assets/analysis/face-guide.jpg';
  static const product = 'assets/analysis/product-guide.jpg';
}
