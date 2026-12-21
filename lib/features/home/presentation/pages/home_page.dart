import 'dart:math' show pi;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spendly/core/constants/app_enums.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/features/transactions/domain/entities/transaction_entity.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/theme/app_typography.dart';
import 'package:spendly/core/utils/amount_visibility.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/core/widgets/amount_mask.dart';
import 'package:spendly/core/widgets/app_header.dart';
import 'package:spendly/core/widgets/app_icon_badge.dart';
import 'package:spendly/core/widgets/app_modal_surface.dart';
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
import 'package:spendly/features/transactions/presentation/pages/add_transaction_page.dart';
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
    final goalSaved = goals.fold<double>(
      0,
      (sum, goal) => sum + goal.savedAmount,
    );
    final goalTarget = goals.fold<double>(
      0,
      (sum, goal) => sum + goal.targetAmount,
    );
    final goalProgress = goalTarget <= 0
        ? 0.0
        : (goalSaved / goalTarget).clamp(0.0, 1.0);
    final summaryData = summary.valueOrNull;
    final investment = summaryData?.monthlyInvestment ?? 0;
    final income = summaryData?.monthlyIncome ?? 0;
    final monthlyGoalAllocation = summaryData?.monthlyGoalAllocation ?? 0;
    final hasGoals = goals.isNotEmpty;
    final showSavingsCard = hasGoals || monthlyGoalAllocation > 0;
    final hasInvestment = investment > 0;

    return Scaffold(
      backgroundColor: context.background,
      appBar: const AppHeader(mode: AppHeaderMode.home),
      floatingActionButton: GestureDetector(
        onLongPress: () {
          HapticFeedback.mediumImpact();
          _showQuickAddSheet(context);
        },
        child: FloatingActionButton(
          onPressed: () {
            HapticFeedback.selectionClick();
            showAddExpenseSheet(context);
          },
          tooltip: 'Add expense - long-press for type',
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? Colors.white
              : Colors.black,
          foregroundColor: Theme.of(context).brightness == Brightness.dark
              ? Colors.black
              : Colors.white,
          elevation: 0,
          shape: const CircleBorder(),
          child: const Icon(AppIcons.plus, size: 36),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.smPlus,
          AppSpacing.sm,
          AppSpacing.smPlus,
          112,
        ),
        children: [
          const UpdateAvailableBanner(),
          summary.when(
            data: (data) => SpendlyBlackCard(
              balance: data.availableToSpend,
              goalAllocation: showSavingsCard ? 0 : data.monthlyGoalAllocation,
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
              height: 166,
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            error: (e, _) => SizedBox(
              height: 166,
              child: Center(child: Text('Failed to load: $e')),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _TodayCard(
                  amount: todaySpent,
                  note: todayComparison.label,
                  noteColor: todayComparison.color,
                  noteIcon: todayComparison.icon,
                  onTap: () => context.push('/transactions'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _RemainingCard(
                  amount: summaryData?.remainingBudget ?? 0,
                  limit:
                      (summaryData?.remainingBudget ?? 0) +
                      (summaryData?.monthlyExpense ?? 0),
                  showValues: showAmounts,
                  onTap: () => context.push('/budget'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (showSavingsCard && hasInvestment)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                Expanded(
                  child: hasGoals
                      ? _GoalsTile(
                          label: 'GOALS',
                          icon: AppIcons.goals,
                          saved: goalSaved,
                          progress: goalProgress,
                          countLabel:
                              '${goals.length} ${goals.length == 1 ? 'goal' : 'goals'}',
                          topGoalTitle: goals.first.title,
                          monthlyAllocation: monthlyGoalAllocation,
                          onTap: () => context.push('/goals'),
                        )
                      : _GoalAllocationTile(
                          amount: monthlyGoalAllocation,
                          onTap: () => context.push('/goals'),
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _InvestmentTile(
                    amount: investment,
                    income: income,
                    onTap: () => context.push('/goals'),
                  ),
                ),
              ],
            ),
          )
          else if (showSavingsCard)
            hasGoals
                ? _GoalsStrip(
                    label: 'GOALS',
                    icon: AppIcons.goals,
                    saved: goalSaved,
                    progress: goalProgress,
                    countLabel:
                        '${goals.length} ${goals.length == 1 ? 'goal' : 'goals'}',
                    topGoalTitle: goals.first.title,
                    monthlyAllocation: monthlyGoalAllocation,
                    onTap: () => context.push('/goals'),
                  )
                : _GoalAllocationStrip(
                    amount: monthlyGoalAllocation,
                    onTap: () => context.push('/goals'),
                  )
          else if (hasInvestment)
            _InvestmentStrip(
              amount: investment,
              income: income,
              onTap: () => context.push('/goals'),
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
              return _LendBorrowCard(
                toReceive: lend.totalToReceive,
                toPay: lend.totalToPay,
                openPeople: openPeople,
                onTap: () => context.push('/lend'),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 18),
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
                padding: const EdgeInsets.only(bottom: 18),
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
          _SectionHeader(
            title: 'Recent Transactions',
            onTap: () => context.push('/transactions'),
          ),
          const SizedBox(height: 14),
          recent.when(
            data: (items) {
              if (items.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.only(top: 20),
                  child: EmptyTransactionIllustration(
                    message: 'Your recent transactions will appear here',
                  ),
                );
              }
              return HomeSurfaceCard(
                borderRadius: AppRadii.lg,
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  children: [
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
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('Failed to load: $e'),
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
              fontSize: AppFontSizes.heading,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
        ),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Text('View all', style: TextStyle(fontSize: AppFontSizes.body)),
              SizedBox(width: 4),
              Icon(AppIcons.chevronRight, size: 16),
            ],
          ),
        ),
      ],
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.amount,
    required this.note,
    required this.noteColor,
    required this.noteIcon,
    this.onTap,
  });

  final double amount;
  final String note;
  final Color noteColor;
  final IconData noteIcon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return HomeSurfaceCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: SizedBox(
        height: 104,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 30,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      'TODAY',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: noteColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(noteIcon, size: 14, color: noteColor),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: AmountView(
                amount,
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  height: 1,
                ),
                maskColor: context.textPrimary,
              ),
            ),
            const Spacer(),
            Text(
              note,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: noteColor,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RemainingCard extends StatelessWidget {
  const _RemainingCard({
    required this.amount,
    required this.limit,
    required this.showValues,
    this.onTap,
  });

  final double amount;
  final double limit;
  final bool showValues;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasBudget = limit > 0;
    final isOver = hasBudget && amount < 0;
    final percent = hasBudget
        ? (amount / limit * 100).clamp(0, 100).round()
        : 0;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ringAccent = isOver
        ? context.homeAccentRed
        : isDark
        ? const Color(0xFFB18CFF)
        : AppColors.homeAccentPurple;

    final noteText = Text(
      !hasBudget
          ? 'Set monthly budget'
          : isOver
          ? 'over by ${showValues ? Formatters.currency(amount.abs()) : '✦ ✦ ✦'}'
          : 'of ${showValues ? Formatters.currency(limit) : '✦ ✦ ✦'} left',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: isOver ? context.homeAccentRed : context.textSecondary,
        fontSize: 10.5,
        fontWeight: FontWeight.w500,
      ),
    );

    return HomeSurfaceCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: SizedBox(
        height: 104,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 30,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      'REMAINING',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  if (hasBudget)
                    _RingBadge(
                      value: percent,
                      accent: ringAccent,
                      isOver: isOver,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: hasBudget
                  ? AmountView(
                      amount,
                      style: TextStyle(
                        color: isOver
                            ? context.homeAccentRed
                            : context.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                        height: 1,
                      ),
                      maskColor: isOver
                          ? context.homeAccentRed
                          : context.textPrimary,
                    )
                  : Text(
                      '\u2014',
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                        height: 1,
                      ),
                    ),
            ),
            const Spacer(),
            noteText,
          ],
        ),
      ),
    );
  }
}

