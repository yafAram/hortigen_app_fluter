import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/app_router.dart';

class ChangePasswordScreen extends StatelessWidget {
  const ChangePasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Regresar',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.dashboard),
        ),
        title: const Text('Contraseña de la cuenta'),
      ),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Card(child: Padding(padding: const EdgeInsets.all(22), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Icon(Icons.lock_outline, size: 36),
            SizedBox(height: 12),
            Text('Cambio de contraseña', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('La versión 0.4.1 de HORTIGEN Auth expone el cambio de contraseña únicamente mediante challengeToken durante el flujo de cambio obligatorio del inicio de sesión. No existe un endpoint para cambiarla desde una sesión autenticada proporcionando la contraseña actual.'),
            SizedBox(height: 8),
            Text('No se ha conectado un formulario que enviaría un contrato incompatible con el backend. El cambio obligatorio inicial continúa disponible en el flujo de autenticación.', style: TextStyle(color: Colors.grey)),
          ],
        ))),
      ]),
    );
  }
}
