import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/di/providers.dart';
import '../../../app/router/app_router.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/components/hortigen_button.dart';
import '../../../shared/components/hortigen_error_banner.dart';
import '../../../shared/components/hortigen_responsive_scaffold.dart';
import '../../../shared/components/hortigen_text_field.dart';
import '../../authentication/presentation/viewmodels/auth_notifier.dart';

class CreateUserScreen extends ConsumerStatefulWidget {
  const CreateUserScreen({super.key});

  @override
  ConsumerState<CreateUserScreen> createState() => _CreateUserScreenState();
}

class _CreateUserScreenState extends ConsumerState<CreateUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _tempPassController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;
  String? _requestId;
  String? _successMessage;
  late Future<bool> _permissionFuture;

  @override
  void initState() {
    super.initState();
    _permissionFuture = _canCreateUsers();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    _tempPassController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _requestId = null;
      _successMessage = null;
    });

    try {
      final created = await ref.read(usersRepositoryProvider).createUser(
            email: _emailController.text,
            displayName: _nameController.text,
            temporaryPassword: _tempPassController.text,
          );

      _emailController.clear();
      _nameController.clear();
      _tempPassController.clear();

      setState(() {
        _successMessage =
            'Usuario ${created.email} creado correctamente (ID: ${created.userId}).';
      });
    } on AppException catch (e) {
      setState(() {
        _errorMessage = e.userMessage;
        _requestId = e.requestId;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<bool> _canCreateUsers() async {
    final token = await ref.read(tokenStorageProvider).getAccessToken();
    if (token == null) return false;
    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1])))) as Map<String, dynamic>;
      final permissions = (payload['permissions'] as List? ?? []).map((e) => e.toString());
      return permissions.contains('users.create');
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return HortigenResponsiveScaffold(
      title: 'Crear Usuario',
      currentRoute: AppRoutes.createUser,
      destinations: const [
        NavDestinationItem(label: 'Inicio', icon: Icons.dashboard_outlined, route: AppRoutes.dashboard),
        NavDestinationItem(label: 'Seguridad MFA', icon: Icons.security_outlined, route: AppRoutes.security),
        NavDestinationItem(label: 'Cambiar contraseña', icon: Icons.lock_reset_outlined, route: AppRoutes.changePassword),
      ],
      onNavigate: (route) => context.push(route),
      onLogout: () => ref.read(authProvider.notifier).logout(),
      body: FutureBuilder<bool>(
        future: _permissionFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (snapshot.data != true) {
            return const Center(child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No tienes el permiso users.create. Solicita acceso al administrador.'),
            ));
          }
          return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Registrar nueva cuenta',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'El usuario deberá completar su verificación TOTP en su primer inicio de sesión.',
                    ),
                    const SizedBox(height: 20),
                    if (_errorMessage != null) ...[
                      HortigenMessageBanner(
                        message: _errorMessage!,
                        requestId: _requestId,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_successMessage != null) ...[
                      HortigenMessageBanner(
                        message: _successMessage!,
                        isError: false,
                      ),
                      const SizedBox(height: 16),
                    ],
                    HortigenTextField(
                      label: 'Correo electrónico',
                      controller: _emailController,
                      hintText: 'nuevo.usuario@hortigen.local',
                      keyboardType: TextInputType.emailAddress,
                      validator: Validators.email,
                      enabled: !_isLoading,
                    ),
                    const SizedBox(height: 16),
                    HortigenTextField(
                      label: 'Nombre visible',
                      controller: _nameController,
                      hintText: 'Nombre completo del usuario',
                      validator: (v) =>
                          Validators.requiredField(v, 'nombre visible'),
                      enabled: !_isLoading,
                    ),
                    const SizedBox(height: 16),
                    HortigenTextField(
                      label: 'Contraseña temporal (mín. 12 caracteres)',
                      controller: _tempPassController,
                      isPassword: true,
                      validator: Validators.strongPassword,
                      enabled: !_isLoading,
                    ),
                    const SizedBox(height: 24),
                    HortigenPrimaryButton(
                      label: 'Crear usuario',
                      isLoading: _isLoading,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
          );
        },
      ),
    );
  }
}