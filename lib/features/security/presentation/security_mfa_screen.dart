
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../../../app/router/app_router.dart';

class SecurityMfaScreen extends ConsumerWidget {
  const SecurityMfaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Regresar',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.dashboard),
        ),
        title: const Text('Seguridad MFA'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Icon(Icons.verified_user_outlined, size: 36),
                  SizedBox(height: 12),
                  Text(
                    'Autenticación multifactor (TOTP)',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'La API HORTIGEN Auth 0.4.1 permite configurar y verificar TOTP durante el desafío inicial de autenticación.',
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Actualmente no existen endpoints para volver a enrolar, consultar o desactivar MFA desde una sesión autenticada.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: FutureBuilder<bool>(
                future: ref
                    .read(biometricServiceProvider)
                    .isBiometricAvailable(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const LinearProgressIndicator();
                  }

                  final available = snapshot.data == true;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.fingerprint, size: 36),
                      const SizedBox(height: 12),
                      const Text(
                        'Biometría del dispositivo',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        available
                            ? 'El dispositivo tiene biometría disponible.'
                            : 'No se detectó biometría compatible. Se solicitarán contraseña y TOTP al iniciar sesión.',
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'La biometría permite desbloquear localmente las credenciales protegidas del dispositivo.',
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
