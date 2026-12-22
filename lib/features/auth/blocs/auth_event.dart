abstract class AuthEvent {}


class AuthCheckRequested extends AuthEvent {}


class LoginRequested extends AuthEvent {
  final String email;
  final String password;
  LoginRequested(this.email, this.password);
}


class SignUpRequested extends AuthEvent {
  final String name;
  final String email;
  final String password;
  SignUpRequested(this.name, this.email, this.password);
}


/// The user forgot their password and chose a new one.
class ResetRequested extends AuthEvent {
  final String email;
  final String password;
  ResetRequested(this.email, this.password);
}


/// The user typed the emailed [code]. [token] is from [AuthCodeSent].
class CodeSubmitted extends AuthEvent {
  final String token;
  final String code;
  CodeSubmitted(this.token, this.code);
}


/// The user wants another code.
class CodeRequested extends AuthEvent {
  final String token;
  final String email;
  CodeRequested(this.token, this.email);
}


class LogoutRequested extends AuthEvent {}
