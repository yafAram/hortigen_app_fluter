import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/di/providers.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/components/hortigen_responsive_scaffold.dart';
import '../../../authentication/presentation/viewmodels/auth_notifier.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Future<Map<String, dynamic>> _claims(WidgetRef ref) async {
    final token = await ref.read(tokenStorageProvider).getAccessToken();
    if (token == null) return {};
    try {
      final parts = token.split('.');
      if (parts.length != 3) return {};
      return jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1])))) as Map<String, dynamic>;
    } catch (_) { return {}; }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    return FutureBuilder<Map<String, dynamic>>(
      future: _claims(ref),
      builder: (context, snapshot) {
        final claims = snapshot.data ?? {};
        final permissions = (claims['permissions'] as List? ?? []).map((e) => e.toString()).toSet();
        final roles = (claims['roles'] as List? ?? []).map((e) => e.toString()).toList();
        final canCreateUsers = permissions.contains('users.create');
        final canAdmin = permissions.any((p) => const {
          'users.read','users.create','users.update','users.suspend','roles.read',
          'roles.create','roles.assign','organization.read','organization.manage','organization.assign',
        }.contains(p));
        final navItems = <NavDestinationItem>[
          const NavDestinationItem(label: 'Inicio', icon: Icons.dashboard_outlined, route: AppRoutes.dashboard),
          if (canCreateUsers) const NavDestinationItem(label: 'Crear usuario', icon: Icons.person_add_outlined, route: AppRoutes.createUser),
          if (canAdmin) const NavDestinationItem(label: 'Administración', icon: Icons.admin_panel_settings_outlined, route: AppRoutes.administration),
          const NavDestinationItem(label: 'Seguridad MFA', icon: Icons.security_outlined, route: AppRoutes.security),
          const NavDestinationItem(label: 'Cambiar contraseña', icon: Icons.lock_reset_outlined, route: AppRoutes.changePassword),
        ];
        return HortigenResponsiveScaffold(
          title: 'Panel principal',
          currentRoute: AppRoutes.dashboard,
          destinations: navItems,
          onNavigate: (route) => context.go(route),
          onLogout: () => ref.read(authProvider.notifier).logout(),
          body: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Card(child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Tu sesión', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  const SizedBox(height: 16),
                  if (auth.userEmail?.isNotEmpty == true) _InfoRow(label: 'Correo', value: auth.userEmail!),
                  if (auth.userId?.isNotEmpty == true) _InfoRow(label: 'ID de usuario', value: auth.userId!),
                  if (auth.sessionId?.isNotEmpty == true) _InfoRow(label: 'ID de sesión', value: auth.sessionId!),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    ...roles.map((r) => Chip(label: Text(r))),
                    if (roles.isEmpty) const Chip(label: Text('Sin rol asignado')),
                  ]),
                ]),
              )),
              const SizedBox(height: 20),
              const Text('Accesos disponibles', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Wrap(spacing: 16, runSpacing: 16, children: [
                if (canCreateUsers) _QuickActionCard(
                  icon: Icons.person_add_alt_1_outlined,
                  title: 'Crear usuario',
                  subtitle: 'Registrar una cuenta dentro de tu alcance',
                  onTap: () => context.go(AppRoutes.createUser),
                ),
                if (canAdmin) _QuickActionCard(
                  icon: Icons.admin_panel_settings_outlined,
                  title: 'Administración y pruebas',
                  subtitle: 'Usuarios, roles, organización y explorador API',
                  onTap: () => context.go(AppRoutes.administration),
                ),
                _QuickActionCard(
                  icon: Icons.verified_user_outlined,
                  title: 'Seguridad MFA',
                  subtitle: 'Consultar y gestionar la seguridad de acceso',
                  onTap: () => context.go(AppRoutes.security),
                ),
                _QuickActionCard(
                  icon: Icons.password_outlined,
                  title: 'Cambiar contraseña',
                  subtitle: 'Actualizar tu credencial de acceso',
                  onTap: () => context.go(AppRoutes.changePassword),
                ),
              ]),
              if (!canAdmin) const Padding(
                padding: EdgeInsets.only(top: 18),
                child: Text('Tu cuenta muestra únicamente las funciones habilitadas por tus permisos. Si necesitas acceso adicional, solicita la asignación correspondiente al administrador.',
                  style: TextStyle(color: AppColors.textSecondary)),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
      const SizedBox(height: 2),
      SelectableText(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
    ]),
  );
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 280,
    child: Card(child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 30, color: AppColors.primary),
        const SizedBox(height: 12),
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(fontSize: 14.5)),
      ])),
    )),
  );
}
