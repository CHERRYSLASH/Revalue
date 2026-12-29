import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../server.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {

  final String baseUrl = '$serverUrl/api/auth';

  AuthBloc() : super(AuthInitial()) {
    

    on<AuthCheckRequested>((event, emit) async {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');


      await Future.delayed(const Duration(milliseconds: 800));

      if (token != null && token.isNotEmpty) {
        emit(_userIn(token)); // VIP pass found!
      } else {
        emit(AuthUnauthenticated()); // No pass, go to login.
      }
    });


    on<LoginRequested>((event, emit) => _post(
          emit,
          'login',
          {'email': event.email, 'password': event.password},
          _logIn,
        ));

    on<SignUpRequested>((event, emit) => _post(
          emit,
          'signup',
          {'name': event.name, 'email': event.email, 'password': event.password},
          (reply) async => AuthCodeSent(event.email, jsonDecode(reply)['token']),
        ));

    on<ResetRequested>((event, emit) => _post(
          emit,
          'reset',
          {'email': event.email, 'password': event.password},
          (reply) async => AuthCodeSent(event.email, jsonDecode(reply)['token']),
        ));

    on<CodeSubmitted>((event, emit) => _post(
          emit,
          'signup/verify',
          {'token': event.token, 'code': event.code},
          _logIn,
        ));

    on<CodeRequested>((event, emit) => _post(
          emit,
          'signup/resend',
          {'token': event.token},
          (_) async => AuthCodeSent(event.email, event.token),
        ));


    on<LogoutRequested>((event, emit) async {
      // Delete the JWT from the device
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('jwt_token');
      
      emit(AuthUnauthenticated());
    });
  }

  /// Sends [body], and continues with what [onSuccess] makes of the reply.
  Future<void> _post(
    Emitter<AuthState> emit,
    String path,
    Map<String, String> body,
    Future<AuthState> Function(String reply) onSuccess,
  ) async {
    emit(AuthLoading());

    String error;
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/$path'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 30)); // The server sends an email first, which can take 15.
      if (response.statusCode < 300) return emit(await onSuccess(response.body));

      final detail = jsonDecode(response.body)['detail'];
      error = detail is String ? detail : 'Something went wrong. Try again.';
    } catch (_) {
      error = 'Network error. Check server connection.';
    }
    emit(AuthError(error));
    emit(AuthUnauthenticated());
  }

  /// Saves the login token to the phone.
  Future<AuthState> _logIn(String reply) async {
    final String token = jsonDecode(reply)['access_token'];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('jwt_token', token);
    return _userIn(token);
  }
}

/// The user's name and id, which the server puts in the login token.
///
/// Only for display: the app cannot check that the token is genuine.
AuthAuthenticated _userIn(String token) {
  try {
    final claims = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))));
    return AuthAuthenticated(
      (claims['name'] as String? ?? '').trim(),
      claims['uid'] as int?,
      isStudent: claims['student'] == true,
    );
  } catch (_) {
    return AuthAuthenticated('', null);
  }
}
