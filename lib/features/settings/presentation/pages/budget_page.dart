import 'dart:math' show pi;

import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:spendly/core/constants/app_constants.dart';
import 'package:spendly/core/constants/app_enums.dart';
import 'package:spendly/core/database/app_database.dart';
import 'package:spendly/core/database/database_providers.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/theme/app_typography.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/core/utils/money.dart';
import 'package:spendly/core/widgets/amount_mask.dart';
import 'package:spendly/core/widgets/app_bottom_nav.dart';
import 'package:spendly/core/widgets/app_editorial_hero.dart';
import 'package:spendly/core/widgets/app_header.dart';
import 'package:spendly/core/widgets/app_icon_button.dart';
import 'package:spendly/core/widgets/app_modal_surface.dart';
import 'package:spendly/core/widgets/category_icon_badge.dart';
import 'package:spendly/core/widgets/dialog_actions_row.dart';
import 'package:spendly/features/categories/domain/entities/category_entity.dart';
import 'package:spendly/features/categories/presentation/providers/categories_provider.dart';
import 'package:spendly/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:spendly/features/settings/presentation/providers/settings_provider.dart';

const _kGreen = Color(0xFF38D97A);
const _kAmber = Color(0xFFF5B83D);
const _kRed = Color(0xFFFF5C6C);
const _kPurple = Color(0xFF8B5CF6);
const _kGreenLight = Color(0xFF0E9C58);
const _kAmberLight = Color(0xFFA87409);
const _kRedLight = Color(0xFFE03550);
const _kPurpleLight = Color(0xFF7157D8);

const _heroMetricStyle = TextStyle(
  color: AppHeroColors.ink,
  fontSize: AppFontSizes.labelPlus,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.1,
);

final _activeTransactionsProvider = StreamProvider<List<Transaction>>((ref) {
  return ref.watch(appDatabaseProvider).watchAllActiveTransactions();
});

final _categoryBudgetsForMonthProvider =
    StreamProvider.family<List<CategoryBudget>, String>((ref, monthKey) {
      return ref
          .read(appDatabaseProvider)
          .watchCategoryBudgetsForMonth(monthKey);
    });

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _green(BuildContext context) => _isDark(context) ? _kGreen : _kGreenLight;

Color _amber(BuildContext context) => _isDark(context) ? _kAmber : _kAmberLight;

Color _red(BuildContext context) => _isDark(context) ? _kRed : _kRedLight;

Color _purple(BuildContext context) =>
    _isDark(context) ? _kPurple : _kPurpleLight;

