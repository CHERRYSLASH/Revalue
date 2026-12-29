import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:revalue/features/auth/blocs/auth_bloc.dart';
import 'package:revalue/features/products/blocs/product_bloc.dart';
import 'package:revalue/features/products/blocs/product_event.dart';
import 'package:revalue/features/products/data/product_data_source.dart';
import 'package:revalue/features/products/data/product_model.dart';
import 'package:revalue/features/products/domain/product_repository.dart';
import 'package:revalue/features/products/presentation/item_card.dart';
import 'package:revalue/features/products/presentation/navbar.dart';
import 'package:revalue/features/deals/blocs/deals_cubit.dart';
import 'package:revalue/features/deals/data/deal_model.dart';
import 'package:revalue/server.dart';
import 'package:revalue/theme/app_colors.dart';
import 'package:revalue/theme/app_theme.dart';
import 'package:revalue/theme/app_widgets.dart';
import 'package:revalue/theme/photo_tint.dart';

double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance() + 0.05, b.computeLuminance() + 0.05);
  return x > y ? x / y : y / x;
}

Product _product({double price = 45, double? originalPrice, String? size, String? condition}) => Product(
      id: '1',
      name: 'Linen shirt',
      description: '',
      price: price,
      stock: 1,
      imageUrl: '',
      originalPrice: originalPrice,
      size: size,
      condition: condition,
    );

class _Products extends ProductRemoteDataSource {
  final int count;

  _Products(this.count);

  @override
  Future<List<Product>> fetchProducts() async => List.generate(count, (_) => _product());

  @override
  Future<Deals> fetchDeals() async => const Deals();
}

class _SlowDeals extends ProductRemoteDataSource {
  final replies = <Completer<Deals>>[];

  @override
  Future<Deals> fetchDeals() {
    replies.add(Completer());
    return replies.last.future;
  }
}

