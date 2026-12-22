import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:revalue/features/products/data/product_data_source.dart';
import 'package:revalue/features/products/domain/product_repository.dart';
import 'package:revalue/features/products/presentation/item_card.dart';
import 'package:revalue/features/products/presentation/sell_screen.dart';
import 'package:revalue/main.dart';

// A 1x1 PNG.
final _photo = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

/// A pretend server with one item from someone else (1) and one from the user, whose id is 7.
class _Server {
  final items = {
    1: {'id': 1, 'name': 'Denim jacket', 'price': 1499, 'condition': 'Good', 'seller_id': 3, 'seller_name': 'Maya'},
    2: {'id': 2, 'name': 'Linen shirt', 'price': 649, 'condition': 'Good', 'seller_id': 7, 'seller_name': 'Riya'},
  };
  final saved = <int>{};
  final posted = <String>[];

  /// When set, every request that needs a login gets this answer.
  http.Response? refusal;

  Future<http.Response> handle(http.Request request) async {
    http.Response json(Iterable<int> ids) => http.Response(jsonEncode([for (final id in ids) items[id]]), 200);

    final path = request.url.path;
    if (request.method == 'GET' && path == '/api/products') return json(items.keys);
    expect(request.headers['Authorization'], 'Bearer $_token');
    if (refusal != null) return refusal!;

    final id = int.tryParse(path.split('/').last);
    switch ((request.method, path.split('/')[2])) {
      case ('GET', 'saved'):
        return json(saved);
      case ('PUT', 'saved'):
        saved.add(id!);
      case ('DELETE', 'saved'):
        saved.remove(id);
      case ('DELETE', 'products'):
        items.remove(id);
      case ('POST', 'products'):
        posted.add(latin1.decode(request.bodyBytes));
    }
    return http.Response('', 204);
  }
}

final _token = 'header.${base64Url.encode(utf8.encode('{"name":"Riya","uid":7}')).replaceAll('=', '')}.signature';

