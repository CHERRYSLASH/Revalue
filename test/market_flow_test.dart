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
  final items = <int, Map<String, Object>>{
    1: {'id': 1, 'name': 'Denim jacket', 'price': 1499, 'condition': 'Good', 'seller_id': 3, 'seller_name': 'Maya'},
    2: {'id': 2, 'name': 'Linen shirt', 'price': 649, 'condition': 'Good', 'seller_id': 7, 'seller_name': 'Riya'},
  };
  final saved = <int>{};

  /// Item id to request status: what the user asked for, and what Dev asked the user for.
  final buying = <int, String>{};
  final selling = <int, String>{};
  final posted = <String>[];

  /// The one chat. `mine` means sent by the user.
  final chat = <Map<String, Object>>[];
  var unread = 0;
  final reports = <String>[];
  var blocked = false;

  void theySay(String text, {int daysAgo = 0}) {
    unread++;
    _add(text, mine: false, daysAgo: daysAgo);
  }

  void _add(String text, {required bool mine, int daysAgo = 0}) => chat.add({
        'id': chat.length + 1,
        'mine': mine,
        'text': text,
        'sent_at': DateTime.now().subtract(Duration(days: daysAgo)).millisecondsSinceEpoch ~/ 1000,
      });

  /// When set, every request that needs a login gets this answer.
  http.Response? refusal;

  Future<http.Response> handle(http.Request request) async {
    List<Object?> requests(Map<int, String> from, String person) => [
          for (final MapEntry(:key, :value) in from.entries)
            {
              'id': 50 + key,
              'status': value,
              'person': person,
              'product': items[key],
              'has_messages': chat.isNotEmpty,
              'unread': unread,
            },
        ];

    final path = request.url.path;
    if (request.method == 'GET' && path == '/api/products') return http.Response(jsonEncode([...items.values]), 200);
    expect(request.headers['Authorization'], 'Bearer $_token');
    if (refusal != null) return refusal!;

    final parts = path.split('/').skip(2).toList();
    final id = parts.length > 1 ? int.parse(parts[1]) : 0;
    switch ([request.method, parts.first, ...parts.skip(2)]) {
      case ['GET', 'deals']:
        return http.Response(
          jsonEncode({
            'saved': [for (final id in saved) items[id]],
            'buying': requests(buying, 'Maya Rao'),
            'selling': requests(selling, 'Dev Shah'),
          }),
          200,
        );
      case ['PUT', 'saved']:
        saved.add(id);
      case ['DELETE', 'saved']:
        saved.remove(id);
      case ['DELETE', 'products']:
        items.remove(id);
      case ['POST', 'products']:
        posted.add(latin1.decode(request.bodyBytes));
      case ['POST', 'products', 'request']:
        buying[id] = 'waiting';
      case ['DELETE', 'products', 'request']:
        buying.remove(id);
        items[id]!['status'] = 'for_sale';
      case ['POST', 'products', 'requests', '52', 'accept']:
        selling[id] = 'accepted';
        items[id]!['status'] = 'reserved';
      case ['POST', 'products', 'requests', '52', 'decline']:
        selling.remove(id);
        items[id]!['status'] = 'for_sale';
      case ['POST', 'products', 'sold']:
        items[id]!['status'] = 'sold';
      case ['GET', 'chats']:
        unread = 0;
        final after = int.parse(request.url.queryParameters['after']!);
        return http.Response.bytes(
          utf8.encode(jsonEncode({
            'can_send': buying[id - 50] == 'accepted' || selling[id - 50] == 'accepted',
            'messages': [for (final message in chat) if ((message['id'] as int) > after) message],
          })),
          200,
          headers: {'content-type': 'application/json'},
        );
      case ['POST', 'chats']:
        _add(jsonDecode(request.body)['text'], mine: true);
      case ['POST', 'chats', 'report']:
        reports.add(jsonDecode(request.body)['reason']);
      case ['POST', 'chats', 'block']:
        blocked = true;
        selling.clear();
        buying.clear();
      default:
        fail('Unexpected request: ${request.method} $path');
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
      await _tap(tester, find.byTooltip('Your deals'));
      await _tap(tester, find.text('Denim jacket'));
      expect(find.text('Good condition').hitTestable(), findsOneWidget, reason: 'tapping a saved item opens it');
      await _tap(tester, find.byTooltip('Back'));

      // It is not reserved, so its card offers to buy it. The bookmark removes it.
      expect(find.text('Request to buy'), findsOneWidget);
      server.items[1]!['status'] = 'reserved';
      await _tap(tester, find.text('Saved'));
      expect(find.text('Reserved for someone else'), findsOneWidget);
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

  testWidgets('a buyer can ask for an item, and give it up again', (tester) async {
    final server = _Server();
    await _withApp(tester, server, () async {
      await _tap(tester, find.byTooltip('Rack'));
      await _tap(tester, find.widgetWithText(ItemCard, 'Denim jacket'));
      await _tap(tester, find.text('Request to buy'));
      expect(server.buying, {1: 'waiting'});
      expect(find.text('Request sent to Maya'), findsOneWidget);
      expect(find.text('Waiting for Maya').hitTestable(), findsOneWidget);
      expect(find.text('Request to buy'), findsNothing);

      server.buying[1] = 'accepted';
      server.items[1]!['status'] = 'reserved';
      await _tap(tester, find.byTooltip('Back'));
      await _tap(tester, find.byTooltip('Rack'));
      expect(find.widgetWithText(ItemCard, 'Denim jacket'), findsNothing, reason: 'reserved items leave the rack');

      await _tap(tester, find.byTooltip('Your deals'));
      await _tap(tester, find.text('Buying'));
      expect(find.text('Maya accepted'), findsOneWidget);
      await _tap(tester, find.text('Denim jacket'));
      expect(find.text('Reserved for you').hitTestable(), findsOneWidget);
      await _tap(tester, find.byTooltip('Back'));

      await _tap(tester, find.text('Cancel'));
      await _tap(tester, find.text('Keep it'));
      expect(server.buying, isNotEmpty);
      await _tap(tester, find.text('Cancel'));
      await _tap(tester, find.text('Give it up'));
      expect(server.buying, isEmpty);
      expect(find.text('No requests sent'), findsOneWidget);
    });
  });

  testWidgets('a declined buyer sees why, and can ask again', (tester) async {
    final server = _Server()..buying[1] = 'declined';
    await _withApp(tester, server, () async {
      await _tap(tester, find.byTooltip('Your deals'));
      await _tap(tester, find.text('Buying'));
      expect(find.text('Maya declined'), findsOneWidget);
      await _tap(tester, find.text('Denim jacket'));
      expect(find.text('Request to buy'), findsOneWidget);
      await _tap(tester, find.byTooltip('Back'));

      server.items[1]!['status'] = 'sold';
      await _tap(tester, find.text('Buying'));
      expect(find.text('No longer available'), findsOneWidget);
    });
  });

  testWidgets('a seller is told about a request, accepts it and marks it as sold', (tester) async {
    final server = _Server()..selling[2] = 'waiting';
    await _withApp(tester, server, () async {
      await _tap(tester, find.byTooltip('Profile'));
      expect(find.text('1 request'), findsOneWidget);
      await _tap(tester, find.byTooltip('Rack'));
      expect(find.widgetWithText(Badge, '1'), findsOneWidget);

      await _tap(tester, find.byTooltip('Your deals'));
      expect(find.text('Dev wants to buy this'), findsOneWidget, reason: 'it opens where an answer is needed');
      await _tap(tester, find.text('Accept'));
      expect(find.text('Reserved for Dev'), findsWidgets);

      await _tap(tester, find.text('Mark as sold'));
      await _tap(tester, find.text('Not yet'));
      expect(server.items[2]!['status'], 'reserved');
      await _tap(tester, find.text('Mark as sold'));
      await _tap(tester, find.text('Mark as sold').last);
      expect(server.items[2]!['status'], 'sold');
      expect(find.text('Mark as sold'), findsNothing);
      expect(find.text('Sold to Dev'), findsWidgets);
    });
  });

  testWidgets('a seller can decline', (tester) async {
    final server = _Server()..selling[2] = 'waiting';
    await _withApp(tester, server, () async {
      await _tap(tester, find.byTooltip('Your deals').first);
      await _tap(tester, find.text('Decline'));
      expect(server.selling, isEmpty);
      expect(find.text('No requests yet'), findsOneWidget);
    });
  });

  testWidgets('a seller can cancel a reservation on the item page', (tester) async {
    final server = _Server()..selling[2] = 'accepted';
    server.items[2]!['status'] = 'reserved';
    await _withApp(tester, server, () async {
      await _tap(tester, find.byTooltip('Profile'));
      await _tap(tester, find.text('Linen shirt'));
      await _tap(tester, find.text('Cancel reservation'));
      await _tap(tester, find.text('Cancel it'));
      expect(server.items[2]!['status'], 'for_sale');
      expect(find.text('Remove item'), findsOneWidget);
    });
  });

  testWidgets('buyer and seller can chat', (tester) async {
    final server = _Server()..buying[1] = 'accepted';
    server.items[1]!['status'] = 'reserved';
    server.theySay('Hello!', daysAgo: 1);
    server.theySay('Library at 4? 👍');
    await _withApp(tester, server, () async {
      expect(find.widgetWithText(Badge, '2'), findsWidgets);
      await _tap(tester, find.byTooltip('Your deals').first);
      await _tap(tester, find.text('Chat (2 new)'));
      for (final text in ['Yesterday', 'Hello!', 'Today', 'Library at 4? 👍', 'Reserved for you']) {
        expect(find.text(text).hitTestable(), findsOneWidget);
      }

      await _tap(tester, find.byTooltip('Send'));
      expect(server.chat, hasLength(2), reason: 'nothing was typed');
      await tester.enterText(find.byType(TextField), ' See you there ');
      await _tap(tester, find.byTooltip('Send'));
      expect(server.chat.last['text'], 'See you there');
      expect(find.text('See you there').hitTestable(), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);

      server.theySay('Running late');
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Running late').hitTestable(), findsOneWidget, reason: 'it arrives by itself');
      expect(find.text('Hello!'), findsOneWidget, reason: 'nothing is shown twice');

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Chat'), findsOneWidget, reason: 'everything is read');
    });
  });

  testWidgets('a message that cannot be sent stays in the field, and the chat recovers', (tester) async {
    final server = _Server()..buying[1] = 'accepted';
    await _withApp(tester, server, () async {
      await _tap(tester, find.byTooltip('Your deals').first);
      await _tap(tester, find.text('Buying'));
      await _tap(tester, find.text('Chat'));
      server.refusal = http.Response('Internal Server Error', 500);
      await tester.enterText(find.byType(TextField), 'Hi');
      await _tap(tester, find.byTooltip('Send'));
      expect(find.text('Something went wrong. Try again.'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Hi'), findsOneWidget);

      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      server.refusal = null;
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Something went wrong. Try again.'), findsNothing);
      await _tap(tester, find.byTooltip('Send'));
      expect(server.chat.single['text'], 'Hi');
    });
  });

  testWidgets('a person can be reported and blocked from the chat', (tester) async {
    final server = _Server()..selling[2] = 'accepted';
    server.items[2]!['status'] = 'reserved';
    await _withApp(tester, server, () async {
      await _tap(tester, find.byTooltip('Your deals').first);
      await _tap(tester, find.text('Selling'));
      await _tap(tester, find.text('Chat'));
      expect(find.text('Reserved for Dev'), findsOneWidget);

      await _tap(tester, find.byTooltip('More'));
      await _tap(tester, find.text('Report Dev'));
      await _tap(tester, find.text('Did not turn up'));
      expect(server.reports, ['Did not turn up']);

      await _tap(tester, find.byTooltip('More'));
      await _tap(tester, find.text('Block Dev'));
      await _tap(tester, find.text('Go back'));
      expect(server.blocked, isFalse);
      await _tap(tester, find.byTooltip('More'));
      await _tap(tester, find.text('Block Dev'));
      await _tap(tester, find.text('Block'));
      expect(server.blocked, isTrue);
      expect(find.text('No requests yet'), findsOneWidget, reason: 'back on the deals');
    });
  });

  testWidgets('an ended chat can be read and reported, but not used', (tester) async {
    final server = _Server()..selling[2] = 'cancelled';
    server.theySay('something nasty');
    await _withApp(tester, server, () async {
      await _tap(tester, find.byTooltip('Your deals').first);
      expect(find.text('Dev cancelled'), findsOneWidget);
      await _tap(tester, find.text('Chat (1 new)'));
      expect(find.text('something nasty').hitTestable(), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await _tap(tester, find.byTooltip('More'));
      expect(find.text('Cancel reservation'), findsNothing);
      expect(find.text('Report Dev'), findsOneWidget);
    });
  });

  testWidgets('sample items cannot be requested', (tester) async {
    final server = _Server();
    server.items[1]!.remove('seller_id');
    await _withApp(tester, server, () async {
      await _tap(tester, find.byTooltip('Rack'));
      await _tap(tester, find.widgetWithText(ItemCard, 'Denim jacket'));
      expect(find.text('Good condition').hitTestable(), findsOneWidget);
      expect(find.text('Request to buy'), findsNothing);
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
