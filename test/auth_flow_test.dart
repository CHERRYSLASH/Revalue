import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:revalue/main.dart';
import 'package:revalue/features/auth/blocs/auth_bloc.dart';
import 'package:revalue/features/auth/blocs/auth_state.dart';
import 'package:revalue/features/products/data/product_data_source.dart';
import 'package:revalue/features/products/domain/product_repository.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Starts the app logged out, with a server that takes a moment and then gives [response].
Future<void> _withServer(
  WidgetTester tester,
  http.Response response,
  List<Map> requests,
  Future<void> Function() body,
) {
  SharedPreferences.setMockInitialValues({});
  return http.runWithClient(() async {
    await tester.pumpWidget(
      MyApp(repository: ProductRepository(remoteDataSource: ProductRemoteDataSource())),
    );
    await _settle(tester);
    await body();
  }, () => MockClient((request) async {
        if (request.method == 'GET') return http.Response('[]', 200);
        final step = request.url.path.split('/').last;
        requests.add({'step': step, ...jsonDecode(request.body)});
        await Future.delayed(const Duration(milliseconds: 500));
        if (['signup', 'reset'].contains(step) && response.statusCode == 200) return http.Response('{"token":"pending"}', 200);
        if (step == 'resend') return http.Response('', 204);
        if (step == 'verify' && requests.last['code'] != '123456') {
          return http.Response('{"detail":"That code is not right"}', 400);
        }
        return response;
      }));
}

final _refused = http.Response('{"detail":"Refused"}', 401);

http.Response _acceptedAs(String? name) {
  final claims = base64Url.encode(utf8.encode(jsonEncode({'sub': 'ana@x.com', 'name': name, 'uid': 1, 'student': true})));
  // Real tokens leave out the padding.
  return http.Response('{"access_token":"header.${claims.replaceAll('=', '')}.signature"}', 200);
}

Future<void> _signUp(WidgetTester tester) async {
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
}

Future<void> _confirm(WidgetTester tester, String code, {String button = 'Confirm'}) async {
  await tester.enterText(find.byType(TextField).last, code);
  await tester.tap(find.text(button));
  await _settle(tester);
}

