import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_dimens.dart';
import 'app_text.dart';

final _controlShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md));

OutlineInputBorder _inputBorder(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: color),
    );

// Button, title and snackbar styles replace Flutter's default instead of merging
// with it, so the platform font has to be added here.
final _platformText = ThemeData(brightness: Brightness.dark).textTheme.bodyMedium!;
final _buttonText = _platformText.merge(AppText.button);

final appTheme = ThemeData(
  colorScheme: const ColorScheme.dark(
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    secondary: AppColors.textSecondary,
    surface: AppColors.surface,
    error: AppColors.error,
  ),
  scaffoldBackgroundColor: AppColors.background,
  appBarTheme: AppBarTheme(
    backgroundColor: AppColors.background,
    elevation: 0,
    centerTitle: true,
    titleTextStyle: _platformText.merge(AppText.title),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.onPrimary,
      elevation: 0,
      minimumSize: const Size(0, AppSizes.controlHeight),
      shape: _controlShape,
      textStyle: _buttonText,
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, AppSizes.controlHeight),
      shape: _controlShape,
      textStyle: _buttonText,
    ),
  ),
  inputDecorationTheme: InputDecorationThemeData(
    filled: true,
    fillColor: AppColors.surfaceHigh,
    hintStyle: AppText.bodySecondary,
    prefixIconColor: AppColors.textSecondary,
    contentPadding: const EdgeInsets.all(AppSpacing.lg),
    enabledBorder: _inputBorder(AppColors.border),
    focusedBorder: _inputBorder(AppColors.textSecondary),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppColors.surfaceHigh,
    contentTextStyle: _platformText.merge(AppText.label),
    shape: _controlShape,
  ),
);
