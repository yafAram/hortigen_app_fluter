import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/components/hortigen_button.dart';
import '../../../../shared/components/hortigen_error_banner.dart';
import '../../../../shared/components/hortigen_text_field.dart';
import '../../domain/entities/auth_state.dart';
import '../viewmodels/auth_notifier.dart';

class ForcePasswordChangeScreen extends ConsumerStatefulWidget {
  const ForcePasswordChangeScreen({super.key});

  @override
  ConsumerState<ForcePasswordChangeScreen> createState() =>
      _ForcePasswordChangeScreenState();
}

class _ForcePasswordChangeScreenState
    extends ConsumerState<ForcePasswordChangeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _newPassController = TextEditingController();
  final _confirmPassController = TextEditingController();

  @override
  void dispose() {
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await ref
        .read(authProvider.notifier)
        .completeMandatoryPasswordChange(newPassword: _newPassController.text);
    _newPassController.clear();
    _confirmPassController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoading = authState.status == AuthStatus.submittingCredentials;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Actualiza tu contraseña inicial',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Por seguridad, define una contraseña definitiva de al menos 12 caracteres antes de configurar tu autenticador.',
                        ),
                        const SizedBox(height: 20),
                        if (authState.errorMessage != null) ...[
                          HortigenMessageBanner(
                            message: authState.errorMessage!,
                            requestId: authState.requestId,
                          ),
                          const SizedBox(height: 16),
                        ],
                        HortigenTextField(
                          label: 'Nueva contraseña',
                          controller: _newPassController,
                          isPassword: true,
                          validator: Validators.strongPassword,
                          enabled: !isLoading,
                        ),
                        const SizedBox(height: 16),
                        HortigenTextField(
                          label: 'Confirmar nueva contraseña',
                          controller: _confirmPassController,
                          isPassword: true,
                          validator: (v) => Validators.confirmPassword(
                            v,
                            _newPassController.text,
                          ),
                          enabled: !isLoading,
                        ),
                        const SizedBox(height: 24),
                        HortigenPrimaryButton(
                          label: 'Guardar y continuar',
                          isLoading: isLoading,
                          onPressed: _submit,
                        ),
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