import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Styles without a color inherit it, so they also work inside buttons.
abstract final class AppText {
  static const wordmark = TextStyle(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 4);
  static const headline = TextStyle(fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -0.5);
  static const title = TextStyle(fontSize: 18, fontWeight: FontWeight.w700);

  static const body = TextStyle(fontSize: 16);
  static const bodySecondary = TextStyle(fontSize: 16, color: AppColors.textSecondary);
  static const label = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);
  static const button = TextStyle(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 1);
  static const caption = TextStyle(fontSize: 12, color: AppColors.textSecondary);
}