class _RingBadge extends StatelessWidget {
  const _RingBadge({
    required this.value,
    required this.accent,
    required this.isOver,
  });

  final int value;
  final Color accent;
  final bool isOver;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      height: 30,
      child: CustomPaint(
        painter: _RingBadgePainter(
          progress: isOver ? 1 : value.clamp(0, 100) / 100,
          accent: accent,
          trackColor: context.border,
        ),
        child: Center(
          child: Text(
            isOver ? '!' : '$value%',
            style: TextStyle(
              color: accent,
              fontSize: isOver ? 9 : 7.6,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingBadgePainter extends CustomPainter {
  const _RingBadgePainter({
    required this.progress,
    required this.accent,
    required this.trackColor,
  });

  final double progress;
  final Color accent;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 3;
    final basePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = trackColor;
    final valuePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = accent;

    canvas.drawCircle(center, radius, basePaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      progress.clamp(0, 1) * 2 * pi,
      false,
      valuePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingBadgePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accent != accent ||
        oldDelegate.trackColor != trackColor;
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
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.3,
                    ),
                  ),
                ),
                Text(
                  '$openPeople ${openPeople == 1 ? 'person' : 'people'}',
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: 11,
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
                  fontSize: 9.5,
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
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              height: 1,
            ),
            maskColor: amountColor,
          ),
        ),
      ],
    );
  }
}

