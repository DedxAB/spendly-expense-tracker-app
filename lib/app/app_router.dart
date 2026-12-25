import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spendly/app/app_shell.dart';
import 'package:spendly/core/constants/app_enums.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/features/activity/presentation/pages/activity_screen_time_page.dart';
import 'package:spendly/features/categories/presentation/pages/categories_page.dart';
import 'package:spendly/features/cloud_sync/data/repositories/cloud_sync_repository_impl.dart';
import 'package:spendly/features/home/presentation/pages/home_page.dart';
import 'package:spendly/features/insights/presentation/pages/insights_page.dart';
import 'package:spendly/features/lend/presentation/pages/lend_page.dart';
import 'package:spendly/features/lend/presentation/pages/lend_person_detail_page.dart';
import 'package:spendly/features/goals/presentation/pages/goals_page.dart';
import 'package:spendly/features/recurring/presentation/pages/recurring_page.dart';
import 'package:spendly/features/settings/presentation/pages/budget_page.dart';
import 'package:spendly/features/settings/presentation/pages/notifications_page.dart';
import 'package:spendly/features/settings/presentation/pages/settings_page.dart';
import 'package:spendly/features/settings/presentation/pages/app_guide_page.dart';
import 'package:spendly/features/transactions/presentation/pages/add_transaction_page.dart';
import 'package:spendly/features/transactions/presentation/pages/calendar_page.dart';
import 'package:spendly/features/transactions/presentation/pages/transactions_page.dart';
import 'package:spendly/features/user/presentation/pages/profile_onboarding_page.dart';
import 'package:spendly/features/user/presentation/providers/user_profile_provider.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const BootstrapPage(),
      ),
      GoRoute(
        path: '/onboarding/profile',
        builder: (context, state) => const ProfileOnboardingPage(),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/home', builder: (context, state) => const HomePage()),
          GoRoute(
            path: '/transactions',
            builder: (context, state) => const TransactionsPage(),
          ),
          GoRoute(
            path: '/goals',
            builder: (context, state) => const GoalsPage(),
          ),
          GoRoute(
            path: '/budget',
            builder: (context, state) => const BudgetPage(),
          ),
          GoRoute(
            path: '/insights',
            builder: (context, state) => const InsightsPage(),
          ),
        ],
      ),
      GoRoute(
        path: '/transactions/new',
        builder: (context, state) {
          final rawType = state.uri.queryParameters['type'];
          final initialType = switch (rawType) {
            'income' => TransactionType.income,
            'expense' => TransactionType.expense,
            'investment' => TransactionType.investment,
            _ => null,
          };
          return AddTransactionPage(initialType: initialType);
        },
      ),
      GoRoute(
        path: '/calendar',
        builder: (context, state) => const CalendarPage(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: '/settings/guide',
        builder: (context, state) => const AppGuidePage(),
      ),
      GoRoute(
        path: '/activity',
        builder: (context, state) => const ActivityScreenTimePage(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsPage(),
      ),
      GoRoute(
        path: '/categories',
        builder: (context, state) => const CategoriesPage(),
      ),
      GoRoute(
        path: '/recurring',
        builder: (context, state) => const RecurringPage(),
      ),
      GoRoute(path: '/lend', builder: (context, state) => const LendPage()),
      GoRoute(
        path: '/lend/:personId',
        builder: (context, state) {
          final personId = state.pathParameters['personId'] ?? '';
          return LendPersonDetailPage(personId: personId);
        },
      ),
    ],
  );
});

class BootstrapPage extends ConsumerStatefulWidget {
  const BootstrapPage({super.key});

  @override
  ConsumerState<BootstrapPage> createState() => _BootstrapPageState();
}

class _BootstrapPageState extends ConsumerState<BootstrapPage> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    ref.read(cloudSyncRepositoryProvider).runDailyBackupIfNeeded();
    final profile = await ref.read(userProfileProvider.future);
    if (!mounted) return;
    if (profile.onboardingCompleted) {
      context.go('/home');
      return;
    }
    context.go('/onboarding/profile');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Spendly',
              style: TextStyle(
                fontFamily: 'General Sans',
                fontSize: AppFontSizes.mega,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : Colors.black,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
