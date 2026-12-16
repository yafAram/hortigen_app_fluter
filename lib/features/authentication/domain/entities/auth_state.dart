import 'package:equatable/equatable.dart';

enum AuthStatus {
  initializing,
  unauthenticated,
  submittingCredentials,
  requiresPasswordChange,
  requiresMfaEnrollment,
  awaitingMfa,
  verifyingMfa,
  authenticated,
  refreshingSession,
  loggingOut,
  sessionExpired,
  authenticationError,
}

class AuthState extends Equatable {
  const AuthState({
    required this.status,
    this.challengeToken,
    this.userId,
    this.sessionId,
    this.userEmail,
    this.errorMessage,
    this.requestId,
  });

  const AuthState.initial() : this(status: AuthStatus.initializing);

  final AuthStatus status;
  final String? challengeToken;
  final String? userId;
  final String? sessionId;
  final String? userEmail;
  final String? errorMessage;
  final String? requestId;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  AuthState copyWith({
    AuthStatus? status,
    String? challengeToken,
    bool clearChallenge = false,
    String? userId,
    String? sessionId,
    String? userEmail,
    String? errorMessage,
    bool clearError = false,
    String? requestId,
  }) {
    return AuthState(
      status: status ?? this.status,
      challengeToken: clearChallenge ? null : (challengeToken ?? this.challengeToken),
      userId: userId ?? this.userId,
      sessionId: sessionId ?? this.sessionId,
      userEmail: userEmail ?? this.userEmail,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      requestId: clearError ? null : (requestId ?? this.requestId),
    );
  }

  @override
  List<Object?> get props => [status, challengeToken, userId, sessionId, userEmail, errorMessage, requestId];
}