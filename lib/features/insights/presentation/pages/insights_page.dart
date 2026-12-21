import 'dart:io';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:spendly/core/constants/app_constants.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/core/widgets/amount_mask.dart';
import 'package:spendly/core/widgets/app_header.dart';
import 'package:spendly/core/widgets/app_toast.dart';
import 'package:spendly/features/insights/domain/entities/expense_slice.dart';
import 'package:spendly/features/insights/domain/entities/insight_point.dart';
import 'package:spendly/features/insights/presentation/providers/insights_provider.dart';
import 'package:spendly/features/insights/presentation/services/insights_export_service.dart';
import 'package:spendly/features/user/presentation/providers/user_profile_provider.dart';

const _kGreen = Color(0xFF38D97A);
const _kAmber = Color(0xFFF5B83D);
const _kRed = Color(0xFFFF5C6C);
const _kPurple = Color(0xFF8B5CF6);
const _kBlue = Color(0xFF5A9FDB);
const _kGreenLight = Color(0xFF0E9C58);
const _kAmberLight = Color(0xFFA87409);
const _kRedLight = Color(0xFFE03550);
const _kPurpleLight = Color(0xFF7157D8);
const _kBlueLight = Color(0xFF3D7FBF);

const _kHeroInk = Color(0xFFF5F5F5);
const _kHeroInkSoft = Color(0xFFA8AAAD);
const _kHeroGreen = Color(0xFF3DD07B);
const _kHeroAmber = Color(0xFFE8B830);
const _kHeroRed = Color(0xFFFF6B78);

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _green(BuildContext context) => _isDark(context) ? _kGreen : _kGreenLight;

Color _amber(BuildContext context) => _isDark(context) ? _kAmber : _kAmberLight;

Color _red(BuildContext context) => _isDark(context) ? _kRed : _kRedLight;

Color _purple(BuildContext context) =>
    _isDark(context) ? _kPurple : _kPurpleLight;

Color _blue(BuildContext context) => _isDark(context) ? _kBlue : _kBlueLight;

Color _track(BuildContext context) =>
    _isDark(context) ? const Color(0xFF1C1E20) : const Color(0xFFEDEDEF);

/// Currency without the trailing `.00` for compact editorial labels.
String _money(num value) {
  final formatted = Formatters.currency(value);
  return formatted.endsWith('.00')
      ? formatted.substring(0, formatted.length - 3)
      : formatted;
}

class InsightsPage extends ConsumerWidget {
  const InsightsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(insightsSelectedMonthProvider);
    final isYearly =
        ref.watch(insightsViewModeProvider) == InsightsViewMode.yearly;
    final incomeExpense =
        ref.watch(incomeVsExpenseProvider).valueOrNull ??
        const {'income': 0.0, 'expense': 0.0};
    final prevIncomeExpense = ref
        .watch(previousIncomeVsExpenseProvider)
        .valueOrNull;
    final distributionAsync = ref.watch(expenseDistributionProvider);
    final prevDistributionAsync = ref.watch(
      previousExpenseDistributionProvider,
    );
    final trend = ref.watch(dailyTrendProvider);
    final paymentModeAsync = ref.watch(paymentModeBreakdownProvider);
    final change = ref.watch(expenseChangePercentProvider).valueOrNull ?? 0.0;
    final projected = ref.watch(projectedExpenseProvider).valueOrNull ?? 0.0;
    final monthlyBudget = ref.watch(monthlyBudgetProvider);

    final income = (incomeExpense['income'] ?? 0).toDouble();
    final expense = (incomeExpense['expense'] ?? 0).toDouble();
    final prevExpense = ((prevIncomeExpense?['expense'] ?? 0).toDouble());
    final distribution = distributionAsync.valueOrNull ?? const <ExpenseSlice>[];
    final previousDistribution =
        prevDistributionAsync.valueOrNull ?? const <ExpenseSlice>[];
    final trendPoints = trend.valueOrNull ?? const <InsightPoint>[];
    final signals = _buildSignals(
      context,
      change: change,
      expense: expense,
      prevExpense: prevExpense,
      income: income,
      budget: monthlyBudget,
      projected: projected,
      isYearly: isYearly,
      month: month,
      distribution: distribution,
      trend: trendPoints,
    );