class _SectionIconChip extends StatelessWidget {
  const _SectionIconChip({required this.icon, required this.tint});

  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return AppIconBadge(
      icon: icon,
      color: tint,
      size: 40,
      iconSize: 20,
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
    return HomeSurfaceCard(
      onTap: onTap,
      borderRadius: AppRadii.lg,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          _SectionIconChip(
            icon: AppIcons.repeat,
            tint: context.homeAccentPurple,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count == 1 ? '1 recurring txn' : '$count recurring txns',
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: AppFontSizes.bodyLarge,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Next: $nextTitle on ${Formatters.date(nextDueDate)}',
                        style: TextStyle(
                          color: context.textSecondary,
                          fontSize: AppFontSizes.label,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              AmountView(
                total,
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: AppFontSizes.bodyLarge,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
                maskColor: context.textPrimary,
              ),
              Text(
                '/ month',
                style: TextStyle(
                  color: context.textSecondary,
                  fontSize: AppFontSizes.small,
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
          Icon(AppIcons.chevronRight, size: 16, color: context.textSecondary),
        ],
      ),
    );
  }
}

const _investmentAccent = Color(0xFF8B5CF6);
const _goalsAccent = Color(0xFF3DD07B);

class _TileIconChip extends StatelessWidget {
  const _TileIconChip({
    required this.icon,
    required this.tint,
    this.size = 24,
    this.iconSize = 14,
  });

  final IconData icon;
  final Color tint;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return AppIconBadge(
      icon: icon,
      color: tint,
      size: size,
      iconSize: iconSize,
    );
  }
}

class _TileProgress extends StatelessWidget {
  const _TileProgress({required this.value, required this.tint});

  final double value;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: LinearProgressIndicator(
        value: value.clamp(0, 1).toDouble(),
        backgroundColor: context.border.withValues(alpha: 0.35),
        valueColor: AlwaysStoppedAnimation<Color>(tint),
        minHeight: 5,
      ),
    );
  }
}

class _GoalAllocationTile extends StatelessWidget {
  const _GoalAllocationTile({required this.amount, this.onTap});

