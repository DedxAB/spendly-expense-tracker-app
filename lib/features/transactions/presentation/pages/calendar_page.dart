import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:spendly/core/constants/app_constants.dart';
import 'package:spendly/core/constants/app_enums.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/core/widgets/amount_mask.dart';
import 'package:spendly/core/widgets/app_header.dart';
import 'package:spendly/core/widgets/transaction_row.dart';
import 'package:spendly/features/categories/domain/entities/category_entity.dart';
import 'package:spendly/features/categories/presentation/providers/categories_provider.dart';
import 'package:spendly/features/transactions/domain/entities/transaction_entity.dart';
import 'package:spendly/features/transactions/presentation/providers/transactions_provider.dart';

class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key});

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  late DateTime _displayMonth;
  late DateTime _selectedDate;
  int _monthSlide = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _displayMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  void _changeMonth(int delta) {
    final next = DateTime(_displayMonth.year, _displayMonth.month + delta, 1);
    final now = DateTime.now();
    setState(() {
      _monthSlide = delta > 0 ? 1 : -1;
      _displayMonth = next;
      _selectedDate = next.year == now.year && next.month == now.month
          ? DateTime(now.year, now.month, now.day)
          : next;
    });
  }

  void _goToToday() {
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, 1);
    setState(() {
      _monthSlide = next.isAfter(_displayMonth) ? 1 : -1;
      _displayMonth = next;
      _selectedDate = DateTime(now.year, now.month, now.day);
    });
  }

  void _selectDay(DateTime day) {
    setState(() {
      _selectedDate = day;
      if (day.year != _displayMonth.year || day.month != _displayMonth.month) {
        final next = DateTime(day.year, day.month, 1);
        _monthSlide = next.isAfter(_displayMonth) ? 1 : -1;
        _displayMonth = next;
      }
    });
  }

  void _onSwipeMonth(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < 180) return;
    _changeMonth(velocity < 0 ? 1 : -1);
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(allTransactionsProvider).valueOrNull ?? const [];
    final categories = ref.watch(allCategoriesProvider).valueOrNull ?? const [];
    final categoryById = {for (final c in categories) c.id: c};
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final expenseByDay = <int, double>{};
    for (final tx in all) {
      if (tx.type != TransactionType.expense) continue;
      if (tx.date.year != _displayMonth.year ||
          tx.date.month != _displayMonth.month) {
        continue;
      }
      expenseByDay[tx.date.day] =
          (expenseByDay[tx.date.day] ?? 0) + tx.amount;
    }

    final monthlyTotal = expenseByDay.values.fold<double>(
      0,
      (sum, value) => sum + value,
    );
    final maxDailySpend = expenseByDay.values.fold<double>(
      0,
      (max, value) => value > max ? value : max,
    );

    final selectedItems =
        all
            .where((tx) => _isSameDay(tx.date, _selectedDate))
            .toList(growable: false)
          ..sort((a, b) => b.date.compareTo(a.date));

    final selectedExpenses = selectedItems.where(
      (tx) => tx.type == TransactionType.expense,
    );
    final selectedSpend = selectedExpenses.fold<double>(
      0,
      (sum, tx) => sum + tx.amount,
    );
    final selectedIncome = selectedItems
        .where((tx) => tx.type == TransactionType.income)
        .fold<double>(0, (sum, tx) => sum + tx.amount);
    final selectedInvested = selectedItems
        .where((tx) => tx.type == TransactionType.investment)
        .fold<double>(0, (sum, tx) => sum + tx.amount);

    final categoryTotals = <String, double>{};
    for (final tx in selectedExpenses) {
      categoryTotals[tx.categoryId] =
          (categoryTotals[tx.categoryId] ?? 0) + tx.amount;
    }
    final slices = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final categorySlices = slices
        .map(
          (entry) => _CategorySlice(
            label: categoryById[entry.key]?.name ?? entry.key,
            amount: entry.value,
            color: _sliceColor(
              categoryById[entry.key],
              entry.key,
              isDark ? Brightness.dark : Brightness.light,
            ),
          ),
        )
        .toList(growable: false);

    final visibleDays = _buildVisibleDays(_displayMonth);
    final now = DateTime.now();
    final isCurrentMonth =
        _displayMonth.year == now.year && _displayMonth.month == now.month;

    return Scaffold(
      backgroundColor: context.background,
      appBar: AppHeader(
        mode: AppHeaderMode.back,
        title: 'Calendar',
        onLeadingTap: () => Navigator.of(context).maybePop(),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.smPlus,
          AppSpacing.xs,
          AppSpacing.smPlus,
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          _MonthHero(
            month: _displayMonth,
            spent: monthlyTotal,
            spendingDays: expenseByDay.length,
            averagePerDay: expenseByDay.isEmpty
                ? 0
                : monthlyTotal / expenseByDay.length,
            peakDay: maxDailySpend,
            isCurrentMonth: isCurrentMonth,
            onPrev: () => _changeMonth(-1),
            onNext: () => _changeMonth(1),
            onToday: _goToToday,
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onHorizontalDragEnd: _onSwipeMonth,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: Offset(
                      _monthSlide == 0 ? 0.03 : 0.05 * _monthSlide,
                      0,
                    ),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: _MonthGrid(
                key: ValueKey('${_displayMonth.year}-${_displayMonth.month}'),
                visibleDays: visibleDays,
                displayMonth: _displayMonth,
                selectedDate: _selectedDate,
                expenseByDay: expenseByDay,
                maxDailySpend: maxDailySpend,
                onTapDay: _selectDay,
              ),
            ),
          ),
          const SizedBox(height: 20),
          _DaySummary(
            date: _selectedDate,
            entryCount: selectedItems.length,
            expenseTotal: selectedSpend,
            incomeTotal: selectedIncome,
            investedTotal: selectedInvested,
          ),
          if (categorySlices.length > 1) ...[
            const SizedBox(height: 14),
            _CategorySplit(slices: categorySlices, total: selectedSpend),
          ],
          const SizedBox(height: 12),
          if (selectedItems.isEmpty)
            _EmptyDayCard(
              isFuture: _selectedDate.isAfter(
                DateTime(now.year, now.month, now.day),
              ),
            )
          else
            _SelectedDayCard(
              items: selectedItems,
              categoryById: categoryById,
              isDark: isDark,
            ),
        ],
      ),
    );
  }

  static Color _sliceColor(
    CategoryEntity? category,
    String fallbackKey,
    Brightness brightness,
  ) {
    if (category == null) {
      return AppIcons.getColorForCategory(
        fallbackKey,
        TransactionType.expense,
        brightness,
      );
    }
    return Formatters.parseHexColor(
      category.color,
      fallback: AppIcons.getColorForCategory(
        category.name,
        TransactionType.expense,
        brightness,
      ),
    );
  }

  static bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static List<DateTime> _buildVisibleDays(DateTime month) {
    final firstOfMonth = DateTime(month.year, month.month, 1);
    final sundayBasedIndex = firstOfMonth.weekday % 7;
    final gridStart = firstOfMonth.subtract(Duration(days: sundayBasedIndex));
    return List.generate(42, (index) {
      final day = gridStart.add(Duration(days: index));
      return DateTime(day.year, day.month, day.day);
    });
  }
}

