import 'package:flutter/material.dart';

/// Sizes and weights only. Color is inherited, or set with `copyWith`.
abstract final class AppText {
  static const font = 'Lexend';

  static const display = TextStyle(fontFamily: font, fontSize: 32, height: 1.15, letterSpacing: -1.3, fontWeight: FontWeight.w400);
  static const title = TextStyle(fontFamily: font, fontSize: 28, height: 1.2, letterSpacing: -1.2, fontWeight: FontWeight.w400);
  static const heading = TextStyle(fontFamily: font, fontSize: 18, height: 1.25, letterSpacing: 0, fontWeight: FontWeight.w500);

  // letterSpacing 0 undoes Material's default, which is too loose for this font.
  static const body = TextStyle(fontFamily: font, fontSize: 16, height: 1.4, letterSpacing: 0, fontWeight: FontWeight.w400);
  static const label = TextStyle(fontFamily: font, fontSize: 14, height: 1.3, letterSpacing: 0, fontWeight: FontWeight.w500);
  static const caption = TextStyle(fontFamily: font, fontSize: 13, height: 1.35, letterSpacing: 0, fontWeight: FontWeight.w300);
}