    return Scaffold(
      backgroundColor: context.background,
      appBar: AppHeader(
        mode: AppHeaderMode.back,
        title: 'Analytics',
        onLeadingTap: () => Navigator.of(context).maybePop(),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          14,
          AppSpacing.xs,
          14,
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          _PeriodBar(month: month, isYearly: isYearly),
          const SizedBox(height: 14),
          _OverviewHero(
            income: income,
            expense: expense,
            budget: monthlyBudget,
            projected: projected,
            change: change,
            month: month,
            isYearly: isYearly,
          ),
          const SizedBox(height: 14),
          distributionAsync.when(
            data: (data) => _WhereItWent(
              distribution: data,
              previous: previousDistribution,
              totalExpense: expense,
              isYearly: isYearly,
              month: month,
            ),
            loading: () => const _CardSkeleton(height: 260),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 14),
          _RhythmCard(
            trend: trend,
            isYearly: isYearly,
            budget: monthlyBudget,
            month: month,
          ),
          const SizedBox(height: 14),
          paymentModeAsync.when(
            data: (breakdown) => _PaymentMixCard(
              breakdown: breakdown,
              expense: expense,
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          if (signals.isNotEmpty) ...[
            const SizedBox(height: 14),
            _SignalsCard(signals: signals),
          ],
          const SizedBox(height: 14),
          _ExportReportTile(onPressed: () => _exportPdf(context, ref)),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}

Future<void> _exportPdf(BuildContext context, WidgetRef ref) async {
  try {
    final month = ref.read(insightsSelectedMonthProvider);
    final isYearly =
        ref.read(insightsViewModeProvider) == InsightsViewMode.yearly;
    final incomeExpense =
        ref.read(incomeVsExpenseProvider).valueOrNull ??
        const {'income': 0.0, 'expense': 0.0};
    final distribution =
        ref.read(expenseDistributionProvider).valueOrNull ?? const [];
    final change = ref.read(expenseChangePercentProvider).valueOrNull;
    final budget = ref.read(monthlyBudgetProvider);
    final projected = ref.read(projectedExpenseProvider).valueOrNull ?? 0.0;
    final trend = ref.read(dailyTrendProvider).valueOrNull ?? const [];
    final yearlyBars =
        ref.read(yearlyIncomeVsExpenseProvider).valueOrNull ?? const [];

    final userProfile = ref.read(userProfileProvider).valueOrNull;
    final userName = userProfile != null && userProfile.name.trim().isNotEmpty
        ? userProfile.name.trim()
        : null;

    final service = InsightsExportService();

    final lucideData = await rootBundle.load('assets/fonts/lucide/Lucide.ttf');
    final lucideFont = pw.Font.ttf(lucideData);

    final baseFontData = await rootBundle.load(
      'assets/fonts/general_sans/GeneralSans-Regular.ttf',
    );
    final baseFont = pw.Font.ttf(baseFontData);

    final incomeVal = (incomeExpense['income'] ?? 0).toDouble();
    final expenseVal = (incomeExpense['expense'] ?? 0).toDouble();
    final prevExpenseVal =
        (ref.read(previousIncomeVsExpenseProvider).valueOrNull?['expense'] ??
                0.0)
            .toDouble();

    final pdfBytes = await service.exportPdf(
      month: month,
      isYearly: isYearly,
      userName: userName,
      income: incomeVal,
      expense: expenseVal,
      prevExpense: prevExpenseVal,
      changePercent: change,
      distribution: distribution,
      paymentMode: const {},
      budget: budget,
      projected: projected,
      trend: trend,
      yearlyBars: yearlyBars,
      lucideFont: lucideFont,
      baseFont: baseFont,
    );

    final tempDir = await getTemporaryDirectory();
    final fileName =
        'Spendly_Report_${DateFormat('yyyy-MM').format(month)}.pdf';
    final tempFile = File('${tempDir.path}/$fileName');
    await tempFile.writeAsBytes(pdfBytes);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(tempFile.path, mimeType: 'application/pdf')],
        subject: 'Spendly Report',
        text:
            'Spendly Analytics Report - ${DateFormat('MMMM yyyy').format(month)}',
      ),
    );
  } catch (e) {
    if (context.mounted) {
      showAppToast(context, 'Export failed', style: AppToastStyle.error);
    }
  }
}

// ── Shared chrome ─────────────────────────────────────────────

class _AnalyticsCard extends StatelessWidget {
  const _AnalyticsCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = _isDark(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: context.border.withValues(alpha: isDark ? 0.8 : 0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _CardHeading extends StatelessWidget {
  const _CardHeading({
    required this.eyebrow,
    required this.title,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow,
                style: TextStyle(
                  color: context.textSecondary,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.25,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 10), trailing!],
      ],
    );
  }
}

class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return _AnalyticsCard(
      child: SizedBox(
        height: height,
        child: const Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
    );
  }
}

// ── Period bar ────────────────────────────────────────────────

class _PeriodBar extends ConsumerWidget {
  const _PeriodBar({required this.month, required this.isYearly});

  final DateTime month;
  final bool isYearly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final earliest = DateTime(AppConstants.earliestYear, 1, 1);
    final limit = DateTime(now.year, now.month, 1);
    final previousDate = isYearly
        ? DateTime(month.year - 1, 1, 1)
        : DateTime(month.year, month.month - 1, 1);
    final nextDate = isYearly
        ? DateTime(month.year + 1, 1, 1)
        : DateTime(month.year, month.month + 1, 1);
    final canGoPrevious = previousDate.isAfter(earliest) || previousDate.isAtSameMomentAs(earliest);
    final canGoNext = !nextDate.isAfter(limit);

    void previous() {
      ref.read(insightsSelectedMonthProvider.notifier).update((m) {
        final target = isYearly
            ? DateTime(m.year - 1, 1, 1)
            : DateTime(m.year, m.month - 1, 1);
        return target.isBefore(earliest) ? earliest : target;
      });
    }

    void next() {
      ref.read(insightsSelectedMonthProvider.notifier).update((m) {
        final target = isYearly
            ? DateTime(m.year + 1, 1, 1)
            : DateTime(m.year, m.month + 1, 1);
        return target.isAfter(limit) ? limit : target;
      });
    }

    void pickPeriod() async {
      final picked = await showDatePicker(
        context: context,
        initialDate: isYearly ? DateTime(month.year, 1, 1) : month,
        firstDate: DateTime(AppConstants.earliestYear),
        lastDate: now,
        initialDatePickerMode: DatePickerMode.year,
      );
      if (picked == null) return;
      ref.read(insightsSelectedMonthProvider.notifier).state = DateTime(
        picked.year,
        isYearly ? 1 : picked.month,
        1,
      );
    }

    final label = isYearly
        ? month.year.toString()
        : DateFormat('MMMM yyyy').format(month);

