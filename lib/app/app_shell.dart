import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spendly/app/shell_navigation.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/widgets/app_bottom_nav.dart';
import 'package:spendly/features/goals/presentation/providers/goals_provider.dart';
import 'package:spendly/features/transactions/presentation/pages/add_transaction_page.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  static const _destinations = <_ShellDestination>[
    _ShellDestination(
      path: '/home',
      icon: AppIcons.home,
      label: 'Home',
      activeColor: Color(0xFFA78BFA),
    ),
    _ShellDestination(
      path: '/transactions',
      icon: AppIcons.history,
      label: 'History',
      activeColor: Color(0xFF60A5FA),
    ),
    _ShellDestination(
      path: '/insights',
      icon: AppIcons.analytics,
      label: 'Analytics',
      activeColor: Color(0xFFF472B6),
    ),
    _ShellDestination(
      path: '/budget',
      icon: AppIcons.budget,
      label: 'Budget',
      activeColor: Color(0xFF34D399),
    ),
    _ShellDestination(
      path: '/goals',
      icon: AppIcons.goals,
      label: 'Goals',
      activeColor: Color(0xFFFBBF24),
    ),
  ];

  int _indexForLocation(String location) {
    final index = _destinations.indexWhere(
      (destination) => location.startsWith(destination.path),
    );
    return index < 0 ? 0 : index;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.toString();
    final selectedIndex = _indexForLocation(location);
    final isGoals = location.startsWith('/goals');
    final items = [
      for (final destination in _destinations)
        AppBottomNavItem(
          icon: destination.icon,
          label: destination.label,
          activeColor: destination.activeColor,
        ),
    ];

    return Scaffold(
      extendBody: true,
      body: child,
      bottomNavigationBar: AppBottomNav(
        items: items,
        currentIndex: selectedIndex,
        onTap: (index) => shellGoToTab(context, ref, _destinations[index].path),
        addTooltip: isGoals
            ? 'Create goal or emergency fund'
            : 'Add expense - long-press for type',
        onAdd: () {
          if (isGoals) {
            ref.read(goalsCreateRequestProvider.notifier).state++;
          } else {
            showAddExpenseSheet(context);
          }
        },
        onAddLongPress: isGoals ? null : () => showQuickAddSheet(context),
      ),
    );
  }
}

class _ShellDestination {
  const _ShellDestination({
    required this.path,
    required this.icon,
    required this.label,
    this.activeColor,
  });

  final String path;
  final IconData icon;
  final String label;
  final Color? activeColor;
}
