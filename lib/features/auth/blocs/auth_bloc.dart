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


    on<LoginRequested>((event, emit) async {
      emit(AuthLoading());
      
      try {
        final response = await http.post(
          Uri.parse('$baseUrl/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'email': event.email,
            'password': event.password,
          }),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final token = data['access_token'];
          
          // Save the JWT to the device
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('jwt_token', token);
          
          emit(_userIn(token));
        } else {
          final error = jsonDecode(response.body);
          emit(AuthError(error['detail'] ?? 'Login failed'));
          emit(AuthUnauthenticated());
        }
      } catch (e) {
        emit(AuthError("Network error. Check server connection."));
        emit(AuthUnauthenticated());
      }
    });


    on<SignUpRequested>((event, emit) async {
      emit(AuthLoading());
      
      try {
        final response = await http.post(
          Uri.parse('$baseUrl/signup'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'name': event.name,
            'email': event.email,
            'password': event.password,
          }),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final token = data['access_token'];
          

          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('jwt_token', token);
          
          emit(_userIn(token));
        } else {
          final error = jsonDecode(response.body);
          emit(AuthError(error['detail'] ?? 'Sign up failed'));
          emit(AuthUnauthenticated());
        }
      } catch (e) {
        emit(AuthError("Network error. Check server connection."));
        emit(AuthUnauthenticated());
      }
    });


    on<LogoutRequested>((event, emit) async {
      // Delete the JWT from the device
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('jwt_token');
      
      emit(AuthUnauthenticated());
    });
  }
}

/// The user's name and id, which the server puts in the login token.
///
/// Only for display: the app cannot check that the token is genuine.
AuthAuthenticated _userIn(String token) {
  try {
    final claims = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))));
    return AuthAuthenticated((claims['name'] as String).trim(), claims['uid'] as int?);
  } catch (_) {
    return AuthAuthenticated('', null);
  }
}
