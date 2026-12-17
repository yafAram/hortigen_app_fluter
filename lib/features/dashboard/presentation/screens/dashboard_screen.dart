import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/di/providers.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../shared/components/hortigen_responsive_scaffold.dart';
import '../../../authentication/presentation/viewmodels/auth_notifier.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  late final Future<Map<String, dynamic>> _claimsFuture;

  @override
  void initState() {
    super.initState();
    // Read the secure token once per dashboard instance, not on every rebuild.
    _claimsFuture = _loadClaims();
  }

  Future<Map<String, dynamic>> _loadClaims() async {
    final token = await ref.read(tokenStorageProvider).getAccessToken();
    if (token == null || token.isEmpty) return const {};

    try {
      final parts = token.split('.');
      if (parts.length != 3) return const {};
      return jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      ) as Map<String, dynamic>;
    } catch (_) {
      return const {};
    }
  }

  void _openRoute(String route) {
    if (route == AppRoutes.dashboard) return;
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return FutureBuilder<Map<String, dynamic>>(
      future: _claimsFuture,
      builder: (context, snapshot) {
        final claims = snapshot.data ?? const <String, dynamic>{};
        final permissions = (claims['permissions'] as List? ?? [])
            .map((value) => value.toString())
            .toSet();
        final roles = (claims['roles'] as List? ?? [])
            .map((value) => value.toString())
            .toList(growable: false);

        final canCreateUsers = permissions.contains('users.create');
        final canAdmin = permissions.any((permission) => const {
              'users.read',
              'users.create',
              'users.update',
              'users.suspend',
              'roles.read',
              'roles.create',
              'roles.assign',
              'roles.revoke',
              'organization.read',
              'organization.manage',
              'organization.assign',
            }.contains(permission));

        final navItems = <NavDestinationItem>[
          const NavDestinationItem(
            label: 'Inicio',
            icon: Icons.dashboard_outlined,
            route: AppRoutes.dashboard,
          ),
          if (canCreateUsers)
            const NavDestinationItem(
              label: 'Crear usuario',
              icon: Icons.person_add_outlined,
              route: AppRoutes.createUser,
            ),
          if (canAdmin)
            const NavDestinationItem(
              label: 'Administración',
              icon: Icons.admin_panel_settings_outlined,
              route: AppRoutes.administration,
            ),
          const NavDestinationItem(
            label: 'Seguridad MFA',
            icon: Icons.security_outlined,
            route: AppRoutes.security,
          ),
          const NavDestinationItem(
            label: 'Cambiar contraseña',
            icon: Icons.lock_reset_outlined,
            route: AppRoutes.changePassword,
          ),
        ];

        return HortigenResponsiveScaffold(
          title: 'HORTIGEN',
          currentRoute: AppRoutes.dashboard,
          destinations: navItems,
          onNavigate: _openRoute,
          onLogout: () => ref.read(authProvider.notifier).logout(),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                builder: (context, progress, child) => Opacity(
                  opacity: progress,
                  child: Transform.translate(
                    offset: Offset(0, 10 * (1 - progress)),
                    child: child,
                  ),
                ),
                child: Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Icon(
                          Icons.eco_rounded,
                          size: 36,
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Panel de control',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onPrimaryContainer,
                                    ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Acceso centralizado a las herramientas habilitadas para tu cuenta.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onPrimaryContainer,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.verified_user_outlined),
                          const SizedBox(width: 9),
                          Text(
                            'Tu sesión',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (auth.userEmail?.isNotEmpty == true)
                        _InfoRow(label: 'Correo', value: auth.userEmail!),
                      if (auth.userId?.isNotEmpty == true)
                        _InfoRow(label: 'ID de usuario', value: auth.userId!),
                      if (auth.sessionId?.isNotEmpty == true)
                        _InfoRow(label: 'ID de sesión', value: auth.sessionId!),
                      const SizedBox(height: 4),
                      if (snapshot.connectionState == ConnectionState.waiting)
                        const SizedBox(
                          height: 22,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        )
                      else
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: roles.isEmpty
                              ? const [Chip(label: Text('Sin rol asignado'))]
                              : roles.map((role) => Chip(label: Text(role))).toList(),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Accesos disponibles',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  if (canCreateUsers)
                    _QuickActionCard(
                      icon: Icons.person_add_alt_1_outlined,
                      title: 'Crear usuario',
                      subtitle: 'Registrar una cuenta bajo tu alcance',
                      onTap: () => _openRoute(AppRoutes.createUser),
                    ),
                  if (canAdmin)
                    _QuickActionCard(
                      icon: Icons.admin_panel_settings_outlined,
                      title: 'Administración API',
                      subtitle: 'Usuarios, roles, organización y pruebas',
                      onTap: () => _openRoute(AppRoutes.administration),
                    ),
                  _QuickActionCard(
                    icon: Icons.verified_user_outlined,
                    title: 'Seguridad MFA',
                    subtitle: 'Información de los mecanismos de acceso',
                    onTap: () => _openRoute(AppRoutes.security),
                  ),
                  _QuickActionCard(
                    icon: Icons.password_outlined,
                    title: 'Cambiar contraseña',
                    subtitle: 'Consultar el proceso de actualización',
                    onTap: () => _openRoute(AppRoutes.changePassword),
                  ),
                ],
              ),
              if (!canAdmin)
                const Padding(
                  padding: EdgeInsets.only(top: 18),
                  child: Text(
                    'Tu cuenta muestra únicamente las funciones habilitadas por tus permisos. Para solicitar acceso adicional, contacta al administrador correspondiente.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            SelectableText(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      );
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 280,
        child: Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 28, color: AppColors.primary),
                  const SizedBox(height: 10),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(fontSize: 13.5)),
                ],
              ),
            ),
          ),
        ),
      );
}
