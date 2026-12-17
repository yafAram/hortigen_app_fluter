import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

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

Page<void> _animatedPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 170),
    reverseTransitionDuration: const Duration(milliseconds: 140),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      // Respect the OS reduce-motion setting, especially on older devices.
      if (MediaQuery.of(context).disableAnimations) return child;

      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final slide = Tween<Offset>(
        begin: const Offset(0.025, 0),
        end: Offset.zero,
      ).animate(curved);

      return FadeTransition(
        opacity: curved,
        child: SlideTransition(position: slide, child: child),
      );
    },
  );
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
      final location = state.matchedLocation;

      if (status == AuthStatus.initializing) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }
      if (status == AuthStatus.requiresPasswordChange) {
        return location == AppRoutes.forcePasswordChange
            ? null
            : AppRoutes.forcePasswordChange;
      }
      if (status == AuthStatus.requiresMfaEnrollment) {
        return location == AppRoutes.mfaEnrollment
            ? null
            : AppRoutes.mfaEnrollment;
      }
      if (status == AuthStatus.awaitingMfa ||
          status == AuthStatus.verifyingMfa) {
        return location == AppRoutes.mfaVerify ? null : AppRoutes.mfaVerify;
      }

      if (status == AuthStatus.authenticated) {
        const authenticationRoutes = {
          AppRoutes.splash,
          AppRoutes.login,
          AppRoutes.forcePasswordChange,
          AppRoutes.mfaEnrollment,
          AppRoutes.mfaVerify,
        };
        return authenticationRoutes.contains(location)
            ? AppRoutes.dashboard
            : null;
      }

      return location == AppRoutes.login ? null : AppRoutes.login;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        pageBuilder: (context, state) => _animatedPage(state, splashScreen),
      ),
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (context, state) => _animatedPage(state, loginScreen),
      ),
      GoRoute(
        path: AppRoutes.forcePasswordChange,
        pageBuilder: (context, state) =>
            _animatedPage(state, forcePasswordScreen),
      ),
      GoRoute(
        path: AppRoutes.mfaEnrollment,
        pageBuilder: (context, state) =>
            _animatedPage(state, mfaEnrollmentScreen),
      ),
      GoRoute(
        path: AppRoutes.mfaVerify,
        pageBuilder: (context, state) => _animatedPage(state, mfaVerifyScreen),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        pageBuilder: (context, state) => _animatedPage(state, dashboardScreen),
      ),
      GoRoute(
        path: AppRoutes.createUser,
        pageBuilder: (context, state) => _animatedPage(state, createUserScreen),
      ),
      GoRoute(
        path: AppRoutes.changePassword,
        pageBuilder: (context, state) =>
            _animatedPage(state, changePasswordScreen),
      ),
      GoRoute(
        path: AppRoutes.security,
        pageBuilder: (context, state) => _animatedPage(state, securityScreen),
      ),
      GoRoute(
        path: AppRoutes.administration,
        pageBuilder: (context, state) =>
            _animatedPage(state, administrationScreen),
      ),
    ],
  );
}
