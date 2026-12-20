sealed class AuthState {}

final class AuthInitial extends AuthState {}

final class AuthLoading extends AuthState {}

final class AuthBiometricLocked extends AuthState {
  final String username;
  final String? errorMessage;

  AuthBiometricLocked({
    required this.username,
    this.errorMessage,
  });
}

final class AuthAuthenticated extends AuthState {
  final String username;
  final String? tokenPreview;
  final bool biometricFallbackUsed;

  AuthAuthenticated({
    required this.username,
    this.tokenPreview,
    this.biometricFallbackUsed = false,
  });
}

final class AuthUnauthenticated extends AuthState {
  final String? message;

  AuthUnauthenticated({this.message});
}
