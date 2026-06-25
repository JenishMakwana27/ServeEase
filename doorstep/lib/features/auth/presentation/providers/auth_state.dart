import '../../domain/entities/user_entity.dart';

abstract class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

class AuthVerificationSent extends AuthState {
  final String verificationId;
  final String phoneNumber;

  const AuthVerificationSent({required this.verificationId, required this.phoneNumber});
}

class AuthAuthenticated extends AuthState {
  final UserEntity user;
  final String token;

  const AuthAuthenticated({required this.user, required this.token});
}

class AuthError extends AuthState {
  final String message;

  const AuthError(this.message);
}
