import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/di/providers.dart';
import '../../../../app/config/app_config.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/security/token_storage.dart';
import '../../data/models/auth_dtos.dart';
import '../../domain/entities/auth_state.dart';

class ExtendedAuthState extends AuthState {
  const ExtendedAuthState({
    required super.status,
    super.challengeToken,
    super.userId,
    super.sessionId,
    super.userEmail,
    super.errorMessage,
    super.requestId,
    this.enrollmentData,
    this.externalAuthenticatorOpened = false,
    this.canUseBiometricUnlock = false,
  });

  const ExtendedAuthState.initial()
      : enrollmentData = null,
        externalAuthenticatorOpened = false,
        canUseBiometricUnlock = false,
        super(status: AuthStatus.initializing);

  final TotpEnrollmentDto? enrollmentData;
  final bool externalAuthenticatorOpened;
  final bool canUseBiometricUnlock;

  @override
  ExtendedAuthState copyWith({
    AuthStatus? status,
    String? challengeToken,
    bool clearChallenge = false,
    String? userId,
    String? sessionId,
    String? userEmail,
    String? errorMessage,
    bool clearError = false,
    String? requestId,
    TotpEnrollmentDto? enrollmentData,
    bool clearEnrollment = false,
    bool? externalAuthenticatorOpened,
    bool? canUseBiometricUnlock,
  }) {
    return ExtendedAuthState(
      status: status ?? this.status,
      challengeToken: clearChallenge ? null : (challengeToken ?? this.challengeToken),
      userId: userId ?? this.userId,
      sessionId: sessionId ?? this.sessionId,
      userEmail: userEmail ?? this.userEmail,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      requestId: clearError ? null : (requestId ?? this.requestId),
      enrollmentData: clearEnrollment ? null : (enrollmentData ?? this.enrollmentData),
      externalAuthenticatorOpened: externalAuthenticatorOpened ?? this.externalAuthenticatorOpened,
      canUseBiometricUnlock: canUseBiometricUnlock ?? this.canUseBiometricUnlock,
    );
  }
}

class AuthNotifier extends Notifier<ExtendedAuthState> {
  String? _transientEmail;
  String? _transientPassword;

  @override
  ExtendedAuthState build() => const ExtendedAuthState.initial();

  void _clearTransientSecrets() {
    _transientEmail = null;
    _transientPassword = null;
  }

