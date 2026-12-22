abstract class AuthState {}

class AuthInitial extends AuthState {}
class AuthLoading extends AuthState {}
class AuthAuthenticated extends AuthState {
  /// Empty if the saved login has no readable name.
  final String name;

  /// Null if the saved login is from before logins carried it.
  final int? userId;
  AuthAuthenticated(this.name, this.userId);
}
class AuthUnauthenticated extends AuthState {}
class AuthError extends AuthState {
  final String message;
  AuthError(this.message);
}