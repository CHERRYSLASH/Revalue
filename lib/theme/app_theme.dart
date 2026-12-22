import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_dimens.dart';
import 'app_text.dart';

final _controlShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.control));

final appTheme = ThemeData(
  fontFamily: AppText.font,
  colorScheme: const ColorScheme.dark(
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    secondary: AppColors.primary,
    onSecondary: AppColors.onPrimary,
    error: AppColors.error,
    onError: AppColors.onPrimary,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.outline,
  ),
  scaffoldBackgroundColor: AppColors.background,
  appBarTheme: AppBarTheme(
    backgroundColor: AppColors.background,
    foregroundColor: AppColors.textPrimary,
    scrolledUnderElevation: 0,
    centerTitle: false,
    toolbarHeight: 64,
    titleTextStyle: AppText.title.copyWith(color: AppColors.textPrimary),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.onPrimary,
      elevation: 0,
      minimumSize: const Size(0, AppSizes.controlHeight),
      shape: _controlShape,
      textStyle: AppText.body.copyWith(fontWeight: FontWeight.w500),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.textPrimary,
      textStyle: AppText.label.copyWith(fontWeight: FontWeight.w400),
    ),
  ),
  inputDecorationTheme: InputDecorationThemeData(
    filled: true,
    fillColor: AppColors.surface,
    hintStyle: AppText.body.copyWith(color: AppColors.textSecondary),
    prefixIconColor: AppColors.textSecondary,
    contentPadding: const EdgeInsets.all(AppSpacing.lg),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
      borderSide: const BorderSide(color: AppColors.primary, width: 2),
    ),
  ),
  popupMenuTheme: PopupMenuThemeData(
    color: AppColors.surfaceHigh,
    elevation: 0,
    shape: _controlShape,
    labelTextStyle: WidgetStatePropertyAll(AppText.body.copyWith(color: AppColors.textPrimary)),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    elevation: 0,
    backgroundColor: AppColors.surfaceHigh,
    contentTextStyle: AppText.body.copyWith(fontSize: 15, color: AppColors.textPrimary),
    shape: _controlShape,
  ),
);