  final double amount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return HomeSurfaceCard(
      onTap: onTap,
      borderRadius: 20,
      padding: const EdgeInsets.all(14),
      backgroundColor: Color.alphaBlend(
        _goalsAccent.withValues(alpha: 0.05),
        context.surface,
      ),
      borderColor: Color.alphaBlend(
        _goalsAccent.withValues(alpha: 0.16),
        context.border,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _TileIconChip(icon: AppIcons.goals, tint: _goalsAccent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'GOALS',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AmountView(
            amount,
            style: TextStyle(
              color: context.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              height: 1,
            ),
            maskColor: context.textPrimary,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Text(
            'saved this month',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.textSecondary,
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          Text(
            'Tap to view goals',
            style: TextStyle(
              color: _goalsAccent.withValues(alpha: 0.9),
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalAllocationStrip extends StatelessWidget {
  const _GoalAllocationStrip({required this.amount, this.onTap});

  final double amount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return HomeSurfaceCard(
      onTap: onTap,
      borderRadius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      backgroundColor: Color.alphaBlend(
        _goalsAccent.withValues(alpha: 0.05),
        context.surface,
      ),
      borderColor: Color.alphaBlend(
        _goalsAccent.withValues(alpha: 0.16),
        context.border,
      ),
      child: Row(
        children: [
          const _TileIconChip(
            icon: AppIcons.goals,
            tint: _goalsAccent,
            size: 34,
            iconSize: 18,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'GOALS',
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                AmountView(
                  amount,
                  formatter: (v) => '${Formatters.currencyCompact(v)} saved this month',
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                  ),
                  maskColor: context.textPrimary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(AppIcons.chevronRight, size: 18, color: context.textSecondary),
        ],
      ),
    );
  }
}

class _InvestmentTile extends StatelessWidget {
  const _InvestmentTile({
    required this.amount,
    required this.income,
    this.onTap,
  });

  final double amount;
  final double income;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ratio = income > 0 ? amount / income : 0.0;
    final pct = (ratio * 100).round();

    return HomeSurfaceCard(
      onTap: onTap,
      borderRadius: 20,
      padding: const EdgeInsets.all(13),
      backgroundColor: Color.alphaBlend(
        _investmentAccent.withValues(alpha: 0.05),
        context.surface,
      ),
      borderColor: Color.alphaBlend(
        _investmentAccent.withValues(alpha: 0.16),
        context.border,
      ),
      child: SizedBox(
        height: 114,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const _TileIconChip(
                  icon: AppIcons.trendingUp,
                  tint: _investmentAccent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'INVESTED',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'THIS MONTH',
              style: TextStyle(
                color: context.textSecondary,
                fontSize: 9,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            AmountView(
              amount,
              style: TextStyle(
                color: context.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
                height: 1,
              ),
              maskColor: context.textPrimary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            _TileProgress(value: ratio, tint: _investmentAccent),
            const SizedBox(height: 7),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'of income',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textSecondary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  income > 0 ? '$pct%' : '-',
                  style: const TextStyle(
                    color: _investmentAccent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalsTile extends StatelessWidget {
  const _GoalsTile({
    required this.saved,
    required this.progress,
    required this.countLabel,
    required this.topGoalTitle,
    this.label = 'GOALS',
    this.icon = AppIcons.goals,
    this.monthlyAllocation = 0,
    this.onTap,
  });

  final double saved;
  final double progress;
  final String countLabel;
  final String topGoalTitle;
  final String label;
  final IconData icon;
  final double monthlyAllocation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).round();

    return HomeSurfaceCard(
      onTap: onTap,
      borderRadius: 20,
      padding: const EdgeInsets.all(13),
      backgroundColor: Color.alphaBlend(
        _goalsAccent.withValues(alpha: 0.05),
        context.surface,
      ),
      borderColor: Color.alphaBlend(
        _goalsAccent.withValues(alpha: 0.16),
        context.border,
      ),
      child: SizedBox(
        height: 114,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _TileIconChip(icon: icon, tint: _goalsAccent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                Text(
                  countLabel,
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'SAVED',
              style: TextStyle(
                color: context.textSecondary,
                fontSize: 9,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: AmountView(
                    saved,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                      height: 1,
                    ),
                    maskColor: context.textPrimary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (monthlyAllocation > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _goalsAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      border: Border.all(
                        color: _goalsAccent.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Text(
                      '+${Formatters.currencyCompact(monthlyAllocation)}/mo',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _goalsAccent.withValues(alpha: 0.95),
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const Spacer(),
            _TileProgress(value: progress, tint: _goalsAccent),
            const SizedBox(height: 7),
            Row(
              children: [
                Expanded(
                  child: Text(
                    topGoalTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textSecondary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '$pct%',
                  style: const TextStyle(
                    color: _goalsAccent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InvestmentStrip extends StatelessWidget {
  const _InvestmentStrip({
    required this.amount,
    required this.income,
    this.onTap,
  });

  final double amount;
  final double income;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ratio = income > 0 ? amount / income : 0.0;
    final pct = (ratio * 100).round();

    return HomeSurfaceCard(
      onTap: onTap,
      borderRadius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      backgroundColor: Color.alphaBlend(
        _investmentAccent.withValues(alpha: 0.05),
        context.surface,
      ),
      borderColor: Color.alphaBlend(
        _investmentAccent.withValues(alpha: 0.16),
        context.border,
      ),
      child: SizedBox(
        height: 66,
        child: Row(
          children: [
            const _TileIconChip(
              icon: AppIcons.trendingUp,
              tint: _investmentAccent,
              size: 38,
              iconSize: 19,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'INVESTED',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: context.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      Text(
                        income > 0 ? '$pct%' : '—',
                        style: const TextStyle(
                          color: _investmentAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'This month',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 7),
                  _TileProgress(value: ratio, tint: _investmentAccent),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 104),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: AmountView(
                      amount,
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                      maskColor: context.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'of income',
                  maxLines: 1,
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalsStrip extends StatelessWidget {
  const _GoalsStrip({
    required this.saved,
    required this.progress,
    required this.countLabel,
    required this.topGoalTitle,
    this.label = 'GOALS',
    this.icon = AppIcons.goals,
    this.monthlyAllocation = 0,
    this.onTap,
  });

  final double saved;
  final double progress;
  final String countLabel;
  final String topGoalTitle;
  final String label;
  final IconData icon;
  final double monthlyAllocation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).round();

    return HomeSurfaceCard(
      onTap: onTap,
      borderRadius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      backgroundColor: Color.alphaBlend(
        _goalsAccent.withValues(alpha: 0.05),
        context.surface,
      ),
      borderColor: Color.alphaBlend(
        _goalsAccent.withValues(alpha: 0.16),
        context.border,
      ),
      child: Row(
        children: [
          _TileIconChip(
            icon: icon,
            tint: _goalsAccent,
            size: 36,
            iconSize: 18,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                    if (monthlyAllocation > 0) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          topGoalTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: context.textSecondary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ] else
                      const Spacer(),
                    const SizedBox(width: 8),
                    Text(
                      '$pct%',
                      style: const TextStyle(
                        color: _goalsAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                if (monthlyAllocation > 0)
                  AmountView(
                    monthlyAllocation,
                    formatter: (v) =>
                        '${Formatters.currencyCompact(v)} saved this month',
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.1,
                    ),
                    maskColor: context.textPrimary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )
                else
                  Text(
                    topGoalTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.1,
                    ),
                  ),
                const SizedBox(height: 7),
                _TileProgress(value: progress, tint: _goalsAccent),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Icon(
            AppIcons.chevronRight,
            size: 18,
            color: context.textSecondary.withValues(alpha: 0.7),
          ),
        ],
      ),
    );
  }
}
Future<void> _showQuickAddSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (_) => const _QuickAddSheet(),
  );
}

class _QuickAddSheet extends StatelessWidget {
  const _QuickAddSheet();

  @override
  Widget build(BuildContext context) {
    final options = [
      (
        type: TransactionType.expense,
        label: 'Expense',
        icon: AppIcons.receipt,
        tint: AppColors.expense,
      ),
      (
        type: TransactionType.income,
        label: 'Income',
        icon: AppIcons.money,
        tint: AppColors.income,
      ),
      (
        type: TransactionType.investment,
        label: 'Investment',
        icon: AppIcons.trendingUp,
        tint: AppColors.homeAccentPurple,
      ),
    ];

    return AppModalSurface(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 76,
                height: 5,
                decoration: BoxDecoration(
                  color: context.textSecondary,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text('Add Transaction', style: AppTypography.sectionTitle(context)),
            const SizedBox(height: 14),
            for (final option in options) ...[
              _QuickAddOption(
                type: option.type,
                label: option.label,
                icon: option.icon,
                tint: option.tint,
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickAddOption extends StatelessWidget {
  const _QuickAddOption({
    required this.type,
    required this.label,
    required this.icon,
    required this.tint,
  });

  final TransactionType type;
  final String label;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Navigator.of(context).pop();
        showAddExpenseSheet(context, initialType: type);
      },
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: tint, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: context.textPrimary,
                fontSize: AppFontSizes.bodyLarge,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Icon(AppIcons.chevronRight, size: 18, color: context.textSecondary),
        ],
      ),
    );
  }
}
