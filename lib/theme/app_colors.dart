import 'package:flutter/material.dart';

/// The app is always dark. Color comes from the clothes: see `photo_tint.dart`.
abstract final class AppColors {
  static const background = Color(0xFF07090B);

  /// Inputs, the bottom bar, the toggle, chips and dialogs.
  static const surface = Color(0xFF161B20);

  /// Messages, which can appear on top of [surface].
  static const surfaceHigh = Color(0xFF2A3138);

  /// The selected tab or side of the toggle.
  static const selected = Color(0xFF454A4E);

  static const textPrimary = Colors.white;
  static const textSecondary = Color(0xFFD5DDE3);
  static const primary = Colors.white;
  static const onPrimary = Color(0xFF07090B);

  /// Placeholder icons. Too low contrast for text.
  static const outline = Color(0xFF7A858E);
  static const error = Color(0xFFFF9A8F);
  static const success = Color(0xFF8BE0B4);

  /// The dot for something that still needs an answer.
  static const waiting = Color(0xFFF2D48A);
}
