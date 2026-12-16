import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/components/hortigen_button.dart';
import '../../../../shared/components/hortigen_error_banner.dart';
import '../../../../shared/components/hortigen_text_field.dart';
import '../../domain/entities/auth_state.dart';
import '../viewmodels/auth_notifier.dart';

class TotpVerificationScreen extends ConsumerStatefulWidget {
  const TotpVerificationScreen({super.key});

  @override
  ConsumerState<TotpVerificationScreen> createState() =>
      _TotpVerificationScreenState();
}

class _TotpVerificationScreenState
    extends ConsumerState<TotpVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await ref.read(authProvider.notifier).verifyLoginTotp(_codeController.text);
    _codeController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isLoading = authState.status == AuthStatus.verifyingMfa;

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
                        Text(
                          'Verificación de identidad',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Introduce el código de 6 dígitos generado por tu aplicación autenticadora.',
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
                          label: 'Código de verificación',
                          controller: _codeController,
                          hintText: '000000',
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          validator: Validators.totpCode,
                          enabled: !isLoading,
                          onFieldSubmitted: (_) => _verify(),
                        ),
                        const SizedBox(height: 24),
                        HortigenPrimaryButton(
                          label: 'Verificar',
                          isLoading: isLoading,
                          onPressed: _verify,
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: isLoading
                              ? null
                              : () => ref
                                  .read(authProvider.notifier)
                                  .cancelChallengeToLogin(),
                          child: const Text('Regresar al inicio de sesión'),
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