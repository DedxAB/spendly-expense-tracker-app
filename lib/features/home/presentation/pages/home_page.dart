import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/features/transactions/domain/entities/transaction_entity.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/theme/app_typography.dart';
import 'package:spendly/core/utils/amount_visibility.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/core/widgets/amount_mask.dart';
import 'package:spendly/core/widgets/app_bottom_nav.dart';
import 'package:spendly/core/widgets/app_header.dart';
import 'package:spendly/core/widgets/empty_transaction_illustration.dart';
import 'package:spendly/core/widgets/transaction_row.dart';
import 'package:spendly/features/app_update/presentation/widgets/update_available_banner.dart';
import 'package:spendly/features/categories/presentation/providers/categories_provider.dart';
import 'package:spendly/features/home/presentation/providers/home_provider.dart';
import 'package:spendly/features/home/presentation/widgets/home_surface_card.dart';
import 'package:spendly/features/goals/presentation/providers/goals_provider.dart';
import 'package:spendly/features/recurring/presentation/providers/recurring_provider.dart';
import 'package:spendly/features/home/presentation/widgets/spendly_black_card.dart';
import 'package:spendly/features/lend/presentation/providers/lend_provider.dart';
import 'package:spendly/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:spendly/features/settings/presentation/providers/settings_provider.dart';
import 'package:spendly/features/transactions/presentation/providers/transactions_provider.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardSummaryProvider);
    final todaySpent = ref.watch(todaySpentProvider).valueOrNull ?? 0;
    final yesterdaySpent = ref.watch(yesterdaySpentProvider).valueOrNull ?? 0;
    final todayComparison = _todayComparison(todaySpent, yesterdaySpent);
    final daily = ref.watch(currentMonthDailyIncomeExpenseProvider);
    final dailyExpense = daily.valueOrNull?.expense ?? const <double>[];
    final recent = ref.watch(recentTransactionsProvider);
    final lendOverview = ref.watch(lendOverviewProvider);
    final recurringRules = ref.watch(recurringRulesProvider);
    final settings = ref.watch(settingsStreamProvider).valueOrNull;
    final showAmounts = settings?.showAmountsEnabled ?? true;
    final categories = ref.watch(allCategoriesProvider).valueOrNull ?? const [];
    final categoryById = {for (final c in categories) c.id: c};
    final goals =
        ref.watch(goalsListProvider).valueOrNull ?? const <GoalItem>[];
    final summaryData = summary.valueOrNull;
    final investment = summaryData?.monthlyInvestment ?? 0;
    final income = summaryData?.monthlyIncome ?? 0;
    final monthlyGoalAllocation = summaryData?.monthlyGoalAllocation ?? 0;
    final hasGoals = goals.isNotEmpty;
    final hasInvestment = investment > 0;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: context.background,
      appBar: const AppHeader(mode: AppHeaderMode.home),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.smPlus,
          MediaQuery.paddingOf(context).top + 70 + AppSpacing.sm,
          AppSpacing.smPlus,
          AppBottomNav.contentBottomPadding(context),
        ),
        children: [
          const UpdateAvailableBanner(),
          summary.when(
            data: (data) => SpendlyBlackCard(
              balance: data.availableToSpend,
              dailyExpense: dailyExpense,
              showValues: showAmounts,
              onToggleValues: () async {
                HapticFeedback.selectionClick();
                final nextValue = !showAmounts;
                AmountVisibilityController.setVisible(nextValue);
                await ref
                    .read(settingsRepositoryProvider)
                    .setShowAmountsEnabled(nextValue);
              },
              onTap: () => context.push('/transactions'),
            ),
            loading: () => const SizedBox(
              height: 168,
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            error: (e, _) => SizedBox(
              height: 168,
              child: Center(child: Text('Failed to load: $e')),
            ),
          ),
          const SizedBox(height: 12),
          Builder(
            builder: (context) {
              final remaining = summaryData?.remainingBudget ?? 0;
              final limit = remaining + (summaryData?.monthlyExpense ?? 0);
              final hasBudget = limit > 0;
              final isOver = hasBudget && remaining < 0;
              final todayIsZero = todaySpent <= 0;
              final investPct = income > 0
                  ? ((investment / income) * 100).round()
                  : 0;

              final cards = <Widget>[
                _KpiSummaryCard(
                  icon: Icons.north_east_rounded,
                  accent: const Color(0xFFF97316),
                  title: 'Spent this month',
                  value: AmountView(
                    summaryData?.monthlyExpense ?? 0,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: AppFontSizes.body,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      height: 1.1,
                    ),
                    maskColor: context.textPrimary,
                  ),
                  footer: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FormattedAmountText(
                        'Today ${Formatters.compactCurrency(todaySpent)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.textSecondary,
                          fontSize: AppFontSizes.overlinePlus,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        todayIsZero ? 'No spend today' : todayComparison.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: todayIsZero
                              ? context.textSecondary
                              : todayComparison.color,
                          fontSize: AppFontSizes.overline,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  onTap: () => context.push('/transactions'),
                ),
                _KpiSummaryCard(
                  icon: isOver
                      ? Icons.priority_high_rounded
                      : Icons.south_west_rounded,
                  accent: isOver
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF22C55E),
                  title: 'Budget left',
                  value: hasBudget
                      ? AmountView(
                          remaining,
                          style: TextStyle(
                            color: isOver
                                ? context.homeAccentRed
                                : context.textPrimary,
                            fontSize: AppFontSizes.body,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            height: 1.1,
                          ),
                          maskColor: isOver
                              ? context.homeAccentRed
                              : context.textPrimary,
                        )
                      : Text(
                          '\u2014',
                          style: TextStyle(
                            color: context.textSecondary,
                            fontSize: AppFontSizes.body,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            height: 1.1,
                          ),
                        ),
                  footer: !hasBudget
                      ? _KpiPlainFooter(
                          'Set monthly budget',
                          color: context.textSecondary,
                        )
                      : _KpiPill(
                          label: () {
                            final pct = ((remaining / limit) * 100)
                                .round()
                                .abs();
                            return isOver ? 'Over $pct%' : '$pct% left';
                          }(),
                          color: isOver
                              ? context.homeAccentRed
                              : context.homeAccentGreen,
                        ),
                  onTap: () => context.push('/budget'),
                ),
                _KpiSummaryCard(
                  icon: AppIcons.goals,
                  accent: const Color(0xFF7C3AED),
                  title: 'Goals',
                  value: Text(
                    hasGoals
                        ? '${goals.length} ${goals.length == 1 ? 'goal' : 'goals'}'
                        : '0 goals',
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: AppFontSizes.body,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      height: 1.1,
                    ),
                  ),
                  footer: _KpiPlainFooter(
                    hasGoals
                        ? '${Formatters.compactCurrency(monthlyGoalAllocation)}/mo \u00B7 ${goals.first.title}'
                        : monthlyGoalAllocation > 0
                        ? '${Formatters.compactCurrency(monthlyGoalAllocation)}/mo allocated'
                        : 'Set your first goal',
                  ),
                  onTap: () => context.push('/goals'),
                ),
                _KpiSummaryCard(
                  icon: Icons.trending_up_rounded,
                  accent: const Color(0xFF2563EB),
                  title: 'Invested',
                  value: AmountView(
                    investment,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: AppFontSizes.body,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      height: 1.1,
                    ),
                    maskColor: context.textPrimary,
                  ),
                  footer: hasInvestment
                      ? _KpiPill(
                          label: income > 0 ? '\u2191 $investPct%' : 'Tracked',
                          color: income > 0
                              ? const Color(0xFF2FB6A3)
                              : context.textSecondary,
                        )
                      : _KpiPlainFooter(
                          'Track investments',
                          color: context.textSecondary,
                        ),
                ),
              ];

              return LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 760;
                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < cards.length; i++) ...[
                          Expanded(child: cards[i]),
                          if (i != cards.length - 1) const SizedBox(width: 12),
                        ],
                      ],
                    );
                  }
                  const cardWidth = 146.0;
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    clipBehavior: Clip.none,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < cards.length; i++) ...[
                          SizedBox(width: cardWidth, child: cards[i]),
                          if (i != cards.length - 1) const SizedBox(width: 12),
                        ],
                      ],
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 14),
          lendOverview.when(
            data: (lend) {
              final openPeople = lend.peopleBalances
                  .where((p) => p.activeEntryCount > 0)
                  .length;
              if (lend.totalToReceive <= 0 &&
                  lend.totalToPay <= 0 &&
                  openPeople == 0) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _LendBorrowCard(
                  toReceive: lend.totalToReceive,
                  toPay: lend.totalToPay,
                  openPeople: openPeople,
                  onTap: () => context.push('/lend'),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          recurringRules.when(
            data: (rules) {
              final active = rules.where((r) => r.isActive).toList();
              if (active.isEmpty) return const SizedBox.shrink();
              final total = active.fold<double>(
                0,
                (sum, r) => sum + r.monthlyAmount,
              );
              final nextRule = active.reduce(
                (a, b) => a.nextDueDate.isBefore(b.nextDueDate) ? a : b,
              );
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _RecurringBanner(
                  count: active.length,
                  total: total,
                  nextTitle: nextRule.title,
                  nextDueDate: nextRule.nextDueDate,
                  onTap: () => context.push('/recurring'),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          recent.when(
            data: (items) {
              return HomeSurfaceCard(
                borderRadius: AppRadii.xl,
                padding: const EdgeInsets.only(top: 12, bottom: 6),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
                      child: _SectionHeader(
                        title: 'Recent Transactions',
                        onTap: () => context.push('/transactions'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 10, bottom: 14),
                        child: EmptyTransactionIllustration(
                          message: 'Your recent transactions will appear here',
                        ),
                      )
                    else
                      for (var i = 0; i < items.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: TransactionRow.fromEntity(
                            tx: items[i],
                            categoryById: categoryById,
                            dateLabel: _dateLabel(items[i]),
                            isLast: i == items.length - 1,
                            compact: true,
                          ),
                        ),
                  ],
                ),
              );
            },
            loading: () => HomeSurfaceCard(
              borderRadius: AppRadii.xl,
              padding: const EdgeInsets.only(top: 12, bottom: 20),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
                    child: _SectionHeader(
                      title: 'Recent Transactions',
                      onTap: () => context.push('/transactions'),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              ),
            ),
            error: (e, _) => HomeSurfaceCard(
              borderRadius: AppRadii.xl,
              padding: const EdgeInsets.only(top: 12, bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
                    child: _SectionHeader(
                      title: 'Recent Transactions',
                      onTap: () => context.push('/transactions'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text('Failed to load: $e'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _dateLabel(TransactionEntity tx) =>
      Formatters.transactionDateLabel(tx);

  static _SpendComparison _todayComparison(double today, double yesterday) {
    if (today <= 0 && yesterday <= 0) {
      return const _SpendComparison(
        label: 'No spend today',
        color: Color(0xFFA3A3A3),
        icon: Icons.remove,
      );
    }
    if (today <= 0) {
      return const _SpendComparison(
        label: 'No spend today',
        color: Color(0xFF3DD07B),
        icon: Icons.remove,
      );
    }
    if (yesterday <= 0) {
      return const _SpendComparison(
        label: 'No spend yesterday',
        color: Color(0xFFF55C5C),
        icon: Icons.arrow_upward,
      );
    }

    final change = ((today - yesterday) / yesterday) * 100;
    if (change.abs() < 0.05) {
      return const _SpendComparison(
        label: 'Same as yesterday',
        color: Color(0xFFA3A3A3),
        icon: Icons.remove,
      );
    }

    final isHigher = change > 0;
    return _SpendComparison(
      label:
          '${isHigher ? '+' : '-'}${change.abs().toStringAsFixed(0)}% vs yesterday',
      color: isHigher ? const Color(0xFFF55C5C) : const Color(0xFF3DD07B),
      icon: isHigher ? Icons.arrow_upward : Icons.arrow_downward,
    );
  }
}

class _SpendComparison {
  const _SpendComparison({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTypography.sectionTitle(context).copyWith(
              fontSize: AppFontSizes.bodyLarge,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.1,
            ),
          ),
        ),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.only(left: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
            foregroundColor: context.textSecondary,
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'View all',
                style: TextStyle(
                  fontSize: AppFontSizes.label,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(width: 2),
              Icon(AppIcons.chevronRight, size: 14),
            ],
          ),
        ),
      ],
    );
  }
}

class _KpiSummaryCard extends StatelessWidget {
  const _KpiSummaryCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.value,
    required this.footer,
    this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final Widget value;
  final Widget footer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = Color.alphaBlend(
      accent.withValues(alpha: isDark ? 0.05 : 0.04),
      context.surface,
    );
    final border = Color.alphaBlend(
      accent.withValues(alpha: isDark ? 0.14 : 0.10),
      context.border,
    );

    return HomeSurfaceCard(
      onTap: onTap,
      borderRadius: 18,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 9),
      backgroundColor: bg,
      borderColor: border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _KpiIconBadge(icon: icon, accent: accent),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.textSecondary,
              fontSize: AppFontSizes.caption,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(height: 4),
          DefaultTextStyle.merge(
            style: TextStyle(
              color: context.textPrimary,
              fontSize: AppFontSizes.body,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              height: 1.1,
            ),
            child: value,
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 34),
            child: Align(alignment: Alignment.centerLeft, child: footer),
          ),
        ],
      ),
    );
  }
}

