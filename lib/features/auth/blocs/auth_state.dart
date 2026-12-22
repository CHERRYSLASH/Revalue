abstract class AuthState {}

class AuthInitial extends AuthState {}
class AuthLoading extends AuthState {}
class AuthAuthenticated extends AuthState {
  /// Empty if the saved login has no readable name.
  final String name;

  /// Null if the saved login is from before logins carried it.
  final int? userId;

  /// Whether they confirmed a college email.
  final bool isStudent;
  AuthAuthenticated(this.name, this.userId, {this.isStudent = false});
}

/// A sign-up code is on its way to [email].
class AuthCodeSent extends AuthState {
  final String email;

  /// Tells the server which sign-up a code belongs to.
  final String token;
  AuthCodeSent(this.email, this.token);
}
class AuthUnauthenticated extends AuthState {}
class AuthError extends AuthState {
  final String message;
  AuthError(this.message);
}