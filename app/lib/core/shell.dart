import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_localizations.dart';

/// Bottom navigation shell. The Hermitage is reached from Home for now; when more places
/// are added this becomes a map tab rather than a growing list of tabs.
class AppShell extends StatelessWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  static const List<String> _paths = ['/home', '/battles', '/profile'];

  int _indexFor(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final index = _paths.indexWhere(location.startsWith);
    return index < 0 ? 0 : index;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indexFor(context),
        onDestinationSelected: (i) => context.go(_paths[i]),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.museum_outlined),
            selectedIcon: const Icon(Icons.museum),
            label: l10n.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.sports_kabaddi_outlined),
            selectedIcon: const Icon(Icons.sports_kabaddi),
            label: l10n.battlesTitle,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: l10n.navProfile,
          ),
        ],
      ),
    );
  }
}