class BudgetPage extends ConsumerWidget {
  const BudgetPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsStreamProvider).valueOrNull;
    final budget = (settings?.monthlyBudget ?? 0).toDouble();
    final rows = ref.watch(_activeTransactionsProvider).valueOrNull ?? const [];
    final categories = ref.watch(allCategoriesProvider).valueOrNull ?? const [];

    final now = DateTime.now();
    final monthlyItems = rows
        .where(
          (row) =>
              row.type == TransactionType.expense.value &&
              DateTime.fromMillisecondsSinceEpoch(row.date).year == now.year &&
              DateTime.fromMillisecondsSinceEpoch(row.date).month == now.month,
        )
        .toList(growable: false);

    final monthlySpend = monthlyItems.fold<double>(
      0,
      (sum, row) => sum + row.amount,
    );
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final leftDays = (daysInMonth - now.day + 1).clamp(1, 31);
    final dailyAverage = monthlySpend / now.day;

    final byCategory = <String, double>{};
    for (final row in monthlyItems) {
      byCategory[row.categoryId] =
          (byCategory[row.categoryId] ?? 0.0) + row.amount;
    }

    final categoryCards = byCategory.entries.toList(growable: false)
      ..sort((a, b) => b.value.compareTo(a.value));
    final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final categoryBudgetsAsync = ref.watch(
      _categoryBudgetsForMonthProvider(monthKey),
    );
    final budgetByCategory = {
      for (final b in categoryBudgetsAsync.valueOrNull ?? const [])
        b.categoryId: b.budgetAmount.toDouble(),
    };
    final allocatedTotal = budgetByCategory.values
        .where((value) => value > 0)
        .fold<double>(0, (sum, value) => sum + value);
    final cappedCount = budgetByCategory.values
        .where((value) => value > 0)
        .length;

    return Scaffold(
      backgroundColor: context.background,
      appBar: AppHeader(
        mode: AppHeaderMode.back,
        title: 'Budget',
        onLeadingTap: () => Navigator.of(context).maybePop(),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.smPlus,
          AppSpacing.xs,
          AppSpacing.smPlus,
          AppBottomNav.contentBottomPadding(context),
        ),
        children: [
          if (budget > 0)
            _BudgetHero(
              monthLabel: DateFormat('MMMM').format(now).toUpperCase(),
              spent: monthlySpend,
              budget: budget,
              leftDays: leftDays,
              dailyAverage: dailyAverage,
              onEdit: () => _openBudgetEditor(context, ref, budget),
            )
          else
            _BudgetSetupHero(
              onSet: () => _openBudgetEditor(context, ref, budget),
            ),
          const SizedBox(height: 20),
          if (budget > 0 && allocatedTotal > 0) ...[
            _AllocationCard(
              allocated: allocatedTotal,
              budget: budget,
              categoryCount: cappedCount,
            ),
            const SizedBox(height: 16),
          ],
          _CategoriesHeader(
            count: categoryCards.length,
            onEdit: () => _openBudgetEditor(context, ref, budget),
          ),
          const SizedBox(height: 12),
          if (categoryCards.isEmpty)
            _EmptySpendingCard(hasBudget: budget > 0)
          else
            ...categoryCards.map((entry) {
              final category = categories
                  .where((c) => c.id == entry.key)
                  .firstOrNull;
              final name = category?.name ?? entry.key;
              final spend = entry.value;
              final allocated = (budgetByCategory[entry.key] ?? 0.0).toDouble();
              final ratio = allocated <= 0 ? 0.0 : spend / allocated;
              final over = ratio > 1;
              final icon = CategoryIconResolver.iconForName(name);
              final iconColor = category != null
                  ? CategoryIconResolver.colorFor(
                      category,
                      brightness: Theme.of(context).brightness,
                    )
                  : CategoryIconResolver.colorForName(
                      name,
                      type: TransactionType.expense,
                      brightness: Theme.of(context).brightness,
                    );
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _BudgetCategoryCard(
                  name: name,
                  icon: icon,
                  iconColor: iconColor,
                  spend: spend,
                  allocated: allocated,
                  ratio: ratio,
                  overBudget: over,
                  leftDays: leftDays,
                ),
              );
            }),
        ],
      ),
    );
  }

  Future<void> _openBudgetEditor(
    BuildContext context,
    WidgetRef ref,
    double currentBudget,
  ) async {
    final now = DateTime.now();
    final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final categories = ref.read(allCategoriesProvider).valueOrNull ?? const [];
    final expenseCategories = categories
        .where((c) => c.type == TransactionType.expense)
        .toList(growable: false);
    final existingCategoryBudgets = await ref
        .read(appDatabaseProvider)
        .getCategoryBudgetsForMonth(monthKey);
    if (!context.mounted) return;

    final sheetFuture = showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _BudgetEditorSheet(
        monthKey: monthKey,
        currentBudget: currentBudget,
        expenseCategories: expenseCategories,
        existingCategoryBudgets: existingCategoryBudgets,
        onManageCategories: () {
          if (context.mounted) {
            context.push('/categories');
          }
        },
      ),
    );

    await sheetFuture;
  }
}

// ── Hero ──────────────────────────────────────────────────────

class _BudgetHero extends StatelessWidget {
  const _BudgetHero({
    required this.monthLabel,
    required this.spent,
    required this.budget,
    required this.leftDays,
    required this.dailyAverage,
    required this.onEdit,
  });

  final String monthLabel;
  final double spent;
  final double budget;
  final int leftDays;
  final double dailyAverage;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final remaining = budget - spent;
    final usageRaw = budget <= 0 ? 0.0 : spent / budget;
    final usage = usageRaw.clamp(0.0, 1.0).toDouble();
    final isOver = remaining < 0;
    final isNear = !isOver && usageRaw >= 0.8;
    final statusColor = isOver
        ? AppHeroColors.red
        : isNear
        ? AppHeroColors.amber
        : AppHeroColors.green;
    final statusLabel = isOver
        ? 'OVER BUDGET'
        : isNear
        ? 'NEAR LIMIT'
        : 'ON TRACK';
    final safePerDay = remaining / leftDays;
    final barColors = isOver
        ? const [AppHeroColors.red, Color(0xFFFF9A7A)]
        : isNear
        ? const [AppHeroColors.amber, AppHeroColors.red]
        : const [AppHeroColors.purple, AppHeroColors.green];

