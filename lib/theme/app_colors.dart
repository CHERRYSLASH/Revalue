import 'package:flutter/material.dart';

abstract final class AppColors {
  // Surfaces, darkest to lightest.
  static const background = Color(0xFF0A0A0A);
  static const surface = Color(0xFF121212);
  static const surfaceHigh = Color(0xFF1E1E1E);

  static const border = Colors.white10;

  /// Decoration only: too low contrast for text or meaningful icons.
  static const faint = Colors.white24;

  /// Behind labels that sit on top of photos.
  static const scrim = Color(0x99000000);

  static const primary = Colors.white;
  static const onPrimary = Colors.black;

  static const textPrimary = Colors.white;
  static const textSecondary = Color(0xFF9E9E9E);

  static const error = Color(0xFFFF5252);
  static const success = Color(0xFF4CAF50);

  /// Text on top of [error] or [success].
  static const onStatus = Colors.black;
}