class _KpiIconBadge extends StatelessWidget {
  const _KpiIconBadge({required this.icon, required this.accent});

  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        color: accent.withValues(alpha: 0.12),
        border: Border.all(color: accent.withValues(alpha: 0.14)),
      ),
      child: Icon(icon, size: 14, color: accent),
    );
  }
}

class _KpiPill extends StatelessWidget {
  const _KpiPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: color.withValues(alpha: 0.16)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: AppFontSizes.overline,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _KpiPlainFooter extends StatelessWidget {
  const _KpiPlainFooter(this.text, {this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: color ?? context.textSecondary,
        fontSize: AppFontSizes.overlinePlus,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _LendBorrowCard extends StatelessWidget {
  const _LendBorrowCard({
    required this.toReceive,
    required this.toPay,
    required this.openPeople,
    required this.onTap,
  });

  final double toReceive;
  final double toPay;
  final int openPeople;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HomeSurfaceCard(
      onTap: onTap,
      borderRadius: AppRadii.lg,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 18,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'LEND & BORROW',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textSecondary,
                      fontSize: AppFontSizes.caption,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.3,
                    ),
                  ),
                ),
                Text(
                  '$openPeople ${openPeople == 1 ? 'person' : 'people'}',
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: AppFontSizes.small,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 3),
                Icon(
                  AppIcons.chevronRight,
                  size: 14,
                  color: context.textSecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _LendAmount(
                    label: 'TO RECEIVE',
                    amount: toReceive,
                    dotColor: context.homeAccentGreen,
                    muted: toReceive <= 0,
                  ),
                ),
                Container(
                  width: 1,
                  margin: const EdgeInsets.only(right: 16),
                  color: context.border,
                ),
                Expanded(
                  child: _LendAmount(
                    label: 'YOU OWE',
                    amount: toPay,
                    dotColor: context.homeAccentRed,
                    muted: toPay <= 0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LendAmount extends StatelessWidget {
  const _LendAmount({
    required this.label,
    required this.amount,
    required this.dotColor,
    required this.muted,
  });

  final String label;
  final double amount;
  final Color dotColor;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final amountColor = muted
        ? context.textSecondary.withValues(alpha: 0.5)
        : context.textPrimary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.textSecondary,
                  fontSize: AppFontSizes.overlinePlus,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: AmountView(
            amount,
            style: TextStyle(
              color: amountColor,
              fontSize: AppFontSizes.largeHeading,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              height: 1,
            ),
            maskColor: amountColor,
          ),
        ),
      ],
    );
  }
}

class _RecurringBanner extends StatelessWidget {
  const _RecurringBanner({
    required this.count,
    required this.total,
    required this.nextTitle,
    required this.nextDueDate,
    required this.onTap,
  });

