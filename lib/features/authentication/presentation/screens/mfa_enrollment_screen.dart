import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../app/config/app_config.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/components/hortigen_button.dart';
import '../../../../shared/components/hortigen_error_banner.dart';
import '../../../../shared/components/hortigen_text_field.dart';
import '../../domain/entities/auth_state.dart';
import '../viewmodels/auth_notifier.dart';

class MfaEnrollmentScreen extends ConsumerStatefulWidget {
  const MfaEnrollmentScreen({super.key});

  @override
  ConsumerState<MfaEnrollmentScreen> createState() =>
      _MfaEnrollmentScreenState();
}

class _MfaEnrollmentScreenState extends ConsumerState<MfaEnrollmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _confirmEnrollment() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await ref
        .read(authProvider.notifier)
        .confirmTotpEnrollmentAndRelogin(_codeController.text);
    _codeController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final enrollment = authState.enrollmentData;
    final isLoading = authState.status == AuthStatus.verifyingMfa;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Configurar autenticación en dos pasos',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppConfig.isAndroid &&
                                  authState.externalAuthenticatorOpened
                              ? 'Se abrió tu aplicación autenticadora para agregar HORTIGEN. Regresa aquí e ingresa el código de 6 dígitos.'
                              : 'Escanea este código QR con Google Authenticator o Microsoft Authenticator e ingresa el código generado.',
                        ),
                        const SizedBox(height: 20),
                        if (authState.errorMessage != null) ...[
                          HortigenMessageBanner(
                            message: authState.errorMessage!,
                            requestId: authState.requestId,
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (enrollment == null)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 32),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else ...[
                          if (!AppConfig.isAndroid ||
                              !authState.externalAuthenticatorOpened)
                            Center(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: QrImageView(
                                  data: enrollment.provisioningUri,
                                  version: QrVersions.auto,
                                  size: 200,
                                  backgroundColor: Colors.white,
                                ),
                              ),
                            ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Clave manual de respaldo:',
                                        style: TextStyle(fontSize: 12.5),
                                      ),
                                      SelectableText(
                                        enrollment.secret,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Copiar clave',
                                  icon: const Icon(Icons.copy_rounded),
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: enrollment.secret),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Clave copiada.'),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          HortigenTextField(
                            label: 'Código de 6 dígitos',
                            controller: _codeController,
                            hintText: '000000',
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            validator: Validators.totpCode,
                            enabled: !isLoading,
                            onFieldSubmitted: (_) => _confirmEnrollment(),
                          ),
                          const SizedBox(height: 20),
                          HortigenPrimaryButton(
                            label: 'Confirmar y activar MFA',
                            isLoading: isLoading,
                            onPressed: _confirmEnrollment,
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: isLoading
                                ? null
                                : () => ref
                                    .read(authProvider.notifier)
                                    .proceedToMandatoryPasswordChange(),
                            child: const Text(
                              '¿Necesitas cambiar primero tu contraseña temporal?',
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