    return Column(
      children: [
        Row(
          children: [
            _NavButton(
              icon: AppIcons.chevronLeft,
              onTap: canGoPrevious ? previous : null,
            ),
            Expanded(
              child: Center(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: pickPeriod,
                    customBorder: const StadiumBorder(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: context.surface,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        border: Border.all(
                          color: context.border.withValues(alpha: 0.8),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            AppIcons.calendar,
                            size: 13,
                            color: context.textSecondary,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            label,
                            style: TextStyle(
                              color: context.textPrimary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.1,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            AppIcons.chevronDown,
                            size: 13,
                            color: context.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _NavButton(
              icon: AppIcons.chevronRight,
              onTap: canGoNext ? next : null,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: context.surface,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(
              color: context.border.withValues(alpha: 0.8),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ViewSegment(
                label: 'Monthly',
                selected: !isYearly,
                onTap: () {
                  if (isYearly) {
                    ref.read(insightsViewModeProvider.notifier).state =
                        InsightsViewMode.monthly;
                  }
                },
              ),
              _ViewSegment(
                label: 'Yearly',
                selected: isYearly,
                onTap: () {
                  if (!isYearly) {
                    ref.read(insightsViewModeProvider.notifier).state =
                        InsightsViewMode.yearly;
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: context.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: BorderSide(color: context.border.withValues(alpha: 0.8)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(
            icon,
            size: 18,
            color: context.textPrimary.withValues(alpha: enabled ? 1 : 0.28),
          ),
        ),
      ),
    );
  }
}

class _ViewSegment extends StatelessWidget {
  const _ViewSegment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$label view',
      child: Material(
        color: selected ? context.textPrimary : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? context.surface : context.textSecondary,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Overview hero ─────────────────────────────────────────────

class _OverviewHero extends StatelessWidget {
  const _OverviewHero({
    required this.income,
    required this.expense,
    required this.budget,
    required this.projected,
    required this.change,
    required this.month,
    required this.isYearly,
  });

  final double income;
  final double expense;
  final double budget;
  final double projected;
  final double change;
  final DateTime month;
  final bool isYearly;

  @override
  Widget build(BuildContext context) {
    final isDark = _isDark(context);
    final now = DateTime.now();
    final isCurrentPeriod = isYearly
        ? month.year == now.year
        : month.year == now.year && month.month == now.month;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final daysElapsed = isCurrentPeriod
        ? (isYearly ? now.day : now.day)
        : daysInMonth;
    final monthsElapsed = isYearly
        ? (month.year == now.year ? now.month : 12)
        : 1;

    final rateValue = isYearly
        ? (monthsElapsed <= 0 ? 0.0 : expense / monthsElapsed)
        : (daysElapsed <= 0 ? 0.0 : expense / daysElapsed);
    final rateLabel = isYearly ? '/ mo' : '/ day';

    final hasIncome = income > 0;
    final savings = income - expense;
    final ratio = hasIncome ? (savings / income) * 100 : 0.0;
    final isOverspent = hasIncome && savings < 0;
    final savedColor = !hasIncome
        ? _kHeroInkSoft
        : isOverspent
        ? _kHeroRed
        : ratio >= 20
        ? _kHeroGreen
        : _kHeroAmber;
    final savedText = !hasIncome
        ? 'No income logged this period'
        : isOverspent
        ? 'Overspent ${_money(savings.abs())}'
        : 'Saved ${_money(savings)} · ${ratio.toStringAsFixed(0)}% of income';

    final hasBudget = budget > 0;
    final comparedExpense =
        isYearly && monthsElapsed > 0 ? expense / monthsElapsed : expense;
    final usage = hasBudget ? (comparedExpense / budget).clamp(0.0, 1.0) : 0.0;
    final remaining = budget - comparedExpense;
    final isOverBudget = hasBudget && comparedExpense > budget;

    final projectedTotal = isYearly
        ? (monthsElapsed <= 0 ? 0.0 : (expense / monthsElapsed) * 12)
        : projected;
    final projectionBudget = isYearly ? budget * 12 : budget;
    final willExceed = hasBudget && projectedTotal > projectionBudget;

    final eyebrow = isYearly
        ? 'OVERVIEW · ${month.year}'
        : 'OVERVIEW · ${DateFormat('MMMM').format(month).toUpperCase()}';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.26 : 0.12),
            blurRadius: isDark ? 26 : 20,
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
              top: -54,
              right: -28,
              child: IgnorePointer(
                child: Container(
                  width: 158,
                  height: 158,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _kPurple.withValues(alpha: 0.18),
                        _kPurple.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -66,
              left: -42,
              child: IgnorePointer(
                child: Container(
                  width: 176,
                  height: 176,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _kGreen.withValues(alpha: 0.13),
                        _kGreen.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          eyebrow,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _kHeroInkSoft,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.3,
                          ),
                        ),
                      ),
                      if (change.abs() >= 0.05) ...[
                        const SizedBox(width: 8),
                        _HeroDeltaPill(change: change),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: AmountView(
                            expense,
                            formatter: _money,
                            style: const TextStyle(
                              color: _kHeroInk,
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.0,
                              height: 1.05,
                            ),
                            maskColor: _kHeroInk,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Padding(
                        padding: EdgeInsets.only(bottom: 2),
                        child: Text(
                          'spent',
                          style: TextStyle(
                            color: _kHeroInkSoft,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: savedColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          savedText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: savedColor,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroMetric(
                          label: 'INCOME',
                          child: AmountView(
                            income,
                            formatter: _money,
                            style: _heroValueStyle,
                            maskColor: _kHeroInk,
                          ),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        margin: const EdgeInsets.symmetric(horizontal: 12),
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                      Expanded(
                        child: _HeroMetric(
                          label: 'BURN RATE',
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: AmountView(
                                  rateValue,
                                  formatter: _money,
                                  style: _heroValueStyle,
                                  maskColor: _kHeroInk,
                                ),
                              ),
                              const SizedBox(width: 3),
                              Text(
                                rateLabel,
                                style: const TextStyle(
                                  color: _kHeroInkSoft,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (hasBudget) ...[
                    const SizedBox(height: 12),
                    Container(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          isYearly ? 'Budget · avg / mo' : 'Budget',
                          style: const TextStyle(
                            color: _kHeroInkSoft,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          isOverBudget
                              ? '${_money(remaining.abs())} over'
                              : '${_money(remaining)} left',
                          style: TextStyle(
                            color: isOverBudget ? _kHeroRed : _kHeroGreen,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _HeroProgressBar(
                      value: usage,
                      colors: isOverBudget
                          ? [_kHeroRed, _kRed]
                          : usage >= 0.8
                          ? [_kHeroAmber, _kHeroRed]
                          : [_kPurple, _kHeroGreen],
                    ),
                    const SizedBox(height: 7),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${(usage * 100).toStringAsFixed(0)}% used',
                          style: const TextStyle(
                            color: _kHeroInkSoft,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (projectedTotal > 0)
                                Text(
                                  isYearly
                                      ? 'Projected EoY ${_money(projectedTotal)}'
                                      : 'Projected ${_money(projectedTotal)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _kHeroInkSoft,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              if (willExceed)
                                Text(
                                  'over by ${_money(projectedTotal - projectionBudget)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _kHeroRed,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ] else if (projectedTotal > 0) ...[
                    const SizedBox(height: 12),
                    Container(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Text(
                          'Projected',
                          style: TextStyle(
                            color: _kHeroInkSoft,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          isYearly
                              ? 'EoY ${_money(projectedTotal)}'
                              : _money(projectedTotal),
                          style: const TextStyle(
                            color: _kHeroInk,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _heroValueStyle = TextStyle(
  color: _kHeroInk,
  fontSize: 12.5,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.1,
);

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.label, required this.child});

  final String label;
  final Widget child;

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
            color: _kHeroInkSoft,
            fontSize: 8,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: child,
        ),
      ],
    );
  }
}

class _HeroDeltaPill extends StatelessWidget {
  const _HeroDeltaPill({required this.change});

  final double change;

  @override
  Widget build(BuildContext context) {
    final up = change > 0;
    final color = up ? _kHeroRed : _kHeroGreen;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            up ? AppIcons.trendingUp : AppIcons.trendingDown,
            size: 11,
            color: color,
          ),
          const SizedBox(width: 3),
          Text(
            '${up ? '+' : ''}${change.toStringAsFixed(1)}%',
            style: TextStyle(
              color: color,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroProgressBar extends StatelessWidget {
  const _HeroProgressBar({required this.value, required this.colors});

  final double value;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final progress = value.clamp(0.0, 1.0).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: SizedBox(
        height: 6,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: Colors.white.withValues(alpha: 0.1)),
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

// ── Where it went (donut + legend) ────────────────────────────

class _DonutSlice {
  const _DonutSlice({
    required this.label,
    required this.total,
    required this.previous,
    required this.color,
    this.isOther = false,
  });

  final String label;
  final double total;
  final double previous;
  final Color color;
  final bool isOther;
}

List<_DonutSlice> _buildDonutSlices(
  BuildContext context,
  List<ExpenseSlice> distribution,
  List<ExpenseSlice> previous,
) {
  final sorted = [...distribution]..sort((a, b) => b.total.compareTo(a.total));
  final prevByCategory = <String, double>{};
  for (final p in previous) {
    prevByCategory[p.category] = (prevByCategory[p.category] ?? 0) + p.total;
  }
  const palette = [
    _kPurple,
    _kBlue,
    _kGreen,
    _kAmber,
    Color(0xFFFF7A90),
    Color(0xFF2DD4BF),
  ];

  Color colorFor(int index, ExpenseSlice slice) {
    final parsed = Formatters.parseHexColor(
      slice.color,
      fallback: palette[index % palette.length],
    );
    return parsed;
  }

  if (sorted.length <= 6) {
    return [
      for (var i = 0; i < sorted.length; i++)
        _DonutSlice(
          label: sorted[i].category,
          total: sorted[i].total,
          previous: prevByCategory[sorted[i].category] ?? 0,
          color: colorFor(i, sorted[i]),
        ),
    ];
  }

  final top = sorted.take(5).toList(growable: false);
  final rest = sorted.skip(5).toList(growable: false);
  final restTotal = rest.fold<double>(0, (sum, s) => sum + s.total);
  final restPrevious = rest.fold<double>(
    0,
    (sum, s) => sum + (prevByCategory[s.category] ?? 0),
  );
  return [
    for (var i = 0; i < top.length; i++)
      _DonutSlice(
        label: top[i].category,
        total: top[i].total,
        previous: prevByCategory[top[i].category] ?? 0,
        color: colorFor(i, top[i]),
      ),
    _DonutSlice(
      label: 'Other',
      total: restTotal,
      previous: restPrevious,
      color: _isDark(context) ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
      isOther: true,
    ),
  ];
}

class _WhereItWent extends StatelessWidget {
  const _WhereItWent({
    required this.distribution,
    required this.previous,
    required this.totalExpense,
    required this.isYearly,
    required this.month,
  });

  final List<ExpenseSlice> distribution;
  final List<ExpenseSlice> previous;
  final double totalExpense;
  final bool isYearly;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final slices = _buildDonutSlices(context, distribution, previous);
    final periodLabel = isYearly
        ? '${month.year}'
        : DateFormat('MMMM').format(month);

    return _AnalyticsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeading(
            eyebrow: 'SPENDING MIX',
            title: 'Where it went',
            trailing: slices.isEmpty
                ? null
                : Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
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
                      '${distribution.length} '
                      '${distribution.length == 1 ? 'category' : 'categories'}',
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
          ),
          if (slices.isEmpty) ...[
            const SizedBox(height: 18),
            _EmptyState(
              icon: AppIcons.chartPie,
              color: _purple(context),
              title: 'Nothing spent yet',
              caption:
                  'Your category breakdown for $periodLabel will appear here.',
            ),
            const SizedBox(height: 8),
          ] else ...[
            const SizedBox(height: 18),
            Center(
              child: _DonutChart(slices: slices, total: totalExpense),
            ),
            const SizedBox(height: 14),
            Container(
              height: 1,
              color: context.border.withValues(alpha: 0.55),
            ),
            for (var i = 0; i < slices.length; i++) ...[
              _CategoryLegendRow(
                slice: slices[i],
                total: totalExpense,
              ),
              if (i < slices.length - 1)
                Padding(
                  padding: const EdgeInsets.only(left: 44),
                  child: Container(
                    height: 1,
                    color: context.border.withValues(alpha: 0.4),
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.color,
    required this.title,
    required this.caption,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.12),
              border: Border.all(color: color.withValues(alpha: 0.2)),
            ),
            child: Icon(icon, size: 21, color: color),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.textSecondary,
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutChart extends StatelessWidget {
  const _DonutChart({required this.slices, required this.total});

  final List<_DonutSlice> slices;
  final double total;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        return SizedBox(
          width: 170,
          height: 170,
          child: CustomPaint(
            painter: _DonutPainter(
              slices: slices,
              total: total,
              progress: progress,
              trackColor: _track(context),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'TOTAL',
                    style: TextStyle(
                      color: context.textSecondary,
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 96,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AmountView(
                        total,
                        formatter: _money,
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                        maskColor: context.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'spent',
                    style: TextStyle(
                      color: context.textSecondary,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.slices,
    required this.total,
    required this.progress,
    required this.trackColor,
  });

  final List<_DonutSlice> slices;
  final double total;
  final double progress;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = trackColor,
    );

    if (total <= 0 || progress <= 0) return;

    final multi = slices.length > 1;
    const gap = 0.05;
    var start = -math.pi / 2;
    for (final slice in slices) {
      final fraction = (slice.total / total).clamp(0.0, 1.0);
      final fullSweep = fraction * 2 * math.pi * progress;
      final sweep = multi ? math.max(0.0, fullSweep - gap) : fullSweep;
      if (sweep > 0) {
        canvas.drawArc(
          rect,
          multi ? start + gap / 2 : start,
          sweep,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..strokeCap = StrokeCap.butt
            ..color = slice.color,
        );
      }
      start += fullSweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.total != total ||
        oldDelegate.slices != slices ||
        oldDelegate.trackColor != trackColor;
  }
}

class _CategoryLegendRow extends StatelessWidget {
  const _CategoryLegendRow({required this.slice, required this.total});

  final _DonutSlice slice;
  final double total;

  @override
  Widget build(BuildContext context) {
    final share = total <= 0 ? 0.0 : (slice.total / total) * 100;
    final icon = slice.isOther
        ? AppIcons.categories
        : AppIcons.getIconForCategory(slice.label);
    final delta = slice.previous > 0
        ? ((slice.total - slice.previous) / slice.previous) * 100
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  slice.color.withValues(alpha: 0.26),
                  slice.color.withValues(alpha: 0.08),
                ],
              ),
              border: Border.all(color: slice.color.withValues(alpha: 0.22)),
            ),
            child: Icon(icon, size: 15.5, color: slice.color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        slice.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                    if (delta != null && delta.abs() >= 1) ...[
                      const SizedBox(width: 6),
                      _DeltaChip(delta: delta),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${share.toStringAsFixed(share >= 10 ? 0 : 1)}% of spend',
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AmountView(
            slice.total,
            formatter: _money,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: context.textPrimary,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeltaChip extends StatelessWidget {
  const _DeltaChip({required this.delta});

  final double delta;

  @override
  Widget build(BuildContext context) {
    final up = delta > 0;
    final color = up ? _red(context) : _green(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        '${up ? '+' : ''}${delta.toStringAsFixed(0)}%',
        style: TextStyle(
          color: color,
          fontSize: 8,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ── Rhythm (trend) ────────────────────────────────────────────

class _RhythmCard extends StatelessWidget {
  const _RhythmCard({
    required this.trend,
    required this.isYearly,
    required this.budget,
    required this.month,
  });

  final AsyncValue<List<InsightPoint>> trend;
  final bool isYearly;
  final double budget;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final points = trend.valueOrNull ?? const <InsightPoint>[];
    final chartPoints = _buildTrendChartPoints(points, isYearly);

    return _AnalyticsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeading(
            eyebrow: 'RHYTHM',
            title: isYearly ? 'Month by month' : 'Week by week',
            trailing: chartPoints.length >= 2
                ? _TrendPill(points: points, isYearly: isYearly)
                : null,
          ),
          const SizedBox(height: 14),
          trend.when(
            loading: () => const SizedBox(
              height: 190,
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            error: (_, __) => SizedBox(
              height: 190,
              child: Center(
                child: Text(
                  'Trend unavailable',
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
            data: (data) {
              final built = _buildTrendChartPoints(data, isYearly);
              if (built.isEmpty) {
                return _EmptyState(
                  icon: AppIcons.analytics,
                  color: _blue(context),
                  title: 'No spending trend yet',
                  caption: isYearly
                      ? 'Log expenses to see how your months compare.'
                      : 'Log expenses to see your weekly rhythm.',
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 190,
                    child: _TrendChart(
                      points: data,
                      isYearly: isYearly,
                      budget: budget,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _SnapshotTile(
                          icon: AppIcons.activity,
                          color: _purple(context),
                          label: isYearly ? 'ACTIVE MONTHS' : 'ACTIVE WEEKS',
                          value: built.length.toString(),
                          caption: 'with spend',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SnapshotTile(
                          icon: AppIcons.flame,
                          color: _amber(context),
                          label: isYearly ? 'PEAK MONTH' : 'PEAK WEEK',
                          valueWidget: AmountView(
                            built
                                .reduce(
                                  (a, b) => a.value >= b.value ? a : b,
                                )
                                .value,
                            formatter: _money,
                            style: TextStyle(
                              color: context.textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.1,
                            ),
                            maskColor: context.textPrimary,
                          ),
                          caption: built
                              .reduce((a, b) => a.value >= b.value ? a : b)
                              .label,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TrendPill extends StatelessWidget {
  const _TrendPill({required this.points, required this.isYearly});

  final List<InsightPoint> points;
  final bool isYearly;

  @override
  Widget build(BuildContext context) {
    final chartPoints = _buildTrendChartPoints(points, isYearly);
    if (chartPoints.length < 2) return const SizedBox.shrink();
    final first = chartPoints.first.value;
    final last = chartPoints.last.value;
    final diff = last - first;
    if (diff.abs() < 0.01) return const SizedBox.shrink();
    final up = diff > 0;
    final pct = first > 0 ? (diff / first * 100).abs() : 100.0;
    final color = up ? _red(context) : _green(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            up ? AppIcons.trendingUp : AppIcons.trendingDown,
            size: 11,
            color: color,
          ),
          const SizedBox(width: 3),
          Text(
            '${up ? '+' : '-'}${pct.toStringAsFixed(0)}% vs start',
            style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SnapshotTile extends StatelessWidget {
  const _SnapshotTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.caption,
    this.value,
    this.valueWidget,
  }) : assert(value != null || valueWidget != null);

  final IconData icon;
  final Color color;
  final String label;
  final String caption;
  final String? value;
  final Widget? valueWidget;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 74),
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 9),
      decoration: BoxDecoration(
        color: _isDark(context)
            ? Colors.white.withValues(alpha: 0.04)
            : context.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.border.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.14),
                ),
                child: Icon(icon, size: 11, color: color),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: valueWidget ??
                Text(
                  value!,
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                  ),
                ),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.textSecondary,
              fontSize: 9,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({
    required this.points,
    required this.isYearly,
    this.budget = 0,
  });

  final List<InsightPoint> points;
  final bool isYearly;
  final double budget;

  @override
  Widget build(BuildContext context) {
    final chartPoints = _buildTrendChartPoints(points, isYearly);
    if (chartPoints.isEmpty) {
      return const SizedBox.shrink();
    }

    final maxY = chartPoints.map((e) => e.value).fold<double>(0, math.max);
    final budgetPerPeriod = isYearly ? budget : (budget / 4);
    final overallMax = [
      maxY,
      if (budgetPerPeriod > 0) budgetPerPeriod,
    ].fold<double>(0, math.max);
    final safeMaxY = overallMax <= 0 ? 1.0 : overallMax * 1.2;
    final accent = _purple(context);
    final accentSoft = _blue(context);

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: math.max(0, chartPoints.length - 1).toDouble(),
        minY: 0,
        maxY: safeMaxY,
        gridData: FlGridData(
          show: true,
          horizontalInterval: safeMaxY / 4,
          getDrawingHorizontalLine: (_) => FlLine(
            color: context.border.withValues(alpha: 0.55),
            strokeWidth: 0.8,
            dashArray: const [4, 4],
          ),
          drawVerticalLine: false,
        ),
        borderData: FlBorderData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            if (budgetPerPeriod > 0)
              HorizontalLine(
                y: budgetPerPeriod,
                color: _amber(context),
                strokeWidth: 1.3,
                dashArray: const [5, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  style: TextStyle(
                    color: _amber(context),
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                  labelResolver: (_) => 'Budget',
                ),
              ),
          ],
        ),
        lineTouchData: LineTouchData(
          enabled: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => _isDark(context)
                ? const Color(0xFF1D1F22)
                : const Color(0xFFFFFFFF),
            tooltipBorderRadius: BorderRadius.circular(14),
            tooltipBorder: BorderSide(color: context.border),
            tooltipPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            tooltipMargin: 12,
            maxContentWidth: 190,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItems: (touchedSpots) => touchedSpots.map((spot) {
              final index = spot.x.round();
              if (index < 0 || index >= chartPoints.length) return null;
              return _tooltipItem(context, chartPoints, index);
            }).toList(),
          ),
          getTouchedSpotIndicator: (barData, spotIndexes) {
            return spotIndexes.map((index) {
              return TouchedSpotIndicatorData(
                FlLine(
                  color: context.border,
                  strokeWidth: 1,
                  dashArray: const [4, 4],
                ),
                FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, barData, index) =>
                      FlDotCirclePainter(
                        radius: 5,
                        color: context.surface,
                        strokeWidth: 2.5,
                        strokeColor: accent,
                      ),
                ),
              );
            }).toList();
          },
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: safeMaxY / 4,
              reservedSize: 44,
              getTitlesWidget: (value, _) {
                if (value <= 0) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    _formatAxisAmount(value),
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w500,
                      color: context.textSecondary,
                    ),
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              reservedSize: 24,
              getTitlesWidget: (value, _) {
                final i = value.round();
                if (i < 0 || i >= chartPoints.length || value != i) {
                  return const SizedBox.shrink();
                }
                if (chartPoints.length > 8 && i.isOdd) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    chartPoints[i].label,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w500,
                      color: context.textSecondary,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < chartPoints.length; i++)
                FlSpot(i.toDouble(), chartPoints[i].value),
            ],
            isCurved: true,
            curveSmoothness: 0.28,
            preventCurveOverShooting: true,
            gradient: LinearGradient(colors: [accent, accentSoft]),
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              checkToShowDot: (spot, barData) => spot.y == maxY && maxY > 0,
              getDotPainter: (spot, percent, barData, index) =>
                  FlDotCirclePainter(
                    radius: 4,
                    color: accent,
                    strokeWidth: 2,
                    strokeColor: context.surface,
                  ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  accent.withValues(alpha: 0.22),
                  accent.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  LineTooltipItem _tooltipItem(
    BuildContext context,
    List<_TrendChartPoint> chartPoints,
    int index,
  ) {
    final point = chartPoints[index];
    final average = point.daysInPeriod <= 0
        ? 0.0
        : point.value / point.daysInPeriod;
    final comparison = _comparison(context, chartPoints, index);

    return LineTooltipItem(
      '${point.title}\n',
      TextStyle(
        color: context.textSecondary,
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
      textAlign: TextAlign.left,
      children: [
        TextSpan(
          text: '${_money(point.value)} spent\n',
          style: TextStyle(
            color: context.textPrimary,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        TextSpan(
          text: '${point.periodLabel} · ${_money(average)}/day',
          style: TextStyle(
            color: context.textSecondary,
            fontSize: 9.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (comparison != null)
          TextSpan(
            text: '\n${comparison.text}',
            style: TextStyle(
              color: comparison.color,
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }

  _TrendComparison? _comparison(
    BuildContext context,
    List<_TrendChartPoint> chartPoints,
    int index,
  ) {
    if (index == 0) return null;

    final current = chartPoints[index].value;
    final previous = chartPoints[index - 1].value;
    final previousLabel = isYearly ? 'previous month' : 'previous week';
    if (previous <= 0 && current <= 0) {
      return _TrendComparison(
        text: 'same as $previousLabel',
        color: context.textSecondary,
      );
    }
    if (previous <= 0) {
      return _TrendComparison(
        text: 'from no spend in $previousLabel',
        color: _red(context),
      );
    }

    final chg = ((current - previous) / previous) * 100;
    if (chg.abs() < 0.05) {
      return _TrendComparison(
        text: 'same as $previousLabel',
        color: context.textSecondary,
      );
    }
    final direction = chg > 0 ? '\u25B2' : '\u25BC';
    return _TrendComparison(
      text: '$direction ${chg.abs().toStringAsFixed(0)}% vs $previousLabel',
      color: chg > 0 ? _red(context) : _green(context),
    );
  }

  String _formatAxisAmount(double value) {
    if (value <= 0) return '0';
    if (value < 1000) {
      return '${AppConstants.currencySymbol}${value.toStringAsFixed(0)}';
    }
    return '${AppConstants.currencySymbol}${(value / 1000).toStringAsFixed(1)}k';
  }
}

// ── Payment mix ───────────────────────────────────────────────

class _PaymentMixCard extends StatelessWidget {
  const _PaymentMixCard({required this.breakdown, required this.expense});

  final Map<String, double> breakdown;
  final double expense;

  @override
  Widget build(BuildContext context) {
    final entries = <_PayEntry>[
      _PayEntry('UPI', breakdown['upi'] ?? 0, _purple(context), AppIcons.smartphone),
      _PayEntry('Card', breakdown['card'] ?? 0, _blue(context), AppIcons.creditCard),
      _PayEntry('Cash', breakdown['cash'] ?? 0, _green(context), AppIcons.banknote),
    ].where((e) => e.percent > 0.5).toList(growable: false);

    if (entries.isEmpty || expense <= 0) return const SizedBox.shrink();

    return _AnalyticsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardHeading(eyebrow: 'PAYMENT MIX', title: 'How you pay'),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  for (var i = 0; i < entries.length; i++) ...[
                    if (i > 0) const SizedBox(width: 2),
                    Expanded(
                      flex: (entries[i].percent * 10).round().clamp(1, 1000),
                      child: ColoredBox(color: entries[i].color),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < entries.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: _PayLegend(entry: entries[i])),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PayEntry {
  const _PayEntry(this.label, this.percent, this.color, this.icon);

  final String label;
  final double percent;
  final Color color;
  final IconData icon;
}

class _PayLegend extends StatelessWidget {
  const _PayLegend({required this.entry});

  final _PayEntry entry;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: entry.color.withValues(alpha: 0.14),
          ),
          child: Icon(entry.icon, size: 12.5, color: entry.color),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.textSecondary,
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${entry.percent.round()}%',
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Signals ───────────────────────────────────────────────────

class _Signal {
  const _Signal({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;
}

List<_Signal> _buildSignals(
  BuildContext context, {
  required double change,
  required double expense,
  required double prevExpense,
  required double income,
  required double budget,
  required double projected,
  required bool isYearly,
  required DateTime month,
  required List<ExpenseSlice> distribution,
  required List<InsightPoint> trend,
}) {
  final signals = <_Signal>[];
  final periodWord = isYearly ? 'year' : 'month';
  final now = DateTime.now();
  final monthsElapsed = isYearly ? (month.year == now.year ? now.month : 12) : 1;
  final projectedTotal = isYearly
      ? (monthsElapsed <= 0 ? 0.0 : (expense / monthsElapsed) * 12)
      : projected;
  final projectionBudget = isYearly ? budget * 12 : budget;

  if (prevExpense > 0 && change.abs() >= 0.05) {
    final up = change > 0;
    signals.add(
      _Signal(
        icon: up ? AppIcons.trendingUp : AppIcons.trendingDown,
        color: up ? _red(context) : _green(context),
        text:
            'Spending is ${up ? 'up' : 'down'} '
            '${change.abs().toStringAsFixed(1)}% vs last $periodWord.',
      ),
    );
  } else if (prevExpense <= 0 && expense > 0) {
    signals.add(
      _Signal(
        icon: AppIcons.sparkles,
        color: _purple(context),
        text: 'First $periodWord of tracked spending — nice start.',
      ),
    );
  }

  if (budget > 0 && projectedTotal > 0) {
    if (projectedTotal > projectionBudget) {
      signals.add(
        _Signal(
          icon: AppIcons.budget,
          color: _red(context),
          text:
              'On pace to exceed budget by '
              '${_money(projectedTotal - projectionBudget)}.',
        ),
      );
    } else {
      signals.add(
        _Signal(
          icon: AppIcons.piggyBank,
          color: _green(context),
          text:
              'On pace to finish '
              '${_money(projectionBudget - projectedTotal)} under budget.',
        ),
      );
    }
  }

  if (distribution.isNotEmpty && expense > 0) {
    final sorted = [...distribution]
      ..sort((a, b) => b.total.compareTo(a.total));
    final top = sorted.first;
    final share = (top.total / expense) * 100;
    signals.add(
      _Signal(
        icon: AppIcons.chartPie,
        color: _purple(context),
        text:
            '${top.category} leads at '
            '${share.toStringAsFixed(0)}% of spending.',
      ),
    );
  }

  if (income > 0) {
    final savings = income - expense;
    if (savings < 0) {
      signals.add(
        _Signal(
          icon: AppIcons.piggyBank,
          color: _red(context),
          text:
              'Spending is ${_money(savings.abs())} above income '
              'this $periodWord.',
        ),
      );
    } else {
      final ratio = (savings / income) * 100;
      signals.add(
        _Signal(
          icon: AppIcons.piggyBank,
          color: ratio >= 20 ? _green(context) : _amber(context),
          text:
              'You kept ${ratio.round()}% of income '
              'this $periodWord.',
        ),
      );
    }
  }

  if (signals.length < 4) {
    final chartPoints = _buildTrendChartPoints(trend, isYearly);
    if (chartPoints.length >= 2) {
      final peak = chartPoints.reduce((a, b) => a.value >= b.value ? a : b);
      if (peak.value > 0) {
        signals.add(
          _Signal(
            icon: AppIcons.flame,
            color: _amber(context),
            text:
                'Peak ${isYearly ? 'month' : 'week'} was '
                '${peak.label} at ${_money(peak.value)}.',
          ),
        );
      }
    }
  }

  return signals.take(4).toList(growable: false);
}

class _SignalsCard extends StatelessWidget {
  const _SignalsCard({required this.signals});

  final List<_Signal> signals;

  @override
  Widget build(BuildContext context) {
    return _AnalyticsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardHeading(eyebrow: 'SIGNALS', title: 'Worth noting'),
          const SizedBox(height: 6),
          for (var i = 0; i < signals.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: signals[i].color.withValues(alpha: 0.13),
                      border: Border.all(
                        color: signals[i].color.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Icon(
                      signals[i].icon,
                      size: 14,
                      color: signals[i].color,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      signals[i].text,
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i < signals.length - 1)
              Padding(
                padding: const EdgeInsets.only(left: 40),
                child: Container(
                  height: 1,
                  color: context.border.withValues(alpha: 0.4),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// ── Export tile ───────────────────────────────────────────────

class _ExportReportTile extends StatelessWidget {
  const _ExportReportTile({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final accent = _purple(context);
    return Material(
      color: context.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: context.border.withValues(alpha: 0.8)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accent.withValues(alpha: 0.24),
                      accent.withValues(alpha: 0.08),
                    ],
                  ),
                  border: Border.all(color: accent.withValues(alpha: 0.2)),
                ),
                child: Icon(AppIcons.download, size: 16, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Download PDF report',
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Share or save this period',
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                AppIcons.chevronRight,
                size: 16,
                color: context.textSecondary.withValues(alpha: 0.55),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────

List<_TrendChartPoint> _buildTrendChartPoints(
  List<InsightPoint> points,
  bool isYearly,
) {
  if (points.isEmpty) return const [];

  if (isYearly) {
    return [
      for (final point in points)
        if (point.value > 0)
          _TrendChartPoint(
            label: DateFormat('MMM').format(point.date),
            title: DateFormat('MMMM yyyy').format(point.date),
            periodLabel: 'Monthly spend',
            daysInPeriod: DateTime(
              point.date.year,
              point.date.month + 1,
              0,
            ).day,
            value: point.value,
          ),
    ];
  }

  final month = points.first.date;
  final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
  final weekCount = ((daysInMonth - 1) ~/ 7) + 1;
  final totals = List<double>.filled(weekCount, 0);

  for (final point in points) {
    final weekIndex = (point.date.day - 1) ~/ 7;
    if (weekIndex >= 0 && weekIndex < totals.length) {
      totals[weekIndex] += point.value;
    }
  }

  return [
    for (var i = 0; i < totals.length; i++)
      if (totals[i] > 0)
        _TrendChartPoint(
          label: 'w${i + 1}',
          title: 'Week ${i + 1}',
          periodLabel: _weekRangeLabel(month, i),
          daysInPeriod: _daysInWeekBucket(daysInMonth, i),
          value: totals[i],
        ),
  ];
}

String _weekRangeLabel(DateTime month, int weekIndex) {
  final startDay = (weekIndex * 7) + 1;
  final lastDayOfMonth = DateTime(month.year, month.month + 1, 0).day;
  final endDay = math.min(startDay + 6, lastDayOfMonth);
  final monthLabel = DateFormat('MMM').format(month);
  return '$startDay-$endDay $monthLabel';
}

int _daysInWeekBucket(int daysInMonth, int weekIndex) {
  final startDay = (weekIndex * 7) + 1;
  final endDay = math.min(startDay + 6, daysInMonth);
  return math.max(0, endDay - startDay + 1);
}

// ── Data classes ──────────────────────────────────────────────

class _TrendChartPoint {
  const _TrendChartPoint({
    required this.label,
    required this.title,
    required this.periodLabel,
    required this.daysInPeriod,
    required this.value,
  });

  final String label;
  final String title;
  final String periodLabel;
  final int daysInPeriod;
  final double value;
}

class _TrendComparison {
  const _TrendComparison({required this.text, required this.color});
  final String text;
  final Color color;
}