    return AppEditorialHero(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      glows: const [
        AppHeroGlow(
          color: AppHeroColors.green,
          alpha: 0.16,
          size: 168,
          top: -56,
          right: -30,
        ),
        AppHeroGlow(
          color: AppHeroColors.purple,
          alpha: 0.18,
          size: 180,
          bottom: -66,
          left: -42,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHeroEyebrow(
            label: 'MONTHLY BUDGET · $monthLabel',
            dotColor: statusColor,
            trailing: AppHeroActionChip(
              label: 'Edit',
              icon: AppIcons.edit,
              onTap: onEdit,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AmountView(
                    spent,
                    formatter: Formatters.currencyCompact,
                    style: const TextStyle(
                      color: AppHeroColors.ink,
                      fontSize: AppFontSizes.hero,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.9,
                      height: 1.05,
                    ),
                    maskColor: AppHeroColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: FormattedAmountText(
                    '/ ${Formatters.currencyCompact(budget)}',
                    style: const TextStyle(
                      color: AppHeroColors.inkSoft,
                      fontSize: AppFontSizes.bodyPlus,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AppHeroProgressBar(value: usage, colors: barColors, height: 7),
          const SizedBox(height: 9),
          Row(
            children: [
              AppHeroPill(label: statusLabel, color: statusColor),
              const SizedBox(width: 8),
              Text(
                '${(usageRaw * 100).toStringAsFixed(0)}% used',
                maxLines: 1,
                style: const TextStyle(
                  color: AppHeroColors.inkSoft,
                  fontSize: AppFontSizes.caption,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AmountView(
                          remaining.abs(),
                          formatter: Formatters.currencyCompact,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: AppFontSizes.captionPlus,
                            fontWeight: FontWeight.w700,
                          ),
                          maskColor: statusColor,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          isOver ? 'over' : 'left',
                          style: TextStyle(
                            color: statusColor,
                            fontSize: AppFontSizes.captionPlus,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const AppHeroHairline(verticalMargin: 13),
          Row(
            children: [
              Expanded(
                child: AppHeroMetric.custom(
                  label: 'SAFE TO SPEND',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (safePerDay < 0)
                        const Text('-', style: _heroMetricStyle),
                      AmountView(
                        safePerDay.abs(),
                        formatter: Formatters.compactCurrency,
                        style: _heroMetricStyle.copyWith(
                          color: isOver
                              ? AppHeroColors.red
                              : AppHeroColors.green,
                        ),
                        maskColor: isOver
                            ? AppHeroColors.red
                            : AppHeroColors.green,
                      ),
                      const SizedBox(width: 3),
                      const Text(
                        '/ day',
                        style: TextStyle(
                          color: AppHeroColors.inkSoft,
                          fontSize: AppFontSizes.overline,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const AppHeroDivider(),
              Expanded(
                child: AppHeroMetric.custom(
                  label: 'DAILY AVG',
                  child: AmountView(
                    dailyAverage,
                    formatter: Formatters.compactCurrency,
                    style: _heroMetricStyle,
                    maskColor: AppHeroColors.ink,
                  ),
                ),
              ),
              const AppHeroDivider(),
              Expanded(
                child: AppHeroMetric(label: 'DAYS LEFT', value: '$leftDays'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BudgetSetupHero extends StatelessWidget {
  const _BudgetSetupHero({required this.onSet});

  final VoidCallback onSet;

  @override
  Widget build(BuildContext context) {
    return AppEditorialHero(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      glows: const [
        AppHeroGlow(
          color: AppHeroColors.purple,
          alpha: 0.22,
          size: 170,
          top: -56,
          right: -34,
        ),
        AppHeroGlow(
          color: AppHeroColors.green,
          alpha: 0.14,
          size: 190,
          bottom: -76,
          left: -52,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppHeroEyebrow(
            label: 'MONTHLY BUDGET',
            dotColor: AppHeroColors.purple,
          ),
          const SizedBox(height: 12),
          const Text(
            'Give every rupee\na job this month.',
            style: TextStyle(
              color: AppHeroColors.ink,
              fontSize: AppFontSizes.displayPlus,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              height: 1.16,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Set a monthly limit and Spendly will pace your spending, '
            'show what is safe to spend each day, and flag categories '
            'before they run hot.',
            style: TextStyle(
              color: AppHeroColors.inkSoft,
              fontSize: AppFontSizes.smallPlus,
              fontWeight: FontWeight.w500,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Material(
                color: AppHeroColors.ink,
                borderRadius: BorderRadius.circular(AppRadii.pill),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onSet,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          AppIcons.budget,
                          size: 14,
                          color: Color(0xFF0B0C0D),
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Set monthly budget',
                          style: TextStyle(
                            color: Color(0xFF0B0C0D),
                            fontSize: AppFontSizes.labelPlus,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Flexible(
                child: Text(
                  'Takes 10 seconds · change anytime',
                  maxLines: 2,
                  style: TextStyle(
                    color: AppHeroColors.inkSoft,
                    fontSize: AppFontSizes.overlinePlus,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Sections ──────────────────────────────────────────────────

class _CategoriesHeader extends StatelessWidget {
  const _CategoriesHeader({required this.count, required this.onEdit});

  final int count;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'Categories',
          style: TextStyle(
            color: context.textPrimary,
            fontSize: AppFontSizes.heading,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(width: 8),
        if (count > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: context.surfaceAlt,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(color: context.border.withValues(alpha: 0.7)),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                color: context.textSecondary,
                fontSize: AppFontSizes.caption,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        const Spacer(),
        _EditButton(onTap: onEdit),
      ],
    );
  }
}

class _EditButton extends StatelessWidget {
  const _EditButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = _isDark(context);
    return Tooltip(
      message: 'Edit budget & category limits',
      child: Material(
        color: context.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: context.border.withValues(alpha: isDark ? 0.9 : 0.8),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.edit, size: 13, color: context.textPrimary),
                const SizedBox(width: 5),
                Text(
                  'Edit',
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: AppFontSizes.label,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AllocationCard extends StatelessWidget {
  const _AllocationCard({
    required this.allocated,
    required this.budget,
    required this.categoryCount,
  });

  final double allocated;
  final double budget;
  final int categoryCount;

  @override
  Widget build(BuildContext context) {
    final isDark = _isDark(context);
    final purple = _purple(context);
    final ratio = budget <= 0
        ? 0.0
        : (allocated / budget).clamp(0.0, 1.0).toDouble();
    final unallocated = budget - allocated;
    final overAllocated = unallocated < -0.005;
    final accent = overAllocated ? _red(context) : purple;
    final footerColor = overAllocated ? _red(context) : context.textSecondary;
    final footerAmount = unallocated.abs();
    final footerLabel = unallocated > 0.005
        ? 'unallocated'
        : overAllocated
        ? 'over-allocated'
        : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            purple.withValues(alpha: isDark ? 0.14 : 0.09),
            purple.withValues(alpha: isDark ? 0.04 : 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: purple.withValues(alpha: isDark ? 0.24 : 0.18),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: purple.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(AppIcons.categories, size: 16, color: purple),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Category limits',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: AppFontSizes.labelPlus,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '$categoryCount ${categoryCount == 1 ? 'category' : 'categories'} capped',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: AppFontSizes.caption,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  AmountView(
                    allocated,
                    formatter: Formatters.currencyCompact,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: AppFontSizes.bodyLarge,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                    maskColor: context.textPrimary,
                  ),
                  FormattedAmountText(
                    'of ${Formatters.currencyCompact(budget)}',
                    style: TextStyle(
                      color: context.textSecondary,
                      fontSize: AppFontSizes.overlinePlus,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: SizedBox(
              height: 5,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: purple.withValues(alpha: isDark ? 0.16 : 0.12),
                  ),
                  if (ratio > 0)
                    FractionallySizedBox(
                      widthFactor: ratio,
                      alignment: Alignment.centerLeft,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: overAllocated
                                ? [_amber(context), _red(context)]
                                : [purple, _green(context)],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: footerLabel == null
                      ? Text(
                          'Fully allocated',
                          style: TextStyle(
                            color: footerColor,
                            fontSize: AppFontSizes.overlinePlus,
                            fontWeight: FontWeight.w500,
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AmountView(
                              footerAmount,
                              formatter: Formatters.currencyCompact,
                              style: TextStyle(
                                color: footerColor,
                                fontSize: AppFontSizes.overlinePlus,
                                fontWeight: FontWeight.w600,
                              ),
                              maskColor: footerColor,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              footerLabel,
                              style: TextStyle(
                                color: footerColor,
                                fontSize: AppFontSizes.overlinePlus,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${(allocated / budget * 100).toStringAsFixed(0)}% of budget',
                style: TextStyle(
                  color: accent,
                  fontSize: AppFontSizes.overlinePlus,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptySpendingCard extends StatelessWidget {
  const _EmptySpendingCard({required this.hasBudget});

  final bool hasBudget;

  @override
  Widget build(BuildContext context) {
    final isDark = _isDark(context);
    final purple = _purple(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            purple.withValues(alpha: isDark ? 0.10 : 0.07),
            context.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: context.border.withValues(alpha: isDark ? 0.8 : 0.65),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: purple.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(AppIcons.receipt, size: 20, color: purple),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No spending yet this month',
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: AppFontSizes.bodyPlus,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  hasBudget
                      ? 'Log an expense and it will appear here with its budget pace.'
                      : 'Log an expense to see where your money goes, then set limits per category.',
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: AppFontSizes.captionPlus,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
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

// ── Category card ─────────────────────────────────────────────

class _BudgetCategoryCard extends StatelessWidget {
  const _BudgetCategoryCard({
    required this.name,
    required this.icon,
    required this.iconColor,
    required this.spend,
    required this.allocated,
    required this.ratio,
    required this.overBudget,
    required this.leftDays,
  });

  final String name;
  final IconData icon;
  final Color iconColor;
  final double spend;
  final double allocated;
  final double ratio;
  final bool overBudget;
  final int leftDays;

  @override
  Widget build(BuildContext context) {
    final isDark = _isDark(context);
    final hasLimit = allocated > 0;
    final remaining = allocated - spend;
    final isNear = hasLimit && !overBudget && ratio >= 0.8;
    final statusColor = !hasLimit
        ? context.textSecondary
        : overBudget
        ? _red(context)
        : isNear
        ? _amber(context)
        : _green(context);
    final barColors = overBudget
        ? [_red(context), const Color(0xFFFF8A7A)]
        : isNear
        ? [_amber(context), _red(context)]
        : [_purple(context), _green(context)];
    final safePerDay = leftDays <= 0 ? 0.0 : remaining / leftDays;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              Colors.white.withValues(alpha: isDark ? 0.035 : 0),
              context.surface,
            ),
            context.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: overBudget
              ? _red(context).withValues(alpha: isDark ? 0.5 : 0.45)
              : context.border.withValues(alpha: isDark ? 0.8 : 0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.03),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoryIconBadge(
                icon: icon,
                color: iconColor,
                size: 40,
                iconSize: 19,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: AppFontSizes.bodyLargePlus,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AmountView(
                            spend,
                            formatter: Formatters.currencyCompact,
                            style: TextStyle(
                              color: overBudget
                                  ? _red(context)
                                  : context.textPrimary,
                              fontSize: AppFontSizes.subhead,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                            ),
                            maskColor: overBudget
                                ? _red(context)
                                : context.textPrimary,
                          ),
                          if (hasLimit) ...[
                            const SizedBox(width: 3),
                            Text(
                              '/ ',
                              style: TextStyle(
                                color: context.textSecondary,
                                fontSize: AppFontSizes.captionPlus,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            AmountView(
                              allocated,
                              formatter: Formatters.currencyCompact,
                              style: TextStyle(
                                color: context.textSecondary,
                                fontSize: AppFontSizes.small,
                                fontWeight: FontWeight.w600,
                              ),
                              maskColor: context.textSecondary,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (hasLimit)
                _PercentRing(ratio: ratio, color: statusColor)
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: context.surfaceAlt,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    border: Border.all(
                      color: context.border.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Text(
                    'NO LIMIT',
                    style: TextStyle(
                      color: context.textSecondary,
                      fontSize: AppFontSizes.microPlus,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
            ],
          ),
          if (hasLimit) ...[
            const SizedBox(height: 11),
            _BudgetBar(
              value: ratio.clamp(0.0, 1.0).toDouble(),
              colors: barColors,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AmountView(
                          remaining.abs(),
                          formatter: Formatters.currencyCompact,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: AppFontSizes.captionPlus,
                            fontWeight: FontWeight.w700,
                          ),
                          maskColor: statusColor,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          overBudget ? 'over' : 'left',
                          style: TextStyle(
                            color: statusColor,
                            fontSize: AppFontSizes.captionPlus,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  overBudget
                      ? '${(ratio * 100).toStringAsFixed(0)}% used'
                      : '${Formatters.compactCurrency(safePerDay)} / day',
                  style: TextStyle(
                    color: overBudget ? _red(context) : context.textSecondary,
                    fontSize: AppFontSizes.overlinePlus,
                    fontWeight: overBudget ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PercentRing extends StatelessWidget {
  const _PercentRing({required this.ratio, required this.color});

  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final percent = (ratio * 100).round();
    final label = percent > 999 ? '999+' : '$percent%';
    return SizedBox(
      width: 40,
      height: 40,
      child: CustomPaint(
        painter: _PercentRingPainter(
          progress: ratio.clamp(0.0, 1.0).toDouble(),
          color: color,
          trackColor: context.border,
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              color: color,
              fontSize: label.length >= 4 ? 7.2 : 8.6,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _PercentRingPainter extends CustomPainter {
  const _PercentRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 2.5;
    final basePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..color = trackColor;
    final valuePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..color = color;

    canvas.drawCircle(center, radius, basePaint);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 2,
        progress * 2 * pi,
        false,
        valuePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PercentRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor;
  }
}

class _BudgetBar extends StatelessWidget {
  const _BudgetBar({required this.value, required this.colors});

  final double value;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final progress = value.clamp(0.0, 1.0).toDouble();
    final trackColor = _isDark(context)
        ? const Color(0xFF1C1E20)
        : const Color(0xFFEDEDEF);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: SizedBox(
        height: 6,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: trackColor),
            if (progress > 0)
              FractionallySizedBox(
                widthFactor: progress,
                alignment: Alignment.centerLeft,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: colors,
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Budget editor sheet ───────────────────────────────────────

class _BudgetEditorSheet extends ConsumerStatefulWidget {
  const _BudgetEditorSheet({
    required this.monthKey,
    required this.currentBudget,
    required this.expenseCategories,
    required this.existingCategoryBudgets,
    required this.onManageCategories,
  });

  final String monthKey;
  final double currentBudget;
  final List<CategoryEntity> expenseCategories;
  final List<CategoryBudget> existingCategoryBudgets;
  final VoidCallback onManageCategories;

  @override
  ConsumerState<_BudgetEditorSheet> createState() => _BudgetEditorSheetState();
}

class _BudgetEditorSheetState extends ConsumerState<_BudgetEditorSheet> {
  late final TextEditingController _budgetController;
  late final Map<String, TextEditingController> _categoryBudgetControllers;

  @override
  void initState() {
    super.initState();
    _budgetController = TextEditingController(
      text: widget.currentBudget > 0
          ? widget.currentBudget.toStringAsFixed(2)
          : '',
    );
    _categoryBudgetControllers = {
      for (final c in widget.expenseCategories)
        c.id: TextEditingController(
          text:
              (widget.existingCategoryBudgets
                          .where((b) => b.categoryId == c.id)
                          .firstOrNull
                          ?.budgetAmount ??
                      0) >
                  0
              ? (widget.existingCategoryBudgets
                            .where((b) => b.categoryId == c.id)
                            .firstOrNull
                            ?.budgetAmount ??
                        0)
                    .toStringAsFixed(2)
              : '',
        ),
    };
  }

  @override
  void dispose() {
    _budgetController.dispose();
    for (final controller in _categoryBudgetControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save(BuildContext context) async {
    final next = Money.tryParse(_budgetController.text.trim());
    if (next == null || next < 0) return;
    await ref.read(settingsRepositoryProvider).setBudget(next);
    final db = ref.read(appDatabaseProvider);
    for (final c in widget.expenseCategories) {
      final parsed = Money.tryParse(
        _categoryBudgetControllers[c.id]!.text.trim(),
      );
      final value = parsed == null || parsed < 0
          ? 0.0
          : Money.normalize(parsed);
      await db.upsertCategoryBudget(
        CategoryBudgetsCompanion.insert(
          monthKey: widget.monthKey,
          categoryId: c.id,
          budgetAmount: value,
          budgetAmountPaise: Value(Money.toPaise(value)),
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }
    if (context.mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final monthlyBudgetValue =
        Money.tryParse(_budgetController.text.trim()) ?? 0.0;
    double totalCategoryBudget = 0.0;
    for (final c in widget.expenseCategories) {
      final val =
          Money.tryParse(_categoryBudgetControllers[c.id]!.text.trim()) ?? 0.0;
      totalCategoryBudget += val;
    }
    final isOverAllocated = totalCategoryBudget > monthlyBudgetValue;

    return AppModalSurface(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.sm,
          10,
          AppSpacing.sm,
          MediaQuery.of(context).viewInsets.bottom + AppSpacing.sm,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.border,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Edit budget',
                      style: AppTypography.sectionTitle(context).copyWith(
                        fontSize: AppFontSizes.largeHeading,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  AppIconButton(
                    icon: AppIcons.close,
                    tooltip: 'Close',
                    size: 36,
                    iconSize: 17,
                    onTap: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const _ModalFieldLabel('Monthly Budget'),
              const SizedBox(height: 6),
              TextField(
                controller: _budgetController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: AppFontSizes.heading,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
                decoration: InputDecoration(
                  hintText: 'e.g. 25000',
                  prefixText: '${AppConstants.currencySymbol} ',
                  prefixStyle: TextStyle(
                    color: context.textSecondary,
                    fontSize: AppFontSizes.heading,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Category budgets',
                      style: AppTypography.cardTitle(context).copyWith(
                        fontSize: AppFontSizes.bodyLargePlus,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  FormattedAmountText(
                    '${Formatters.currencyCompact(totalCategoryBudget)} / ${Formatters.currencyCompact(monthlyBudgetValue)}',
                    style: TextStyle(
                      color: isOverAllocated
                          ? _red(context)
                          : context.textSecondary,
                      fontSize: AppFontSizes.small,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                'Leave a category blank for no limit.',
                style: TextStyle(
                  color: context.textSecondary,
                  fontSize: AppFontSizes.captionPlus,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 10),
              ...widget.expenseCategories.map((c) {
                final icon = CategoryIconResolver.iconFor(c);
                final color = CategoryIconResolver.colorFor(
                  c,
                  brightness: Theme.of(context).brightness,
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      CategoryIconBadge(
                        icon: icon,
                        color: color,
                        size: 36,
                        iconSize: 17,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          c.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: context.textPrimary,
                            fontSize: AppFontSizes.body,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 112,
                        child: TextField(
                          controller: _categoryBudgetControllers[c.id],
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: TextStyle(
                            color: context.textPrimary,
                            fontSize: AppFontSizes.body,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: InputDecoration(
                            hintText: '0',
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            prefixText: '${AppConstants.currencySymbol} ',
                            prefixStyle: TextStyle(
                              color: context.textSecondary,
                              fontSize: AppFontSizes.label,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              if (isOverAllocated) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _red(context).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _red(context).withValues(alpha: 0.22),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(AppIcons.activity, size: 14, color: _red(context)),
                      const SizedBox(width: 7),
                      Expanded(
                        child: FormattedAmountText(
                          'Category limits exceed your monthly budget by '
                          '${Formatters.currencyCompact(totalCategoryBudget - monthlyBudgetValue)}.',
                          style: TextStyle(
                            color: _red(context),
                            fontSize: AppFontSizes.captionPlus,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              DialogActionsRow(
                cancelText: 'Close',
                confirmText: 'Save',
                onCancel: () => Navigator.pop(context),
                onConfirm: isOverAllocated ? null : () => _save(context),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onManageCategories();
                  },
                  child: const Text('Add / Manage Categories'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModalFieldLabel extends StatelessWidget {
  const _ModalFieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: TextStyle(
        color: context.textSecondary,
        fontSize: AppFontSizes.overlinePlus,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
      ),
    );
  }
}
