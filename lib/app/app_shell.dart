import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/widgets/app_bottom_nav.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  static const _destinations = <_ShellDestination>[
    _ShellDestination(path: '/home', icon: AppIcons.home, label: 'Home'),
    _ShellDestination(
      path: '/transactions',
      icon: AppIcons.history,
      label: 'History',
    ),
    _ShellDestination(
      path: '/insights',
      icon: AppIcons.analytics,
      label: 'Analytics',
    ),
    _ShellDestination(path: '/budget', icon: AppIcons.budget, label: 'Budget'),
    _ShellDestination(path: '/goals', icon: AppIcons.goals, label: 'Goals'),
  ];

  int _indexForLocation(String location) {
    final index = _destinations.indexWhere(
      (destination) => location.startsWith(destination.path),
    );
    return index < 0 ? 0 : index;
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final selectedIndex = _indexForLocation(location);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = [
      for (final destination in _destinations)
        AppBottomNavItem(
          icon: destination.icon,
          label: destination.label,
          activeColor: destination.activeColor(isDark),
        ),
    ];

    return Scaffold(
      body: child,
      bottomNavigationBar: AppBottomNav(
        items: items,
        currentIndex: selectedIndex,
        onTap: (index) => context.go(_destinations[index].path),
      ),
    );
  }
}

class _ShellDestination {
  const _ShellDestination({
    required this.path,
    required this.icon,
    required this.label,
  });

  final String path;
  final IconData icon;
  final String label;

  Color? activeColor(bool isDark) {
    switch (path) {
      case '/transactions':
        return isDark ? const Color(0xFFF5B83D) : const Color(0xFFC98A0E);
      case '/insights':
        return isDark ? const Color(0xFF8E9BF0) : const Color(0xFF5566C4);
      case '/budget':
        return isDark ? const Color(0xFF3DD07B) : const Color(0xFF1FB85F);
      case '/goals':
        return isDark ? const Color(0xFFA78BFA) : const Color(0xFF8853D6);
      default:
        return null;
    }
  }
}