void main() {
  testWidgets('a failed login shows the error and keeps what was typed', (tester) async {
    final requests = <Map>[];
    await _withServer(tester, _refused, requests, () async {
      await tester.enterText(find.byType(TextField).first, 'ana@x.com ');
      await tester.enterText(find.byType(TextField).last, 'secret123 ');
      await tester.ensureVisible(find.text('Log in'));
      await tester.tap(find.text('Log in'));
      await _settle(tester);
    });

    expect(find.text('Refused'), findsOneWidget);
    expect(find.text('ana@x.com '), findsOneWidget);
    // Sign-up trims both, so login has to as well.
    expect(requests.single, {'step': 'login', 'email': 'ana@x.com', 'password': 'secret123'});
  });

  testWidgets('a failed sign-up shows its error once', (tester) async {
    await _withServer(tester, _refused, [], () async {
      await _signUp(tester);
      expect(find.text('Refused'), findsOneWidget);

      // A second queued copy would appear after the first one times out.
      await tester.pump(const Duration(seconds: 5));
      await _settle(tester);
      expect(find.text('Refused'), findsNothing);
    });
  });

  testWidgets('after sign-up the profile shows the name, and log out works', (tester) async {
    final requests = <Map>[];
    await _withServer(tester, _acceptedAs('Zoë Ana'), requests, () async {
      await _signUp(tester);
      expect(find.text('ana@x.com').hitTestable(), findsOneWidget);
      expect((await SharedPreferences.getInstance()).getString('jwt_token'), isNull, reason: 'not logged in yet');

      await _confirm(tester, '12a34');
      expect(find.text('Enter all 6 digits'), findsOneWidget);
      expect(requests, hasLength(1));
      await _confirm(tester, '654321');
      expect(find.text('That code is not right'), findsOneWidget);

      await tester.tap(find.text('Send a new code'));
      await _settle(tester);
      expect(requests.last, {'step': 'resend', 'token': 'pending'});
      expect(find.text('Check your email'), findsOneWidget, reason: 'it does not open a second time');
      await _confirm(tester, '123456');
      expect(requests.last, {'step': 'verify', 'token': 'pending', 'code': '123456'});

      await tester.tap(find.byTooltip('Profile'));
      await _settle(tester);
      expect(find.text('Zoë Ana'), findsOneWidget);
      expect(find.text('Z'), findsOneWidget);
      expect(find.text('Student email confirmed'), findsOneWidget);

      await tester.tap(find.text('Log out'));
      await _settle(tester);
      expect(find.text('Log in'), findsOneWidget);
    });
  });

  testWidgets('a forgotten password can be reset', (tester) async {
    final requests = <Map>[];
    await _withServer(tester, _acceptedAs('Ana'), requests, () async {
      await tester.ensureVisible(find.text('Forgot password?'));
      await tester.tap(find.text('Forgot password?'));
      await _settle(tester);

      Future<void> fill(List<String> texts) async {
        for (final (i, text) in texts.indexed) {
          await tester.enterText(find.byType(TextField).at(i), text);
        }
        await tester.ensureVisible(find.text('Send code'));
        await tester.tap(find.text('Send code'));
        await _settle(tester);
      }

      await fill(['ana@x.com', 'new-secret', 'other']);
      expect(find.text('Passwords do not match'), findsOneWidget);
      await fill(['', '', '']);
      expect(find.text('Please fill in all fields'), findsOneWidget);
      expect(requests, isEmpty);

      await fill([' ana@x.com ', 'new-secret', 'new-secret']);
      expect(requests.single, {'step': 'reset', 'email': 'ana@x.com', 'password': 'new-secret'});
      expect(find.text('Check your email').hitTestable(), findsOneWidget);

      await _confirm(tester, '654321', button: 'Change password');
      expect(find.text('That code is not right'), findsOneWidget);
      await _confirm(tester, '123456', button: 'Change password');
      expect(find.text('Password changed'), findsOneWidget);
      expect(find.byTooltip('Profile').hitTestable(), findsOneWidget, reason: 'logged in');
    });
  });

  testWidgets('a failed reset shows its error once', (tester) async {
    await _withServer(tester, _refused, [], () async {
      await tester.ensureVisible(find.text('Forgot password?'));
      await tester.tap(find.text('Forgot password?'));
      await _settle(tester);
      for (var i = 0; i < 3; i++) {
        await tester.enterText(find.byType(TextField).at(i), 'ana@x.com');
      }
      await tester.tap(find.text('Send code'));
      await _settle(tester);
      expect(find.text('Refused').hitTestable(), findsOneWidget);
      expect(find.text('Reset your password'), findsOneWidget, reason: 'what was typed is kept');
    });
  });

  testWidgets('a saved login without a readable name still opens the profile', (tester) async {
    SharedPreferences.setMockInitialValues({'jwt_token': 'unreadable'});
    await http.runWithClient(() async {
      await tester.pumpWidget(
        MyApp(repository: ProductRepository(remoteDataSource: ProductRemoteDataSource())),
      );
      await _settle(tester);
      await tester.tap(find.byTooltip('Profile'));
      await _settle(tester);
    }, () => MockClient((_) async => http.Response('[]', 200)));

    expect(find.text('Log out'), findsOneWidget);
    expect(find.text('Chereub Rajesh'), findsNothing);
  });

  testWidgets('a code is sent once, even with both the button and the keyboard', (tester) async {
    final requests = <Map>[];
    await _withServer(tester, _acceptedAs('Ana'), requests, () async {
      await _signUp(tester);
      await tester.enterText(find.byType(TextField).last, '123456');
      await tester.tap(find.text('Confirm'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _settle(tester);
      expect(requests.where((request) => request['step'] == 'verify'), hasLength(1));
      expect(find.byTooltip('Profile').hitTestable(), findsOneWidget);
    });
  });

  testWidgets('a wrong code is cleared, and typing always continues at the end', (tester) async {
    await _withServer(tester, _acceptedAs('Ana'), [], () async {
      await _signUp(tester);
      await _confirm(tester, '654321');
      final field = find.byType(TextField).last;
      final code = tester.widget<TextField>(field).controller!;
      expect(code.text, isEmpty);

      await tester.enterText(field, '1234');
      await tester.tapAt(tester.getTopLeft(field) + const Offset(4, 30));
      await _settle(tester);
      expect(code.selection, const TextSelection.collapsed(offset: 4));
    });
  });

  testWidgets('the sign-up form cannot be left while the code is being sent', (tester) async {
    await _withServer(tester, _acceptedAs('Ana'), [], () async {
      await tester.ensureVisible(find.textContaining('Sign up'));
      await tester.pump();
      await tester.tap(find.textContaining('Sign up'));
      await _settle(tester);
      for (var i = 0; i < 4; i++) {
        await tester.enterText(find.byType(TextField).at(i), 'ana@x.com');
      }
      await tester.ensureVisible(find.text('Create account'));
      await tester.pump();
      await tester.tap(find.text('Create account'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.binding.handlePopRoute();
      await tester.tap(find.text('Already have an account? Log in'), warnIfMissed: false);
      await _settle(tester);
      expect(find.text('Check your email').hitTestable(), findsOneWidget);
    });
  });

  testWidgets('an account without a name keeps its id', (tester) async {
    await _withServer(tester, _acceptedAs(null), [], () async {
      await _signUp(tester);
      await _confirm(tester, '123456');
      final auth = tester.element(find.byTooltip('Profile')).read<AuthBloc>().state as AuthAuthenticated;
      expect((auth.name, auth.userId, auth.isStudent), ('', 1, true));
    });
  });
}