/// Compact `1.3k` / `12k` / `1.2L` figure used inside the calendar cells and
/// the month metrics. Keeps dense numbers from wrapping.
String _compactAmount(double amount) {
  if (amount >= 100000) {
    final value = amount / 100000;
    return '${value.toStringAsFixed(value >= 10 ? 0 : 1)}L';
  }
  if (amount >= 1000) {
    final value = amount / 1000;
    return '${value.toStringAsFixed(value >= 10 ? 0 : 1)}k';
  }
  return amount.toStringAsFixed(0);
}

String _heroCurrency(double amount) =>
    '${AppConstants.currencySymbol}${_compactAmount(amount)}';

class _MonthHero extends StatelessWidget {
  const _MonthHero({
    required this.month,
    required this.spent,
    required this.spendingDays,
    required this.averagePerDay,
    required this.peakDay,
    required this.isCurrentMonth,
    required this.onPrev,
    required this.onNext,
    required this.onToday,
  });

  final DateTime month;
  final double spent;
  final int spendingDays;
  final double averagePerDay;
  final double peakDay;
  final bool isCurrentMonth;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onToday;

  static const _ink = Color(0xFFF5F5F5);
  static const _inkSoft = Color(0xFFA8AAAD);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.26 : 0.13),
            blurRadius: isDark ? 28 : 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF0A0B0C), Color(0xFF1A1C1E)],
                  ),
                ),
              ),
            ),
            Positioned(
              top: -52,
              right: -30,
              child: IgnorePointer(
                child: Container(
                  width: 168,
                  height: 168,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.homeAccentGreen.withValues(alpha: 0.18),
                        AppColors.homeAccentGreen.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -64,
              left: -40,
              child: IgnorePointer(
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.homeAccentPurple.withValues(alpha: 0.16),
                        AppColors.homeAccentPurple.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 14, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          DateFormat('MMMM yyyy').format(month),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      if (!isCurrentMonth) ...[
                        _TodayChip(onTap: onToday),
                        const SizedBox(width: 8),
                      ],
                      _MonthNavButton(
                        icon: AppIcons.chevronLeft,
                        semanticLabel: 'Previous month',
                        onTap: onPrev,
                      ),
                      const SizedBox(width: 6),
                      _MonthNavButton(
                        icon: AppIcons.chevronRight,
                        semanticLabel: 'Next month',
                        onTap: onNext,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: AppColors.homeAccentGreen.withValues(
                            alpha: spendingDays == 0 ? 0.35 : 1,
                          ),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'SPENT THIS MONTH',
                        style: TextStyle(
                          color: _inkSoft,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: AmountView(
                      spent,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1,
                        height: 1,
                      ),
                      maskColor: _ink,
                      maxLines: 1,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroMetric(
                          label: 'SPEND DAYS',
                          value: spendingDays == 0 ? '—' : '$spendingDays',
                        ),
                      ),
                      const _HeroDivider(),
                      Expanded(
                        child: _HeroMetric(
                          label: 'DAILY AVG',
                          value: spendingDays == 0
                              ? '—'
                              : _heroCurrency(averagePerDay),
                        ),
                      ),
                      const _HeroDivider(),
                      Expanded(
                        child: _HeroMetric(
                          label: 'PEAK DAY',
                          value: peakDay == 0 ? '—' : _heroCurrency(peakDay),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: _MonthHero._inkSoft,
            fontSize: 8,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: _MonthHero._ink,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
          ),
        ),
      ],
    );
  }
}

class _HeroDivider extends StatelessWidget {
  const _HeroDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 24,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      color: Colors.white.withValues(alpha: 0.1),
    );
  }
}

