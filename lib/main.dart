import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'app/router/app_router.dart';
import 'app/theme/app_theme.dart';
import 'features/account/presentation/change_password_screen.dart';
import 'features/authentication/presentation/screens/force_password_change_screen.dart';
import 'features/authentication/presentation/screens/login_screen.dart';
import 'features/authentication/presentation/screens/mfa_enrollment_screen.dart';
import 'features/authentication/presentation/screens/splash_screen.dart';
import 'features/authentication/presentation/screens/totp_verification_screen.dart';
import 'features/authentication/presentation/viewmodels/auth_notifier.dart';
import 'features/dashboard/presentation/screens/dashboard_screen.dart';
import 'features/security/presentation/security_mfa_screen.dart';
import 'features/users/presentation/create_user_screen.dart';
import 'features/administration/presentation/administration_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: HortigenApp()));
}

class HortigenApp extends ConsumerStatefulWidget {
  const HortigenApp({super.key});

  @override
  ConsumerState<HortigenApp> createState() => _HortigenAppState();
}

class _HortigenAppState extends ConsumerState<HortigenApp> {
  final _authChangeNotifier = ValueNotifier<int>(0);
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = buildAppRouter(
      authListenable: _authChangeNotifier,
      getCurrentStatus: () => ref.read(authProvider).status,
      splashScreen: const SplashScreen(),
      loginScreen: const LoginScreen(),
      forcePasswordScreen: const ForcePasswordChangeScreen(),
      mfaEnrollmentScreen: const MfaEnrollmentScreen(),
      mfaVerifyScreen: const TotpVerificationScreen(),
      dashboardScreen: const DashboardScreen(),
      createUserScreen: const CreateUserScreen(),
      administrationScreen: const AdministrationScreen(),
      changePasswordScreen: const ChangePasswordScreen(),
      securityScreen: const SecurityMfaScreen(),
    );
    Future.microtask(() => ref.read(authProvider.notifier).initializeSession());
  }

  @override
  void dispose() {
    _authChangeNotifier.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (_, _) => _authChangeNotifier.value++);
    return MaterialApp.router(
      title: 'HORTIGEN',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
    );
  }
}