  Future<void> initializeSession() async {
    final storage = ref.read(tokenStorageProvider);
    final biometricService = ref.read(biometricServiceProvider);
    final stored = await storage.getCredentials();
    final hasRefreshToken = stored?.refreshToken != null && stored!.refreshToken!.isNotEmpty;
    final biometricReady = hasRefreshToken && await biometricService.isBiometricAvailable();

    if (biometricReady) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        userId: stored.userId,
        userEmail: stored.userEmail,
        canUseBiometricUnlock: true,
      );
      return;
    }

    // En web la sesión se restaura mediante la cookie HttpOnly.
    if (AppConfig.isWebClient) {
      final recovered = await ref.read(refreshCoordinatorProvider).refreshSession();
      if (recovered) {
        final updated = await storage.getCredentials();
        state = state.copyWith(
          status: AuthStatus.authenticated,
          userId: updated?.userId,
          sessionId: updated?.sessionId,
          userEmail: updated?.userEmail,
          clearError: true,
        );
        return;
      }
    }

    // En móvil/escritorio sin biometría se exige contraseña + TOTP.
    if (hasRefreshToken) await storage.clearAll();
    state = const ExtendedAuthState(
      status: AuthStatus.unauthenticated,
      canUseBiometricUnlock: false,
    );
  }

  Future<void> unlockWithFingerprint() async {
    final biometricService = ref.read(biometricServiceProvider);
    final refreshCoordinator = ref.read(refreshCoordinatorProvider);
    final storage = ref.read(tokenStorageProvider);

    state = state.copyWith(status: AuthStatus.refreshingSession, clearError: true);
    final verified = await biometricService.authenticateWithFingerprint();
    if (!verified) {
      state = state.copyWith(status: AuthStatus.unauthenticated, errorMessage: 'No se pudo verificar la biometría del dispositivo.');
      return;
    }

    final refreshed = await refreshCoordinator.refreshSession();
    if (refreshed) {
      final creds = await storage.getCredentials();
      state = state.copyWith(
        status: AuthStatus.authenticated,
        userId: creds?.userId,
        sessionId: creds?.sessionId,
        userEmail: creds?.userEmail,
        clearError: true,
      );
    } else {
      state = state.copyWith(
        status: AuthStatus.sessionExpired,
        canUseBiometricUnlock: false,
        errorMessage: 'Tu sesión expiró. Inicia sesión con tu contraseña.',
      );
    }
  }

  Future<void> login({required String email, required String password}) async {
    final remote = ref.read(authRemoteDataSourceProvider);
    state = state.copyWith(status: AuthStatus.submittingCredentials, userEmail: email.trim(), clearError: true);
    try {
      final challenge = await remote.login(email: email, password: password);
      _transientEmail = email.trim();
      _transientPassword = password;
      await _routeByChallenge(challenge);
    } on AppException catch (e) {
      _clearTransientSecrets();
      state = state.copyWith(status: AuthStatus.authenticationError, errorMessage: e.userMessage, requestId: e.requestId);
    }
  }

  Future<void> _routeByChallenge(LoginChallengeDto challenge) async {
    switch (challenge.challengeType) {
      case ChallengeType.passwordChangeRequired:
        state = state.copyWith(status: AuthStatus.requiresPasswordChange, challengeToken: challenge.challengeToken, clearError: true);
      case ChallengeType.mfaEnrollment:
        state = state.copyWith(status: AuthStatus.requiresMfaEnrollment, challengeToken: challenge.challengeToken, clearError: true);
        await _autoStartTotpEnrollment(challenge.challengeToken);
      case ChallengeType.loginMfa:
        state = state.copyWith(status: AuthStatus.awaitingMfa, challengeToken: challenge.challengeToken, clearEnrollment: true, clearError: true);
      case ChallengeType.unknown:
        _clearTransientSecrets();
        state = state.copyWith(status: AuthStatus.authenticationError, errorMessage: 'Tipo de desafío de autenticación no reconocido.');
    }
  }

  void proceedToMandatoryPasswordChange() {
    if (state.challengeToken != null) {
      state = state.copyWith(status: AuthStatus.requiresPasswordChange, clearError: true);
    }
  }

  Future<void> completeMandatoryPasswordChange({required String newPassword}) async {
    final remote = ref.read(authRemoteDataSourceProvider);
    final token = state.challengeToken;
    final email = _transientEmail;
    if (token == null || email == null) {
      state = state.copyWith(status: AuthStatus.unauthenticated);
      return;
    }

    state = state.copyWith(status: AuthStatus.submittingCredentials, clearError: true);
    try {
      final nextChallenge = await remote.changePasswordWithChallenge(challengeToken: token, newPassword: newPassword);
      _transientPassword = newPassword;
      if (nextChallenge != null) {
        await _routeByChallenge(nextChallenge);
      } else {
        final freshChallenge = await remote.login(email: email, password: newPassword);
        await _routeByChallenge(freshChallenge);
      }
    } on AppException catch (e) {
      state = state.copyWith(status: AuthStatus.requiresPasswordChange, errorMessage: e.userMessage, requestId: e.requestId);
    }
  }

  Future<void> _autoStartTotpEnrollment(String challengeToken) async {
    final remote = ref.read(authRemoteDataSourceProvider);
    final totpLauncher = ref.read(totpLauncherServiceProvider);
    try {
      final enrollment = await remote.startTotpEnrollment(challengeToken: challengeToken);
      final openedApp = await totpLauncher.launchAuthenticatorIfMobile(enrollment.provisioningUri);
      state = state.copyWith(
        status: AuthStatus.requiresMfaEnrollment,
        challengeToken: challengeToken,
        enrollmentData: enrollment,
        externalAuthenticatorOpened: openedApp,
        clearError: true,
      );
    } on AppException catch (e) {
      state = state.copyWith(status: AuthStatus.authenticationError, errorMessage: e.userMessage, requestId: e.requestId);
    }
  }

  Future<void> confirmTotpEnrollmentAndRelogin(String totpCode) async {
    final remote = ref.read(authRemoteDataSourceProvider);
    final token = state.challengeToken;
    final email = _transientEmail;
    final password = _transientPassword;
    if (token == null || email == null || password == null) {
      state = state.copyWith(status: AuthStatus.unauthenticated);
      return;
    }

    state = state.copyWith(status: AuthStatus.verifyingMfa, clearError: true);
    try {
      await remote.verifyTotpEnrollment(challengeToken: token, code: totpCode);
      final loginChallenge = await remote.login(email: email, password: password);
      _clearTransientSecrets();
      await _routeByChallenge(loginChallenge);
    } on AppException catch (e) {
      state = state.copyWith(status: AuthStatus.requiresMfaEnrollment, errorMessage: e.userMessage, requestId: e.requestId);
    }
  }

  Future<void> verifyLoginTotp(String code) async {
    final remote = ref.read(authRemoteDataSourceProvider);
    final storage = ref.read(tokenStorageProvider);
    final token = state.challengeToken;
    if (token == null) return;

    state = state.copyWith(status: AuthStatus.verifyingMfa, clearError: true);
    try {
      final session = await remote.verifyLoginTotp(challengeToken: token, code: code);
      await storage.saveCredentials(
        SessionCredentials(
          accessToken: session.accessToken,
          refreshToken: session.refreshToken,
          sessionId: session.sessionId,
          userId: session.userId,
          userEmail: state.userEmail,
        ),
      );
      _clearTransientSecrets();
      state = state.copyWith(
        status: AuthStatus.authenticated,
        userId: session.userId,
        sessionId: session.sessionId,
        clearChallenge: true,
        clearEnrollment: true,
        clearError: true,
      );
    } on AppException catch (e) {
      state = state.copyWith(status: AuthStatus.awaitingMfa, errorMessage: e.userMessage, requestId: e.requestId);
    }
  }

  void cancelChallengeToLogin() {
    _clearTransientSecrets();
    state = const ExtendedAuthState(status: AuthStatus.unauthenticated);
  }

  void markSessionExpired() {
    _clearTransientSecrets();
    state = const ExtendedAuthState(status: AuthStatus.sessionExpired, errorMessage: 'Tu sesión ha expirado. Vuelve a iniciar sesión.');
  }

  Future<void> logout() async {
    final remote = ref.read(authRemoteDataSourceProvider);
    final storage = ref.read(tokenStorageProvider);
    state = state.copyWith(status: AuthStatus.loggingOut);
    try {
      await remote.logout();
    } catch (_) {
    } finally {
      _clearTransientSecrets();
      await storage.clearAll();
      state = const ExtendedAuthState(status: AuthStatus.unauthenticated);
    }
  }
}

final authProvider = NotifierProvider<AuthNotifier, ExtendedAuthState>(AuthNotifier.new);