class _TodayChip extends StatelessWidget {
  const _TodayChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          child: Text(
            'TODAY',
            style: TextStyle(
              color: _MonthHero._ink,
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthNavButton extends StatelessWidget {
  const _MonthNavButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: Colors.white.withValues(alpha: 0.08),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 32,
            height: 32,
            child: Icon(icon, size: 17, color: _MonthHero._ink),
          ),
        ),
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    super.key,
    required this.visibleDays,
    required this.displayMonth,
    required this.selectedDate,
    required this.expenseByDay,
    required this.maxDailySpend,
    required this.onTapDay,
  });

  final List<DateTime> visibleDays;
  final DateTime displayMonth;
  final DateTime selectedDate;
  final Map<int, double> expenseByDay;
  final double maxDailySpend;
  final ValueChanged<DateTime> onTapDay;

  static const _weekdays = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 9),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.border.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.03),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              for (final weekday in _weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      weekday,
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: visibleDays.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisExtent: 52,
              crossAxisSpacing: 3,
              mainAxisSpacing: 3,
            ),
            itemBuilder: (context, index) {
              final day = visibleDays[index];
              final isCurrentMonth =
                  day.month == displayMonth.month &&
                  day.year == displayMonth.year;
              final isSelected =
                  day.year == selectedDate.year &&
                  day.month == selectedDate.month &&
                  day.day == selectedDate.day;
              final isToday =
                  day.year == now.year &&
                  day.month == now.month &&
                  day.day == now.day;
              final spend = isCurrentMonth
                  ? (expenseByDay[day.day] ?? 0.0)
                  : 0.0;
              final hasSpend = spend > 0;
              final intensity = hasSpend && maxDailySpend > 0
                  ? math.sqrt((spend / maxDailySpend).clamp(0.0, 1.0).toDouble())
                  : 0.0;

              final fill = isSelected
                  ? context.textPrimary
                  : hasSpend
                  ? Color.alphaBlend(
                      context.textPrimary.withValues(
                        alpha: 0.04 + intensity * 0.11,
                      ),
                      context.surface,
                    )
                  : Colors.transparent;
              final dayColor = isSelected
                  ? context.surface
                  : isCurrentMonth
                  ? context.textPrimary
                  : context.textPrimary.withValues(alpha: 0.26);
              final amountColor = isSelected
                  ? context.surface.withValues(alpha: 0.75)
                  : hasSpend
                  ? context.textSecondary
                  : Colors.transparent;

              return Semantics(
                button: true,
                selected: isSelected,
                label: hasSpend
                    ? '${DateFormat('d MMMM yyyy').format(day)}, '
                          'spent ${Formatters.currency(spend)}'
                    : DateFormat('d MMMM yyyy').format(day),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('day-${day.year}-${day.month}-${day.day}'),
                    onTap: () => onTapDay(day),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOut,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: fill,
                        borderRadius: BorderRadius.circular(14),
                        border: isToday && !isSelected
                            ? Border.all(
                                color: AppColors.homeAccentGreen,
                                width: 1.4,
                              )
                            : null,
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${day.day}',
                                style: TextStyle(
                                  color: dayColor,
                                  fontSize: 12.5,
                                  fontWeight: isSelected || isToday
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  height: 1.05,
                                ),
                              ),
                              if (hasSpend) ...[
                                const SizedBox(height: 2),
                                Text(
                                  _compactAmount(spend),
                                  style: TextStyle(
                                    color: amountColor,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.1,
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DaySummary extends StatelessWidget {
  const _DaySummary({
    required this.date,
    required this.entryCount,
    required this.expenseTotal,
    required this.incomeTotal,
    required this.investedTotal,
  });

  final DateTime date;
  final int entryCount;
  final double expenseTotal;
  final double incomeTotal;
  final double investedTotal;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;

    late final String label;
    late final double value;
    late final Color valueColor;
    if (expenseTotal > 0) {
      label = 'SPENT';
      value = expenseTotal;
      valueColor = context.textPrimary;
    } else if (incomeTotal > 0) {
      label = 'RECEIVED';
      value = incomeTotal;
      valueColor = context.homeAccentGreen;
    } else if (investedTotal > 0) {
      label = 'INVESTED';
      value = investedTotal;
      valueColor = AppColors.homeAccentPurple;
    } else {
      label = 'NO SPEND';
      value = 0;
      valueColor = context.textPrimary;
    }

    final countLabel = entryCount == 1 ? '1 entry' : '$entryCount entries';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${date.day}',
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1,
                    height: 0.95,
                  ),
                ),
                const SizedBox(width: 9),
                Padding(
                  padding: const EdgeInsets.only(bottom: 1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            DateFormat('EEEE').format(date).toUpperCase(),
                            style: TextStyle(
                              color: context.textSecondary,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                          ),
                          if (isToday) ...[
                            const SizedBox(width: 6),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: const BoxDecoration(
                                color: AppColors.homeAccentGreen,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'TODAY',
                              style: TextStyle(
                                color: context.homeAccentGreen,
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        DateFormat('MMMM yyyy').format(date),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.textSecondary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 148),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  countLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 4),
                if (entryCount > 0)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$label ',
                          style: TextStyle(
                            color: context.textSecondary,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        AmountView(
                          value,
                          style: TextStyle(
                            color: valueColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                          ),
                          maskColor: valueColor,
                          maxLines: 1,
                        ),
                      ],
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

class _CategorySlice {
  const _CategorySlice({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final double amount;
  final Color color;
}

class _CategorySplit extends StatelessWidget {
  const _CategorySplit({required this.slices, required this.total});

  final List<_CategorySlice> slices;
  final double total;

  @override
  Widget build(BuildContext context) {
    final visible = slices.length > 4 ? slices.sublist(0, 4) : slices;
    final overflowCount = slices.length - visible.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: SizedBox(
            height: 6,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < visible.length; index++) ...[
                  if (index > 0) const SizedBox(width: 2),
                  Expanded(
                    flex: math.max(
                      1,
                      ((visible[index].amount / total) * 1000).round(),
                    ),
                    child: ColoredBox(color: visible[index].color),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 14,
          runSpacing: 7,
          children: [
            for (final slice in visible)
              _SliceLegend(slice: slice),
            if (overflowCount > 0)
              Text(
                '+$overflowCount more',
                style: TextStyle(
                  color: context.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SliceLegend extends StatelessWidget {
  const _SliceLegend({required this.slice});

  final _CategorySlice slice;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            color: slice.color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 96),
          child: Text(
            slice.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          _heroCurrency(slice.amount),
          style: TextStyle(
            color: context.textPrimary,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _EmptyDayCard extends StatelessWidget {
  const _EmptyDayCard({required this.isFuture});

  final bool isFuture;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.border.withValues(alpha: 0.65)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  context.textPrimary.withValues(alpha: 0.07),
                  context.textPrimary.withValues(alpha: 0.02),
                ],
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              AppIcons.receipt,
              size: 18,
              color: context.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isFuture ? 'Nothing yet' : 'No entries',
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isFuture
                      ? 'This day is still ahead of you.'
                      : 'No transactions were logged on this day.',
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: 11.5,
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

class _SelectedDayCard extends StatelessWidget {
  const _SelectedDayCard({
    required this.items,
    required this.categoryById,
    required this.isDark,
  });

  final List<TransactionEntity> items;
  final Map<String, CategoryEntity> categoryById;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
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
          color: context.border.withValues(alpha: isDark ? 0.8 : 0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.035),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < items.length; index++)
            TransactionRow.fromEntity(
              tx: items[index],
              categoryById: categoryById,
              dateLabel: _timeLabel(items[index]),
              isLast: index == items.length - 1,
              brightness: isDark ? Brightness.dark : Brightness.light,
            ),
        ],
      ),
    );
  }
}

String _timeLabel(TransactionEntity tx) {
  final date = tx.date;
  if (date.hour == 0 && date.minute == 0) return '';
  return DateFormat('h:mm a').format(date);
}