/// Runs [body] in the signed-in app.
Future<void> _withApp(WidgetTester tester, _Server server, Future<void> Function() body) {
  SharedPreferences.setMockInitialValues({'jwt_token': _token});
  return http.runWithClient(() async {
    await tester.pumpWidget(
      MyApp(repository: ProductRepository(remoteDataSource: ProductRemoteDataSource())),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    await body();
  }, () => MockClient(server.handle));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  // The default test font is much wider than the real one, so nothing would fit.
  setUpAll(() => (FontLoader('Lexend')..addFont(rootBundle.load('assets/fonts/Lexend-500.ttf'))).load());

  testWidgets('an item can be saved from its page and removed from the saved list', (tester) async {
    final server = _Server();
    await _withApp(tester, server, () async {
      await _tap(tester, find.byTooltip('Rack'));
      await _tap(tester, find.widgetWithText(ItemCard, 'Denim jacket'));
      expect(find.text('Good condition').hitTestable(), findsOneWidget);
      expect(find.text('Remove item'), findsNothing, reason: 'it is not theirs');

      await _tap(tester, find.byTooltip('Save'));
      expect(server.saved, {1});
      expect(find.byTooltip('Remove from saved'), findsOneWidget);

      await _tap(tester, find.byTooltip('Back'));
      await _tap(tester, find.byTooltip('Saved items'));
      await _tap(tester, find.text('Denim jacket'));
      expect(find.text('Good condition').hitTestable(), findsOneWidget, reason: 'tapping a saved item opens it');
      await _tap(tester, find.byTooltip('Back'));

      await _tap(tester, find.text('Remove'));
      expect(server.saved, isEmpty);
      expect(find.text('Nothing saved yet'), findsOneWidget);
    });
  });

  testWidgets('the seller sees only their own items on the profile, and can remove one', (tester) async {
    final server = _Server();
    await _withApp(tester, server, () async {
      await _tap(tester, find.byTooltip('Profile'));
      expect(find.text('Denim jacket'), findsNothing);

      await _tap(tester, find.text('Linen shirt'));
      expect(find.byTooltip('Save'), findsNothing, reason: 'nobody saves their own item');
      await _tap(tester, find.text('Remove item'));
      await _tap(tester, find.text('Keep it'));
      expect(server.items, contains(2));

      await _tap(tester, find.text('Remove item'));
      await _tap(tester, find.text('Remove'));
      expect(server.items, isNot(contains(2)));
      expect(find.text('Things you sell will show up here.'), findsOneWidget);
    });
  });

  testWidgets('a refused save says why and changes nothing', (tester) async {
    final server = _Server();
    await _withApp(tester, server, () async {
      await _tap(tester, find.byTooltip('Rack'));
      await _tap(tester, find.widgetWithText(ItemCard, 'Denim jacket'));
      server.refusal = http.Response('{"detail":"This item is no longer for sale"}', 404);
      await _tap(tester, find.byTooltip('Save'));
      expect(find.text('This item is no longer for sale'), findsOneWidget);
      expect(find.byTooltip('Save'), findsOneWidget);
    });
  });

  testWidgets('an expired login goes back to the login screen from any page', (tester) async {
    final server = _Server();
    await _withApp(tester, server, () async {
      await _tap(tester, find.byTooltip('Rack'));
      await _tap(tester, find.widgetWithText(ItemCard, 'Denim jacket'));
      server.refusal = http.Response('{"detail":"Please log in"}', 401);
      await _tap(tester, find.byTooltip('Save'));
      expect(find.text('Please log in again'), findsOneWidget);
      expect(find.text('Log in'), findsOneWidget);
      expect((await SharedPreferences.getInstance()).getString('jwt_token'), isNull);
    });
  });

  testWidgets('the sell form asks for what is missing, then sends everything', (tester) async {
    final server = _Server();
    await _withApp(tester, server, () async {
      // Opened directly, as tests have no camera or gallery.
      bool? listed;
      final asked = <int>[];
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator
          .push<bool>(
            MaterialPageRoute(
              builder: (_) => SellScreen(
                pickPhotos: (source, limit) async {
                  asked.add(limit);
                  // One more than allowed, as some phones do.
                  return [for (var i = 0; i <= limit; i++) XFile.fromData(_photo)];
                },
              ),
            ),
          )
          .then((value) => listed = value);
      await tester.pumpAndSettle();

      Future<void> expectAsks(String message) async {
        await _tap(tester, find.text('List item'));
        expect(find.text(message), findsOneWidget);
        ScaffoldMessenger.of(tester.element(find.byType(SellScreen))).clearSnackBars();
        await tester.pumpAndSettle();
      }

      await expectAsks('Add at least one photo');
      await _tap(tester, find.text('Add photo'));
      await _tap(tester, find.text('Choose from your photos'));
      expect(find.text('Add photo'), findsNothing, reason: 'five is the most');
      await _tap(tester, find.byTooltip('Remove photo 5'));
      await _tap(tester, find.byTooltip('Remove photo 4'));
      expect(asked, [5]);

      await expectAsks('Give your item a name');
      await tester.enterText(find.byType(TextField).at(0), ' Wool scarf ');
      await expectAsks('Set a price');
      await tester.enterText(find.byType(TextField).at(1), '₹1,200');
      await expectAsks('Choose the condition');
      await _tap(tester, find.text('Like new'));
      await _tap(tester, find.text('M'));
      await _tap(tester, find.text('M'));
      expect(server.posted, isEmpty);

      server.refusal = http.Response('Internal Server Error', 500);
      await expectAsks('Something went wrong. Try again.');
      expect(find.text(' Wool scarf '), findsOneWidget, reason: 'the form keeps what was typed');

      server.refusal = null;
      await _tap(tester, find.text('List item'));
      expect(listed, isTrue);
      final sent = server.posted.single;
      for (final value in ['Wool scarf', '1200', 'Like new']) {
        expect(sent, contains('\r\n\r\n$value\r\n'));
      }
      expect('name="photos"'.allMatches(sent), hasLength(3));
      expect(sent, isNot(contains('name="size"')), reason: 'M was tapped twice, which clears it');
      expect(sent, isNot(contains('name="original_price"')));
    });
  });
}
