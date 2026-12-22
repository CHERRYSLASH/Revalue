import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:revalue/features/auth/blocs/auth_bloc.dart';
import 'package:revalue/features/auth/presentation/login_screen.dart';
import 'package:revalue/theme/app_colors.dart';
import 'package:revalue/theme/app_dimens.dart';
import 'package:revalue/theme/app_theme.dart';
import 'package:revalue/theme/app_widgets.dart';

double _contrast(Color text, Color background) {
  final a = text.computeLuminance() + 0.05;
  final b = background.computeLuminance() + 0.05;
  return a > b ? a / b : b / a;
}

void main() {
  testWidgets('login uses the shared fields and button', (tester) async {
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => AuthBloc(),
        child: MaterialApp(theme: appTheme, home: const LoginScreen()),
      ),
    );

    expect(find.widgetWithText(AppTextField, 'Email'), findsOneWidget);
    expect(find.widgetWithText(AppTextField, 'Password'), findsOneWidget);
    expect(tester.getSize(find.byType(ElevatedButton)).height, AppSizes.controlHeight);
  });

  testWidgets('messages are readable with and without a status', (tester) async {
    for (final status in [null, AppColors.error, AppColors.success]) {
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: appTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAppMessage(context, 'Hello', status: status),
                child: const Text('show'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('show'));
      await tester.pumpAndSettle();

      final text = tester.widget<RichText>(
        find.descendant(of: find.text('Hello'), matching: find.byType(RichText)),
      );
      final background = tester.widget<Material>(
        find.descendant(of: find.byType(SnackBar), matching: find.byType(Material)).first,
      );
      expect(background.color, status ?? AppColors.surfaceHigh);
      expect(_contrast(text.text.style!.color!, background.color!), greaterThanOrEqualTo(4.5));
    }
  });

  test('styles that replace the default keep the platform font', () {
    final styles = [
      appTheme.appBarTheme.titleTextStyle,
      appTheme.snackBarTheme.contentTextStyle,
      appTheme.elevatedButtonTheme.style!.textStyle!.resolve({}),
      appTheme.outlinedButtonTheme.style!.textStyle!.resolve({}),
    ];
    for (final style in styles) {
      expect(style!.fontFamily, isNotNull);
    }
  });

  test('text colors have at least 4.5:1 contrast', () {
    const surfaces = [AppColors.background, AppColors.surface, AppColors.surfaceHigh];
    final pairs = [
      for (final surface in surfaces) ...[
        (AppColors.textPrimary, surface),
        (AppColors.textSecondary, surface),
        (AppColors.error, surface),
      ],
      (AppColors.onPrimary, AppColors.primary),
      (AppColors.onStatus, AppColors.error),
      (AppColors.onStatus, AppColors.success),
      // Worst case for a photo label: a pure white photo behind the scrim.
      (AppColors.textPrimary, Color.alphaBlend(AppColors.scrim, Colors.white)),
    ];
    for (final (text, background) in pairs) {
      expect(_contrast(text, background), greaterThanOrEqualTo(4.5), reason: '$text on $background');
    }
  });
}
