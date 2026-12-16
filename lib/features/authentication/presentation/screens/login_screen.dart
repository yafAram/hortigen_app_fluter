import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/components/hortigen_button.dart';
import '../../../../shared/components/hortigen_error_banner.dart';
import '../../../../shared/components/hortigen_text_field.dart';
import '../../domain/entities/auth_state.dart';
import '../viewmodels/auth_notifier.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await ref.read(authProvider.notifier).login(
          email: _emailController.text,
          password: _passwordController.text,
        );
    _passwordController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoading = authState.status == AuthStatus.submittingCredentials ||
        authState.status == AuthStatus.refreshingSession;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(
                          Icons.eco_rounded,
                          size: 48,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'HORTIGEN',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Inicia sesión para continuar',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Si tu dispositivo no tiene biometría disponible, se solicitará el código TOTP después de tu contraseña.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 24),
                        if (authState.errorMessage != null) ...[
                          HortigenMessageBanner(
                            message: authState.errorMessage!,
                            requestId: authState.requestId,
                          ),
                          const SizedBox(height: 20),
                        ],
                        HortigenTextField(
                          label: 'Correo electrónico',
                          controller: _emailController,
                          hintText: 'usuario@hortigen.local',
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: Validators.email,
                          enabled: !isLoading,
                        ),
                        const SizedBox(height: 18),
                        HortigenTextField(
                          label: 'Contraseña',
                          controller: _passwordController,
                          hintText: '••••••••••••',
                          isPassword: true,
                          textInputAction: TextInputAction.done,
                          validator: Validators.requiredPassword,
                          enabled: !isLoading,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                        const SizedBox(height: 24),
                        HortigenPrimaryButton(
                          label: 'Iniciar sesión',
                          isLoading: isLoading,
                          onPressed: _submit,
                        ),
                        if (authState.canUseBiometricUnlock) ...[
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 52,
                            child: OutlinedButton.icon(
                              onPressed: isLoading
                                  ? null
                                  : () => ref
                                      .read(authProvider.notifier)
                                      .unlockWithFingerprint(),
                              icon: const Icon(Icons.fingerprint, size: 24),
                              label: const Text(
                                'Ingresar con biometría',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}