  final int count;
  final double total;
  final String nextTitle;
  final DateTime nextDueDate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    final month = months[nextDueDate.month - 1];
    final day = nextDueDate.day.toString().padLeft(2, '0');

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);
    final diff = due.difference(today).inDays;
    final dueLabel = diff == 0
        ? 'today'
        : diff == 1
        ? 'tomorrow'
        : diff < 0
        ? '${diff.abs()}d ago'
        : 'in ${diff}d';

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeBorder = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFD3D8DE);
    final badgeTop = isDark ? const Color(0xFF3A3D42) : const Color(0xFF4A4E55);
    final badgeBody = isDark
        ? const Color(0xFF1E2024)
        : const Color(0xFF2B2F35);
    final pillBg = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : const Color(0xFFE9ECEF);
    final pillFg = isDark
        ? Colors.white.withValues(alpha: 0.72)
        : const Color(0xFF5A6270);

    return HomeSurfaceCard(
      onTap: onTap,
      borderRadius: AppRadii.lg,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          // 1) Calendar date badge
          Container(
            width: 44,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: badgeBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  color: badgeTop,
                  alignment: Alignment.center,
                  child: Text(
                    month,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: AppFontSizes.microPlus,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    color: badgeBody,
                    alignment: Alignment.center,
                    child: Text(
                      day,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: AppFontSizes.titleLg,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // 2) Info stack
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        count == 1
                            ? '1 recurring txn'
                            : '$count recurring txns',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: AppFontSizes.bodyLarge,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Text(
                        dueLabel,
                        style: TextStyle(
                          color: pillFg,
                          fontSize: AppFontSizes.captionPlus,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Next: $nextTitle on ${Formatters.date(nextDueDate)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: AppFontSizes.label,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // 3) Amount stack
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              AmountView(
                total,
                formatter: Formatters.currency,
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: AppFontSizes.bodyLarge,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
                maskColor: context.textPrimary,
              ),
              const SizedBox(height: 2),
              Text(
                '/ month',
                style: TextStyle(
                  color: context.textSecondary,
                  fontSize: AppFontSizes.small,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),

          // 4) Chevron
          Icon(AppIcons.chevronRight, size: 16, color: context.textSecondary),
        ],
      ),
    );
  }
}
