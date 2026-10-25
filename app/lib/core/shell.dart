import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../design/tokens.dart';
import '../l10n/app_localizations.dart';

/// Bottom navigation shell. The path comes first so a new user is led step by step;
/// Explore holds every place and mode for those who would rather choose themselves.
class AppShell extends StatelessWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  static const List<String> _paths = [
    '/journey',
    '/home',
    '/battles',
    '/profile',
  ];

  int _indexFor(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final index = _paths.indexWhere(location.startsWith);
    return index < 0 ? 0 : index;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    // The bar floats by its margins and shadow only. Letting pages scroll underneath
    // it (extendBody) would hide the last items of every list that sets its own
    // padding, which most feature screens do.
    return Scaffold(
      body: child,
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(
            AppSpacing.sm + 4, 0, AppSpacing.sm + 4, AppSpacing.sm + 4),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            borderRadius: AppRadius.pill,
            boxShadow: AppShadows.floating,
          ),
          child: ClipRRect(
            borderRadius: AppRadius.pill,
            child: NavigationBar(
              selectedIndex: _indexFor(context),
              onDestinationSelected: (i) => context.go(_paths[i]),
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.route_outlined),
                  selectedIcon: const Icon(Icons.route),
                  label: l10n.navJourney,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.museum_outlined),
                  selectedIcon: const Icon(Icons.museum),
                  label: l10n.navExplore,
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
          ),
        ),
      ),
    );
  }
}