/// Shows the signed-in app with [count] products.
Future<void> _showShell(WidgetTester tester, {int count = 6}) async {
  final source = _Products(count);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AuthBloc()),
        BlocProvider(create: (_) => DealsCubit(source, onChanged: () {})),
        BlocProvider(
          create: (_) => ProductBloc(repository: ProductRepository(remoteDataSource: source))
            ..add(LoadProducts()),
        ),
      ],
      child: MaterialApp(theme: appTheme, home: const MainNavigationShell()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  // The default test font is much wider than the real one, so nothing would fit.
  setUpAll(() => (FontLoader('Lexend')..addFont(rootBundle.load('assets/fonts/Lexend-500.ttf'))).load());

  test('text has at least 4.5:1 contrast, placeholder icons 3:1', () {
    final text = [
      for (final surface in [AppColors.background, AppColors.surface, AppColors.surfaceHigh, AppColors.selected])
        for (final color in [AppColors.textPrimary, AppColors.textSecondary]) (color, surface),
      for (final color in [AppColors.error, AppColors.success])
        for (final surface in [AppColors.background, AppColors.surface]) (color, surface),
      (AppColors.onPrimary, AppColors.primary),
    ];
    for (final (color, background) in text) {
      expect(_contrast(color, background), greaterThanOrEqualTo(4.5), reason: '$color on $background');
    }
    expect(_contrast(AppColors.outline, AppColors.surface), greaterThanOrEqualTo(3));
  });

  group('photo tint', () {
    List<int> pixels(List<(int, int, int, int)> runs) => [
          for (final (r, g, b, count) in runs)
            for (var i = 0; i < count; i++) ...[r, g, b, 255],
        ];

    test('stays readable for any photo color', () {
      for (var r = 0; r <= 255; r += 51) {
        for (var g = 0; g <= 255; g += 51) {
          for (var b = 0; b <= 255; b += 51) {
            final tint = tintFromPixels(pixels([(r, g, b, 1)]));
            expect(_contrast(AppColors.textSecondary, tint), greaterThanOrEqualTo(4.5), reason: '$r $g $b');
          }
        }
      }
    });

    test('follows the item, not the white wall behind it', () {
      final tint = tintFromPixels(pixels([(250, 250, 250, 80), (40, 60, 130, 20)]));
      expect(tint.b, greaterThan(tint.r * 1.4));
    });

    test('stays near grey for a white shirt on a person', () {
      final tint = tintFromPixels(pixels([(235, 235, 235, 95), (190, 130, 100, 5)]));
      expect(tint.r - tint.b, lessThan(0.08));
    });

    test('copes with no pixels', () => expect(tintFromPixels([]), AppColors.surface));
  });

  testWidgets('messages show a dot only when they have a status', (tester) async {
    for (final status in [null, AppColors.error]) {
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

      expect(find.text('Hello'), findsOneWidget);
      expect(find.byIcon(Icons.circle), status == null ? findsNothing : findsOneWidget);
    }
  });

  test('a product reads its details, and copes without them', () {
    final json = {'id': 1, 'name': 'Shirt', 'price': 45};
    final bare = Product.fromJson(json);
    expect((bare.details, bare.sellerName, bare.saving, bare.stock, bare.imageUrl), ('', null, 0, 0, ''));

    final full = Product.fromJson({
      ...json,
      'size': 'M',
      'condition': 'Like new',
      'original_price': 75,
      'seller_name': 'Leo',
    });
    expect((full.details, full.sellerName, full.saving), ('Size M, like new', 'Leo', 30));
    expect(bare.isSoldBy(null), isFalse, reason: 'no seller is not the same as an unknown user');

    final uploaded = Product.fromJson({
      ...json,
      'seller_id': 7,
      'image_url': '/uploads/a.jpg',
      'photos': ['/uploads/a.jpg', '/uploads/b.jpg'],
    });
    expect(uploaded.photos, ['$serverUrl/uploads/a.jpg', '$serverUrl/uploads/b.jpg']);
    expect(uploaded.imageUrl, uploaded.photos.first);
    expect((uploaded.isSoldBy(7), uploaded.isSoldBy(8)), (true, false));
    expect(_product(condition: 'Good').details, 'Good');
    expect(_product(size: 'M').details, 'Size M');
  });

  test('prices use rupees and Indian commas', () {
    final shown = {0.0: '₹0', 649.0: '₹649', 1499.0: '₹1,499', 89.99: '₹89.99', 120000.0: '₹1,20,000', 1234.5: '₹1,234.50'};
    for (final MapEntry(key: price, value: text) in shown.entries) {
      expect(formatPrice(price), text);
    }
  });

  test('text is limited the way the server counts it', () {
    TextEditingValue type(String before, String after) =>
        maxLength(5).formatEditUpdate(TextEditingValue(text: before), TextEditingValue(text: after));

    expect(type('', 'abcde').text, 'abcde');
    expect(type('', 'abcdefg').text, 'abcde');
    expect(type('abcde', 'abXcde').text, 'abcde', reason: 'the last letter is not pushed out');
    // Each of these is one visible character, but two for the server.
    expect(type('', 'किकिकि').text, 'किकि');
    expect(type('', '👍🏽👍🏽👍🏽').text, '👍🏽👍🏽');
  });

  test('late replies do not bring back older deals, or those of someone who logged out', () async {
    final source = _SlowDeals();
    final cubit = DealsCubit(source, onChanged: () {});
    final old = Deals(saved: [_product()]);

    cubit
      ..load()
      ..load();
    source.replies[1].complete(const Deals());
    source.replies[0].complete(old);
    await pumpEventQueue();
    expect((cubit.state.isLoaded, cubit.state.deals.saved.length), (true, 0));

    cubit
      ..load()
      ..clear();
    source.replies[2].complete(old);
    await pumpEventQueue();
    expect((cubit.state.isLoaded, cubit.state.deals.saved.length), (false, 0));
  });

  testWidgets('the original price shows only when it was higher', (tester) async {
    Future<void> show(double? original) =>
        tester.pumpWidget(MaterialApp(home: ItemPrice(price: 45, originalPrice: original)));

    await show(75);
    expect(find.text('₹45'), findsOneWidget);
    expect(find.text('₹75'), findsOneWidget);
    await show(null);
    expect(find.byType(Text), findsOneWidget);
    await show(30);
    expect(find.byType(Text), findsOneWidget);
  });

  testWidgets('the rack repeats one large card and three small ones', (tester) async {
    tester.view.physicalSize = const Size(390, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _showShell(tester, count: 6);
    await tester.tap(find.byIcon(Icons.checkroom).last);
    await tester.pumpAndSettle();

    final cards = tester.widgetList<ItemCard>(find.byType(ItemCard));
    expect([for (final card in cards) card.large], [true, false, false, false, true, false]);
  });

  testWidgets('no saved items leads to the rack', (tester) async {
    await _showShell(tester);
    await tester.tap(find.byTooltip('Your deals').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Go to my rack'));
    await tester.pumpAndSettle();

    expect(find.text('My Dream Rack'), findsOneWidget);
  });

  testWidgets('the bottom bar fits a small phone, and names every icon', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final semantics = tester.ensureSemantics();
    await _showShell(tester);

    // Settings has the longest label. An overflow would fail the test.
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    for (final label in ['Feed', 'Rack', 'Sell', 'Profile', 'Settings']) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(label: label, isButton: true, hasTapAction: true, isSelected: label == 'Settings'),
      );
    }
    semantics.dispose();
  });
}
