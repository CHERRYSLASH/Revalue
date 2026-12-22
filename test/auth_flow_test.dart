import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:revalue/main.dart';
import 'package:revalue/features/products/data/product_data_source.dart';
import 'package:revalue/features/products/domain/product_repository.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Starts the app logged out, with a server that takes a moment and then refuses.
Future<void> _withRefusingServer(WidgetTester tester, List<Map> requests, Future<void> Function() body) {
  SharedPreferences.setMockInitialValues({});
  return http.runWithClient(() async {
    await tester.pumpWidget(
      MyApp(repository: ProductRepository(remoteDataSource: ProductRemoteDataSource())),
    );
    await _settle(tester);
    await body();
  }, () => MockClient((request) async {
        requests.add(jsonDecode(request.body));
        await Future.delayed(const Duration(milliseconds: 500));
        return http.Response('{"detail":"Refused"}', 401);
      }));
}

void main() {
  testWidgets('a failed login shows the error and keeps what was typed', (tester) async {
    final requests = <Map>[];
    await _withRefusingServer(tester, requests, () async {
      await tester.enterText(find.byType(TextField).first, 'ana@x.com ');
      await tester.enterText(find.byType(TextField).last, 'secret123 ');
      await tester.tap(find.text('Log in'));
      await _settle(tester);
    });

    expect(find.text('Refused'), findsOneWidget);
    expect(find.text('ana@x.com '), findsOneWidget);
    // Sign-up trims both, so login has to as well.
    expect(requests.single, {'email': 'ana@x.com', 'password': 'secret123'});
  });

  testWidgets('a failed sign-up shows its error once', (tester) async {
    await _withRefusingServer(tester, [], () async {
      await tester.ensureVisible(find.textContaining('Sign up'));
      await tester.pump();
      await tester.tap(find.textContaining('Sign up'));
      await _settle(tester);
      for (final (i, text) in ['Ana', 'ana@x.com', 'secret123', 'secret123'].indexed) {
        await tester.enterText(find.byType(TextField).at(i), text);
      }
      await tester.ensureVisible(find.text('Create account'));
      await tester.pump();
      await tester.tap(find.text('Create account'));
      await _settle(tester);
      expect(find.text('Refused'), findsOneWidget);

      // A second queued copy would appear after the first one times out.
      await tester.pump(const Duration(seconds: 5));
      await _settle(tester);
      expect(find.text('Refused'), findsNothing);
    });
  });
}
