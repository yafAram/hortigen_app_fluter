import 'package:material_ui/material_ui.dart';
import '../../app/theme/app_theme.dart';

class NavDestinationItem {
  const NavDestinationItem({
    required this.label,
    required this.icon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final String route;
}

class HortigenResponsiveScaffold extends StatelessWidget {
  const HortigenResponsiveScaffold({
    super.key,
    required this.title,
    required this.currentRoute,
    required this.destinations,
    required this.onNavigate,
    required this.onLogout,
    required this.body,
  });

  final String title;
  final String currentRoute;
  final List<NavDestinationItem> destinations;
  final ValueChanged<String> onNavigate;
  final VoidCallback onLogout;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width > 1024;

    if (isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            Container(
              width: 260,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  right: BorderSide(color: AppColors.border, width: 1),
                ),
              ),
              child: _SidebarContent(
                currentRoute: currentRoute,
                destinations: destinations,
                onNavigate: onNavigate,
                onLogout: onLogout,
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  _TopHeader(
                    title: title,
                    onBack: Navigator.of(context).canPop()
                        ? () => Navigator.of(context).maybePop()
                        : null,
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 960),
                        child: body,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: Navigator.of(context).canPop()
            ? IconButton(
                tooltip: 'Regresar',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : Builder(
                builder: (drawerContext) => IconButton(
                  tooltip: 'Abrir menú',
                  icon: const Icon(Icons.menu_rounded),
                  onPressed: () => Scaffold.of(drawerContext).openDrawer(),
                ),
              ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 19),
        ),
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      drawer: Drawer(
        backgroundColor: AppColors.surface,
        child: Builder(
          builder: (drawerContext) => SafeArea(
            child: _SidebarContent(
              currentRoute: currentRoute,
              destinations: destinations,
              onNavigate: (route) {
                // A drawer is part of Scaffold, not a Navigator route.
                // Close the drawer explicitly so Back does not pop the page.
                Scaffold.of(drawerContext).closeDrawer();
                onNavigate(route);
              },
              onLogout: () {
                Scaffold.of(drawerContext).closeDrawer();
                onLogout();
              },
            ),
          ),
        ),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: body,
        ),
      ),
    );
  }
}

class _TopHeader extends StatelessWidget {
  const _TopHeader({required this.title, this.onBack});
  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
      ),
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          if (onBack != null) ...[
            IconButton(
              tooltip: 'Regresar',
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarContent extends StatelessWidget {
  const _SidebarContent({
    required this.currentRoute,
    required this.destinations,
    required this.onNavigate,
    required this.onLogout,
  });

  final String currentRoute;
  final List<NavDestinationItem> destinations;
  final ValueChanged<String> onNavigate;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          alignment: Alignment.centerLeft,
          child: const Row(
            children: [
              Icon(Icons.eco_rounded, color: AppColors.primary, size: 28),
              SizedBox(width: 10),
              Text(
                'HORTIGEN',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.border),
        const SizedBox(height: 12),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: destinations.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (context, index) {
              final item = destinations[index];
              final selected = currentRoute == item.route;
              return ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                selected: selected,
                selectedTileColor: const Color(0xFFDCFCE7),
                leading: Icon(
                  item.icon,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                ),
                title: Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.primary : AppColors.textPrimary,
                  ),
                ),
                onTap: () => onNavigate(item.route),
              );
            },
          ),
        ),
        const Divider(height: 1, color: AppColors.border),
        Padding(
          padding: const EdgeInsets.all(12),
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            leading: const Icon(Icons.logout_rounded, color: AppColors.error),
            title: const Text(
              'Cerrar sesión',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
                color: AppColors.error,
              ),
            ),
            onTap: onLogout,
          ),
        ),
      ],
    );
  }
}