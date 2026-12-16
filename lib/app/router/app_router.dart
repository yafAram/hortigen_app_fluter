import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../features/authentication/domain/entities/auth_state.dart';

class AppRoutes {
  const AppRoutes._();
  static const splash = '/splash';
  static const login = '/login';
  static const forcePasswordChange = '/onboarding/password';
  static const mfaEnrollment = '/mfa/enroll';
  static const mfaVerify = '/mfa/verify';
  static const dashboard = '/dashboard';
  static const createUser = '/users/create';
  static const changePassword = '/account/password';
  static const security = '/account/security';
  static const administration = '/administration';
}

GoRouter buildAppRouter({
  required Listenable authListenable,
  required AuthStatus Function() getCurrentStatus,
  required Widget splashScreen,
  required Widget loginScreen,
  required Widget forcePasswordScreen,
  required Widget mfaEnrollmentScreen,
  required Widget mfaVerifyScreen,
  required Widget dashboardScreen,
  required Widget createUserScreen,
  required Widget changePasswordScreen,
  required Widget securityScreen,
  required Widget administrationScreen,
}) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: authListenable,
    redirect: (context, state) {
      final status = getCurrentStatus();
      final loc = state.matchedLocation;

      if (status == AuthStatus.initializing) return loc == AppRoutes.splash ? null : AppRoutes.splash;
      if (status == AuthStatus.requiresPasswordChange) return loc == AppRoutes.forcePasswordChange ? null : AppRoutes.forcePasswordChange;
      if (status == AuthStatus.requiresMfaEnrollment) return loc == AppRoutes.mfaEnrollment ? null : AppRoutes.mfaEnrollment;
      if (status == AuthStatus.awaitingMfa || status == AuthStatus.verifyingMfa) return loc == AppRoutes.mfaVerify ? null : AppRoutes.mfaVerify;

      if (status == AuthStatus.authenticated) {
        const authFlowRoutes = {AppRoutes.splash, AppRoutes.login, AppRoutes.forcePasswordChange, AppRoutes.mfaEnrollment, AppRoutes.mfaVerify};
        return authFlowRoutes.contains(loc) ? AppRoutes.dashboard : null;
      }

      return loc == AppRoutes.login ? null : AppRoutes.login;
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => splashScreen),
      GoRoute(path: AppRoutes.login, builder: (_, _) => loginScreen),
      GoRoute(path: AppRoutes.forcePasswordChange, builder: (_, _) => forcePasswordScreen),
      GoRoute(path: AppRoutes.mfaEnrollment, builder: (_, _) => mfaEnrollmentScreen),
      GoRoute(path: AppRoutes.mfaVerify, builder: (_, _) => mfaVerifyScreen),
      GoRoute(path: AppRoutes.dashboard, builder: (_, _) => dashboardScreen),
      GoRoute(path: AppRoutes.createUser, builder: (_, _) => createUserScreen),
      GoRoute(path: AppRoutes.changePassword, builder: (_, _) => changePasswordScreen),
      GoRoute(path: AppRoutes.security, builder: (_, _) => securityScreen),
      GoRoute(path: AppRoutes.administration, builder: (_, _) => administrationScreen),
    ],
  );
}