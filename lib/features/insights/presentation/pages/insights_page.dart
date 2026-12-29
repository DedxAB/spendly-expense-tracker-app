import 'dart:io';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spendly/features/transactions/presentation/providers/transactions_provider.dart';
import 'package:intl/intl.dart';
import 'package:spendly/app/shell_navigation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:spendly/core/constants/app_constants.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/core/widgets/amount_mask.dart';
import 'package:spendly/core/widgets/app_bottom_nav.dart';
import 'package:spendly/core/widgets/app_editorial_hero.dart';
import 'package:spendly/core/widgets/app_header.dart';
import 'package:spendly/core/widgets/app_card.dart';
import 'package:spendly/core/widgets/app_icon_button.dart';
import 'package:spendly/core/widgets/app_icon_badge.dart';
import 'package:spendly/core/widgets/app_toast.dart';
import 'package:spendly/core/widgets/category_icon_badge.dart';
import 'package:spendly/features/insights/domain/entities/expense_slice.dart';
import 'package:spendly/features/insights/domain/entities/insight_point.dart';
import 'package:spendly/features/insights/domain/entities/outflow_breakdown.dart';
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
    final allocation = ref.watch(insightsAllocationProvider).valueOrNull;
    final investment = allocation?.investment ?? 0.0;
    final goalWithdrawals = allocation?.goalWithdrawals ?? 0.0;
    final goalNetTransfer = allocation?.goalTransfer ?? 0.0;
    final outflow = ref.watch(insightsOutflowProvider);
    final previousOutflow = ref.watch(previousInsightsOutflowProvider);
    final outflowTrend = ref.watch(insightsOutflowTrendProvider);

    final income = (incomeExpense['income'] ?? 0).toDouble();
    final expense = (incomeExpense['expense'] ?? 0).toDouble();
    final prevExpense = ((prevIncomeExpense?['expense'] ?? 0).toDouble());
    final distribution =
        distributionAsync.valueOrNull ?? const <ExpenseSlice>[];
    final previousDistribution =
        prevDistributionAsync.valueOrNull ?? const <ExpenseSlice>[];
    final trendPoints = trend.valueOrNull ?? const <InsightPoint>[];
    final signals = _buildSignals(
      context,
      change: change,
      expense: expense,
      prevExpense: prevExpense,
      income: income,
      investment: investment,
      goalTransfer: goalNetTransfer,
      budget: monthlyBudget,
      projected: projected,
      isYearly: isYearly,
      month: month,
      distribution: distribution,
      trend: trendPoints,
    );

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: context.background,
      appBar: AppHeader(
        mode: AppHeaderMode.back,
        title: 'Analytics',
        onLeadingTap: () => shellGoBack(context, ref),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          14,
          MediaQuery.paddingOf(context).top + 70 + AppSpacing.xs,
          14,
          AppBottomNav.contentBottomPadding(context),
        ),
        children: [
          _PeriodBar(month: month, isYearly: isYearly),
          const SizedBox(height: 14),
          _OverviewHero(
            income: income,
            expense: expense,
            investment: investment,
            goalTransfer: goalNetTransfer,
            goalWithdrawals: goalWithdrawals,
            budget: monthlyBudget,
            projected: projected,
            change: change,
            month: month,
            isYearly: isYearly,
          ),
          const SizedBox(height: 14),
          _OutflowCard(
            outflow: outflow,
            previous: previousOutflow,
            isYearly: isYearly,
          ),
          const SizedBox(height: 14),
          _OutflowTrendCard(
            trend: outflowTrend,
            isYearly: isYearly,
            month: month,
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
            data: (breakdown) =>
                _PaymentMixCard(breakdown: breakdown, expense: expense),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          if (signals.isNotEmpty) ...[
            const SizedBox(height: 14),
            _SignalsCard(signals: signals),
          ],
          const SizedBox(height: 14),
          _ReportCard(onTap: () => _openReportSheet(context, ref)),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}

Future<void> _openReportSheet(BuildContext context, WidgetRef ref) async {
  final month = ref.read(insightsSelectedMonthProvider);
  final isYearly =
      ref.read(insightsViewModeProvider) == InsightsViewMode.yearly;
  final outflow = ref.read(insightsOutflowProvider).valueOrNull;
  final periodLabel = isYearly
      ? 'Year ${month.year}'
      : DateFormat('MMMM yyyy').format(month);

  var generating = false;
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) {
        final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
        return Container(
          decoration: BoxDecoration(
            color: isDark
                ? Colors.black
                : Theme.of(sheetContext).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: Border(
              top: BorderSide(
                color: isDark ? const Color(0xFF2A2A2A) : sheetContext.border,
              ),
            ),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            20 + MediaQuery.viewPaddingOf(sheetContext).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: sheetContext.border.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  AppIconBadge(
                    icon: AppIcons.share,
                    color: _purple(sheetContext),
                    size: 40,
                    iconSize: 19,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Analytics report',
                          style: TextStyle(
                            color: sheetContext.textPrimary,
                            fontSize: AppFontSizes.title,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$periodLabel  \u2022  PDF statement',
                          style: TextStyle(
                            color: sheetContext.textSecondary,
                            fontSize: AppFontSizes.captionPlus,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _ReportPreviewStat(
                      label: 'Income',
                      value: Formatters.compactCurrency(outflow?.income ?? 0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ReportPreviewStat(
                      label: 'Outflow',
                      value: Formatters.compactCurrency(outflow?.outflow ?? 0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ReportPreviewStat(
                      label: 'Available',
                      value: Formatters.compactCurrency(outflow?.left ?? 0),
                      color: (outflow?.left ?? 0) < 0
                          ? _red(sheetContext)
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'INCLUDED IN THIS REPORT',
                style: TextStyle(
                  color: sheetContext.textSecondary,
                  fontSize: AppFontSizes.overline,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 10),
              ...const [
                'Income, outflow & available to spend',
                'Outflow split: expenses, investments & goals',
                'Category breakdown with share bars',
                'Spending rhythm & payment mix',
                'Budget check & plain-language takeaways',
              ].map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline_rounded,
                        size: 15,
                        color: _green(sheetContext),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item,
                          style: TextStyle(
                            color: sheetContext.textPrimary,
                            fontSize: AppFontSizes.captionPlus,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Generated on your device and shared through Android - save to Files or send anywhere.',
                style: TextStyle(
                  color: sheetContext.textSecondary,
                  fontSize: AppFontSizes.caption,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: generating
                            ? null
                            : () => Navigator.pop(sheetContext),
                        child: const Text('Cancel'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: generating
                            ? null
                            : () async {
                                setSheetState(() => generating = true);
                                await _exportPdf(context, ref);
                                if (sheetContext.mounted) {
                                  Navigator.pop(sheetContext);
                                }
                              },
                        icon: generating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(AppIcons.share, size: 16),
                        label: Text(
                          generating ? 'Preparing PDF...' : 'Share PDF report',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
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
    final outflow =
        ref.read(insightsOutflowProvider).valueOrNull ??
        await ref.read(insightsOutflowProvider.future);
    final paymentMode =
        ref.read(paymentModeBreakdownProvider).valueOrNull ??
        await ref
            .read(paymentModeBreakdownProvider.future)
            .catchError((_) => const <String, double>{});

    final userProfile = ref.read(userProfileProvider).valueOrNull;
    final userName = userProfile != null && userProfile.name.trim().isNotEmpty
        ? userProfile.name.trim()
        : null;

    final service = InsightsExportService();

    final lucideFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/lucide/Lucide.ttf'),
    );
    final baseFont = pw.Font.ttf(
      await rootBundle.load(
        'assets/fonts/general_sans/GeneralSans-Regular.ttf',
      ),
    );
    final boldFont = pw.Font.ttf(
      await rootBundle.load(
        'assets/fonts/general_sans/GeneralSans-Semibold.ttf',
      ),
    );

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
      investment: outflow?.investment ?? 0,
      goalTransfer: outflow?.goalTransfer ?? 0,
      goalContributions: outflow?.goalContributions ?? 0,
      goalWithdrawals: outflow?.goalWithdrawals ?? 0,
      prevExpense: prevExpenseVal,
      changePercent: change,
      distribution: distribution,
      paymentMode: paymentMode,
      budget: budget,
      projected: projected,
      trend: trend,
      lucideFont: lucideFont,
      baseFont: baseFont,
      boldFont: boldFont,
    );

    final tempDir = await getTemporaryDirectory();
    final fileName =
        '${AppConstants.appName}_Analytics_${DateFormat('yyyy-MM').format(month)}.pdf';
    final tempFile = File('${tempDir.path}/$fileName');
    await tempFile.writeAsBytes(pdfBytes);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(tempFile.path, mimeType: 'application/pdf')],
        subject:
            '${AppConstants.appName} Analytics Report \u2014 ${DateFormat('MMMM yyyy').format(month)}',
        text:
            'Your ${AppConstants.appName} Analytics report for ${DateFormat('MMMM yyyy').format(month)}.',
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
    return AppCard(radius: 22, padding: const EdgeInsets.all(16), child: child);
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
                  fontSize: AppFontSizes.microPlus,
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
                  fontSize: AppFontSizes.bodyLargePlus,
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
    final canGoPrevious =
        previousDate.isAfter(earliest) ||
        previousDate.isAtSameMomentAs(earliest);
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
                              fontSize: AppFontSizes.bodyPlus,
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
            border: Border.all(color: context.border.withValues(alpha: 0.8)),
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
    return AppIconButton(icon: icon, size: 38, iconSize: 18, onTap: onTap);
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
                fontSize: AppFontSizes.smallPlus,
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
    required this.investment,
    required this.goalTransfer,
    required this.goalWithdrawals,
    required this.budget,
    required this.projected,
    required this.change,
    required this.month,
    required this.isYearly,
  });

  final double income;
  final double expense;
  final double investment;

  /// Net manual goal transfer for the period (contributions minus withdrawals).
  final double goalTransfer;

  /// Gross manual withdrawals, reported as a positive amount.
  final double goalWithdrawals;
  final double budget;
  final double projected;
  final double change;
  final DateTime month;
  final bool isYearly;

  @override
  Widget build(BuildContext context) {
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

    final hasBudget = budget > 0;
    final comparedExpense = isYearly && monthsElapsed > 0
        ? expense / monthsElapsed
        : expense;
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

    return AppEditorialHero(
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
                    color: AppHeroColors.inkSoft,
                    fontSize: AppFontSizes.overlinePlus,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.3,
                  ),
                ),
              ),
              if (change.abs() >= 0.05) ...[
                const SizedBox(width: 8),
                AppHeroPill(
                  label:
                      '${change > 0 ? '+' : ''}${change.toStringAsFixed(1)}%',
                  color: change > 0 ? AppHeroColors.red : AppHeroColors.green,
                  icon: change > 0
                      ? AppIcons.trendingUp
                      : AppIcons.trendingDown,
                ),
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
                    formatter: Formatters.currencyCompact,
                    style: const TextStyle(
                      color: AppHeroColors.ink,
                      fontSize: AppFontSizes.heroLg,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.0,
                      height: 1.05,
                    ),
                    maskColor: AppHeroColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(bottom: 2),
                child: Text(
                  'spent',
                  style: TextStyle(
                    color: AppHeroColors.inkSoft,
                    fontSize: AppFontSizes.bodyPlus,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.08)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppHeroMetric.custom(
                  label: 'INCOME',
                  child: AmountView(
                    income,
                    formatter: Formatters.currencyCompact,
                    style: _heroValueStyle,
                    maskColor: AppHeroColors.ink,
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
                child: AppHeroMetric.custom(
                  label: 'BURN RATE',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: AmountView(
                          rateValue,
                          formatter: Formatters.currencyCompact,
                          style: _heroValueStyle,
                          maskColor: AppHeroColors.ink,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        rateLabel,
                        style: const TextStyle(
                          color: AppHeroColors.inkSoft,
                          fontSize: AppFontSizes.overline,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.08)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppHeroMetric.custom(
                  label: 'INVESTED',
                  child: AmountView(
                    investment,
                    formatter: Formatters.currencyCompact,
                    style: _heroValueStyle,
                    maskColor: AppHeroColors.ink,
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
                child: AppHeroMetric.custom(
                  label: 'GOAL TRANSFER (NET)',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      AmountView(
                        goalTransfer,
                        formatter: Formatters.currencyCompact,
                        style: _heroValueStyle,
                        maskColor: AppHeroColors.ink,
                      ),
                      if (goalWithdrawals > 0) ...[
                        const SizedBox(width: 6),
                        const Text(
                          '(Withdrawn',
                          style: TextStyle(
                            color: AppHeroColors.inkSoft,
                            fontSize: AppFontSizes.overlinePlus,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 3),
                        AmountView(
                          goalWithdrawals,
                          formatter: Formatters.currencyCompact,
                          style: const TextStyle(
                            color: AppHeroColors.inkSoft,
                            fontSize: AppFontSizes.overlinePlus,
                            fontWeight: FontWeight.w700,
                          ),
                          maskColor: AppHeroColors.ink,
                        ),
                        const Text(
                          ')',
                          style: TextStyle(
                            color: AppHeroColors.inkSoft,
                            fontSize: AppFontSizes.overlinePlus,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (hasBudget) ...[
            const SizedBox(height: 12),
            Container(height: 1, color: Colors.white.withValues(alpha: 0.08)),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  isYearly ? 'Budget · avg / mo' : 'Budget',
                  style: const TextStyle(
                    color: AppHeroColors.inkSoft,
                    fontSize: AppFontSizes.captionPlus,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                FormattedAmountText(
                  isOverBudget
                      ? '${Formatters.currencyCompact(remaining.abs())} over'
                      : '${Formatters.currencyCompact(remaining)} left',
                  style: TextStyle(
                    color: isOverBudget
                        ? AppHeroColors.red
                        : AppHeroColors.green,
                    fontSize: AppFontSizes.captionPlus,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            AppHeroProgressBar(
              value: usage,
              colors: isOverBudget
                  ? [AppHeroColors.red, _kRed]
                  : usage >= 0.8
                  ? [AppHeroColors.amber, AppHeroColors.red]
                  : [_kPurple, AppHeroColors.green],
            ),
            const SizedBox(height: 7),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${(usage * 100).toStringAsFixed(0)}% used',
                  style: const TextStyle(
                    color: AppHeroColors.inkSoft,
                    fontSize: AppFontSizes.overlinePlus,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (projectedTotal > 0)
                        FormattedAmountText(
                          isYearly
                              ? 'Projected EoY ${Formatters.currencyCompact(projectedTotal)}'
                              : 'Projected ${Formatters.currencyCompact(projectedTotal)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppHeroColors.inkSoft,
                            fontSize: AppFontSizes.overlinePlus,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      if (willExceed)
                        FormattedAmountText(
                          'over by ${Formatters.currencyCompact(projectedTotal - projectionBudget)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppHeroColors.red,
                            fontSize: AppFontSizes.overlinePlus,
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
            Container(height: 1, color: Colors.white.withValues(alpha: 0.08)),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  'Projected',
                  style: TextStyle(
                    color: AppHeroColors.inkSoft,
                    fontSize: AppFontSizes.overlinePlus,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Text(
                  isYearly
                      ? 'EoY ${Formatters.currencyCompact(projectedTotal)}'
                      : Formatters.currencyCompact(projectedTotal),
                  style: const TextStyle(
                    color: AppHeroColors.ink,
                    fontSize: AppFontSizes.caption,
                    fontWeight: FontWeight.w700,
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

const _heroValueStyle = TextStyle(
  color: AppHeroColors.ink,
  fontSize: AppFontSizes.labelPlus,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.1,
);

Color _softGreen(BuildContext context) =>
    _green(context).withValues(alpha: _isDark(context) ? 0.38 : 0.42);

String _formatOutflowAxis(double value) {
  if (value <= 0) return '0';
  if (value < 1000) {
    return '${AppConstants.currencySymbol}${value.toStringAsFixed(0)}';
  }
  return '${AppConstants.currencySymbol}${(value / 1000).toStringAsFixed(1)}k';
}

// ---- Outflow (income allocation) ----

class _OutflowBarSegment {
  const _OutflowBarSegment(this.amount, this.color);

  final double amount;
  final Color color;
}

class _OutflowShareData {
  const _OutflowShareData({
    required this.label,
    required this.percentText,
    required this.color,
    required this.tooltip,
  });

  final String label;
  final String percentText;
  final Color color;
  final String tooltip;
}

class _OutflowPill extends StatelessWidget {
  const _OutflowPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: AppFontSizes.overline,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _OutflowShareTile extends StatelessWidget {
  const _OutflowShareTile({required this.data});

  final _OutflowShareData data;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: data.tooltip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: _isDark(context)
              ? Colors.white.withValues(alpha: 0.04)
              : context.surfaceAlt,
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: context.border.withValues(alpha: 0.55)),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: data.color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                data.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.textSecondary,
                  fontSize: AppFontSizes.overlinePlus,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              data.percentText,
              style: TextStyle(
                color: context.textPrimary,
                fontSize: AppFontSizes.label,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OutflowCard extends StatelessWidget {
  const _OutflowCard({
    required this.outflow,
    required this.previous,
    required this.isYearly,
  });

  final AsyncValue<OutflowBreakdown> outflow;
  final AsyncValue<OutflowBreakdown> previous;
  final bool isYearly;

  @override
  Widget build(BuildContext context) {
    return outflow.when(
      loading: () => const _CardSkeleton(height: 210),
      error: (_, __) => const SizedBox.shrink(),
      data: (data) {
        final totalOutflow = math.max(0.0, data.outflow);
        final income = data.income;
        final hasIncome = income > 0;
        final hasOutflow = totalOutflow > 0;

        if (!hasIncome && !hasOutflow) {
          return _AnalyticsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _CardHeading(
                  eyebrow: 'MONEY OUT',
                  title: 'Income outflow',
                ),
                const SizedBox(height: 8),
                _EmptyState(
                  icon: AppIcons.arrowUpRight,
                  color: _blue(context),
                  title: 'No outflow yet',
                  caption:
                      'Income, spending, investments, and goal transfers for this '
                      '${isYearly ? 'year' : 'month'} will appear here.',
                ),
              ],
            ),
          );
        }

        final ratio = hasIncome ? (totalOutflow / income) * 100 : 0.0;
        final overIncome = hasIncome && totalOutflow > income;
        final left = income - totalOutflow;
        final denominator = hasIncome ? income : totalOutflow;
        final prev = previous.valueOrNull;
        double? change;
        if (prev != null && prev.outflow > 0 && totalOutflow > 0) {
          change = ((totalOutflow - prev.outflow) / prev.outflow) * 100;
        }

        final ratioText = ratio.toStringAsFixed(ratio >= 10 ? 0 : 1);
        final pillLabel = hasIncome
            ? '$ratioText% of income'
            : 'No income logged';
        final pillColor = !hasIncome
            ? _amber(context)
            : overIncome
            ? _red(context)
            : ratio >= 80
            ? _amber(context)
            : _purple(context);

        final expenseValue = math.max(0.0, data.expense);
        final investmentValue = math.max(0.0, data.investment);
        final goalValue = math.max(0.0, data.goalTransfer);
        final goalNegative = data.goalTransfer < 0;
        final hasGoalWithdrawals = data.goalWithdrawals > 0;
        final leftValue = hasIncome && left > 0 ? left : 0.0;
        final overValue = overIncome ? totalOutflow - income : 0.0;
        final scale = math.max(income, totalOutflow);
        final barSegments = <_OutflowBarSegment>[
          if (expenseValue > 0) _OutflowBarSegment(expenseValue, _red(context)),
          if (investmentValue > 0)
            _OutflowBarSegment(investmentValue, _blue(context)),
          if (goalValue > 0) _OutflowBarSegment(goalValue, _purple(context)),
          if (leftValue > 0) _OutflowBarSegment(leftValue, _softGreen(context)),
        ];

        String pct(double value) {
          if (denominator <= 0) return '0%';
          final share = (value / denominator) * 100;
          return '${share.toStringAsFixed(share >= 10 ? 0 : 1)}%';
        }

        final shareWord = hasIncome ? 'of income' : 'of outflow';
        final goalTooltip = goalNegative
            ? 'Withdrawals ${Formatters.currencyCompact(data.goalWithdrawals)}'
                  '${data.goalContributions > 0 ? ' \u00b7 contributions ${Formatters.currencyCompact(data.goalContributions)}' : ''}'
                  ' \u00b7 net ${Formatters.currencyCompact(data.goalTransfer)}'
            : hasGoalWithdrawals
            ? 'Contributions ${Formatters.currencyCompact(data.goalContributions)} \u00b7 '
                  'withdrawals ${Formatters.currencyCompact(data.goalWithdrawals)} \u00b7 '
                  'net ${Formatters.currencyCompact(data.goalTransfer)} \u00b7 '
                  '${pct(goalValue)} $shareWord'
            : 'Goal contributions ${Formatters.currencyCompact(data.goalTransfer)} \u00b7 '
                  '${pct(goalValue)} $shareWord';
        final shares = <_OutflowShareData>[
          _OutflowShareData(
            label: 'Expenses',
            percentText: pct(expenseValue),
            color: _red(context),
            tooltip:
                'Expenses ${Formatters.currencyCompact(data.expense)} · '
                '${pct(expenseValue)} $shareWord',
          ),
          _OutflowShareData(
            label: 'Investments',
            percentText: pct(investmentValue),
            color: _blue(context),
            tooltip:
                'Investments ${Formatters.currencyCompact(data.investment)} · '
                '${pct(investmentValue)} $shareWord',
          ),
          _OutflowShareData(
            label: goalNegative
                ? 'Goal withdrawals'
                : hasGoalWithdrawals
                ? 'Goals (net)'
                : 'Goals',
            percentText: goalNegative
                ? '-${pct(data.goalTransfer.abs())}'
                : pct(goalValue),
            color: _purple(context),
            tooltip: goalTooltip,
          ),
          if (hasIncome)
            overIncome
                ? _OutflowShareData(
                    label: 'Over income',
                    percentText: '+${pct(overValue)}',
                    color: _red(context),
                    tooltip:
                        'Over income by ${Formatters.currencyCompact(overValue)}',
                  )
                : _OutflowShareData(
                    label: 'Left unspent',
                    percentText: pct(leftValue),
                    color: _softGreen(context),
                    tooltip:
                        'Left unspent ${Formatters.currencyCompact(left)} · '
                        '${pct(leftValue)} $shareWord',
                  ),
        ];

        final subtitle = hasIncome
            ? overIncome
                  ? 'Over income by ${Formatters.currencyCompact(overValue)}'
                  : left > 0
                  ? 'Available ${Formatters.currencyCompact(left)} \u00b7 ${(left / income * 100).toStringAsFixed(0)}% of income'
                  : 'All income accounted for'
            : 'No income logged this period';
        final subtitleColor = !hasIncome
            ? _amber(context)
            : overIncome
            ? _red(context)
            : left > 0
            ? _green(context)
            : _amber(context);

        return _AnalyticsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CardHeading(
                eyebrow: 'MONEY OUT',
                title: 'Income outflow',
                trailing: _OutflowPill(label: pillLabel, color: pillColor),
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
                        totalOutflow,
                        formatter: Formatters.currencyCompact,
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: AppFontSizes.display,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          height: 1.05,
                        ),
                        maskColor: context.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      'outflow',
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: AppFontSizes.bodyPlus,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: subtitleColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: FormattedAmountText(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: AppFontSizes.captionPlus,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (change != null && change.abs() >= 0.05) ...[
                    const SizedBox(width: 8),
                    _DeltaChip(delta: change),
                    const SizedBox(width: 4),
                    Text(
                      isYearly ? 'vs last year' : 'vs last month',
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: AppFontSizes.overline,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.pill),
                child: SizedBox(
                  height: 12,
                  child: scale <= 0
                      ? ColoredBox(color: _track(context))
                      : Row(
                          children: [
                            for (var i = 0; i < barSegments.length; i++) ...[
                              if (i > 0) const SizedBox(width: 2),
                              Expanded(
                                flex: ((barSegments[i].amount / scale) * 1000)
                                    .round()
                                    .clamp(1, 1000),
                                child: ColoredBox(color: barSegments[i].color),
                              ),
                            ],
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                hasIncome ? 'SHARE OF INCOME' : 'SHARE OF OUTFLOW',
                style: TextStyle(
                  color: context.textSecondary,
                  fontSize: AppFontSizes.microPlus,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.15,
                ),
              ),
              const SizedBox(height: 4),
              LayoutBuilder(
                builder: (context, constraints) {
                  final tileWidth = (constraints.maxWidth - 8) / 2;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final share in shares)
                        SizedBox(
                          width: tileWidth,
                          child: _OutflowShareTile(data: share),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OutflowTrendLegend extends StatelessWidget {
  const _OutflowTrendLegend();

  @override
  Widget build(BuildContext context) {
    final items = <({String label, Color color, bool isLine})>[
      (label: 'Expenses', color: _red(context), isLine: false),
      (label: 'Investments', color: _blue(context), isLine: false),
      (label: 'Goals', color: _purple(context), isLine: false),
      (
        label: 'Income limit',
        color: context.textSecondary.withValues(alpha: 0.45),
        isLine: true,
      ),
    ];
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        for (final item in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: item.isLine ? 10 : 7,
                height: item.isLine ? 3 : 7,
                decoration: BoxDecoration(
                  color: item.color,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              ),
              const SizedBox(width: 5),
              Text(
                item.label,
                style: TextStyle(
                  color: context.textSecondary,
                  fontSize: AppFontSizes.overline,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _OutflowTrendCard extends StatelessWidget {
  const _OutflowTrendCard({
    required this.trend,
    required this.isYearly,
    required this.month,
  });

  final AsyncValue<List<OutflowPoint>> trend;
  final bool isYearly;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    return _AnalyticsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeading(
            eyebrow: 'OUTFLOW TREND',
            title: isYearly ? 'Outflow by month' : 'Outflow by week',
          ),
          const SizedBox(height: 10),
          const _OutflowTrendLegend(),
          const SizedBox(height: 20),
          trend.when(
            loading: () => const SizedBox(
              height: 180,
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            error: (_, __) => SizedBox(
              height: 180,
              child: Center(
                child: Text(
                  'Outflow trend unavailable',
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: AppFontSizes.small,
                  ),
                ),
              ),
            ),
            data: (points) {
              final hasAny = points.any(
                (point) => point.income > 0 || point.outflow > 0,
              );
              if (!hasAny) {
                return _EmptyState(
                  icon: AppIcons.analytics,
                  color: _blue(context),
                  title: 'No outflow trend yet',
                  caption:
                      'Income, spending, investments, and goal transfers will show up here.',
                );
              }

              return SizedBox(
                height: 180,
                child: _OutflowBarChart(
                  points: points,
                  isYearly: isYearly,
                  month: month,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _OutflowBarChart extends StatelessWidget {
  const _OutflowBarChart({
    required this.points,
    required this.isYearly,
    required this.month,
  });

  final List<OutflowPoint> points;
  final bool isYearly;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final maxValue = points.fold<double>(0, (currentMax, point) {
      final outflow = math.max(0.0, point.outflow);
      return math.max(currentMax, math.max(point.income, outflow));
    });
    final safeMaxY = maxValue <= 0 ? 1.0 : maxValue * 1.18;
    final rodWidth = isYearly ? 9.0 : 26.0;
    final radius = BorderRadius.circular(isYearly ? 3 : 5);
    final incomeTrack = context.textSecondary.withValues(
      alpha: _isDark(context) ? 0.14 : 0.12,
    );

    BarChartRodData rodFor(OutflowPoint point) {
      final expense = math.max(0.0, point.expense);
      final investment = math.max(0.0, point.investment);
      final goal = math.max(0.0, point.goalTransfer);
      final outflow = expense + investment + goal;

      final stack = <BarChartRodStackItem>[];
      var cursor = 0.0;
      void addSegment(double value, Color color) {
        if (value <= 0) return;
        stack.add(BarChartRodStackItem(cursor, cursor + value, color));
        cursor += value;
      }

      addSegment(expense, _red(context));
      addSegment(investment, _blue(context));
      addSegment(goal, _purple(context));

      return BarChartRodData(
        toY: outflow,
        width: rodWidth,
        borderRadius: radius,
        color: Colors.transparent,
        rodStackItems: stack,
        backDrawRodData: BackgroundBarChartRodData(
          show: point.income > 0,
          toY: point.income,
          color: incomeTrack,
        ),
      );
    }

    return BarChart(
      BarChartData(
        minY: 0,
        maxY: safeMaxY,
        alignment: BarChartAlignment.spaceAround,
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
        barTouchData: BarTouchData(
          enabled: true,
          handleBuiltInTouches: true,
          allowTouchBarBackDraw: true,
          touchExtraThreshold: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 200,
          ),
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => _isDark(context)
                ? const Color(0xFF1D1F22)
                : const Color(0xFFFFFFFF),
            tooltipBorderRadius: BorderRadius.circular(14),
            tooltipBorder: BorderSide(color: context.border),
            tooltipPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            tooltipMargin: 8,
            direction: TooltipDirection.top,
            maxContentWidth: 220,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final index = group.x;
              if (index < 0 || index >= points.length) return null;
              return _outflowTooltip(context, points[index], isYearly, month);
            },
          ),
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
                    _formatOutflowAxis(value),
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: AppFontSizes.overline,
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
                final index = value.round();
                if (index < 0 || index >= points.length || value != index) {
                  return const SizedBox.shrink();
                }
                if (isYearly && points.length > 8 && index.isOdd) {
                  return const SizedBox.shrink();
                }
                final label = isYearly
                    ? DateFormat('MMM').format(points[index].date)
                    : 'w${index + 1}';
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: AppFontSizes.overline,
                      fontWeight: FontWeight.w500,
                      color: context.textSecondary,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < points.length; i++)
            BarChartGroupData(x: i, barRods: [rodFor(points[i])]),
        ],
      ),
    );
  }
}

BarTooltipItem _outflowTooltip(
  BuildContext context,
  OutflowPoint point,
  bool isYearly,
  DateTime month,
) {
  final expense = math.max(0.0, point.expense);
  final investment = math.max(0.0, point.investment);
  final goal = math.max(0.0, point.goalTransfer);
  final outflow = expense + investment + goal;
  final left = point.income - outflow;
  final title = isYearly
      ? DateFormat('MMMM yyyy').format(point.date)
      : _weekRangeLabel(month, (point.date.day - 1) ~/ 7);

  final lineStyle = TextStyle(
    color: context.textSecondary,
    fontSize: AppFontSizes.overlinePlus,
    fontWeight: FontWeight.w500,
  );

  String amount(double value) => Formatters.currencyCompact(value);

  return BarTooltipItem(
    '$title\n',
    TextStyle(
      color: context.textSecondary,
      fontSize: AppFontSizes.caption,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.2,
    ),
    textAlign: TextAlign.left,
    children: [
      FormattedAmountText.span(
        'Outflow ${amount(outflow)}\n',
        style: TextStyle(
          color: context.textPrimary,
          fontSize: AppFontSizes.labelPlus,
          fontWeight: FontWeight.w800,
        ),
      ),
      TextSpan(text: 'Expenses  ${amount(expense)}\n', style: lineStyle),
      TextSpan(text: 'Invested  ${amount(investment)}\n', style: lineStyle),
      TextSpan(text: 'Goals  ${amount(goal)}\n', style: lineStyle),
      if (point.income > 0)
        FormattedAmountText.span(
          left >= 0
              ? 'Left  ${amount(left)}'
              : 'Over income  ${amount(left.abs())}',
          style: TextStyle(
            color: left >= 0 ? _green(context) : _red(context),
            fontSize: AppFontSizes.overlinePlus,
            fontWeight: FontWeight.w700,
          ),
        )
      else
        TextSpan(text: 'No income logged', style: lineStyle),
    ],
  );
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
      color: _isDark(context)
          ? const Color(0xFF64748B)
          : const Color(0xFF94A3B8),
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
                        fontSize: AppFontSizes.overline,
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
            Container(height: 1, color: context.border.withValues(alpha: 0.55)),
            for (var i = 0; i < slices.length; i++) ...[
              _CategoryLegendRow(slice: slices[i], total: totalExpense),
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
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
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
                fontSize: AppFontSizes.body,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              caption,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.textSecondary,
                fontSize: AppFontSizes.captionPlus,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ],
        ),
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
                      fontSize: AppFontSizes.micro,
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
                        formatter: Formatters.currencyCompact,
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: AppFontSizes.subheadPlus,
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
                      fontSize: AppFontSizes.microPlus,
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
          CategoryIconBadge(
            icon: icon,
            color: slice.color,
            size: 34,
            iconSize: 15.5,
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
                          fontSize: AppFontSizes.labelPlus,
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
                    fontSize: AppFontSizes.overlinePlus,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AmountView(
            slice.total,
            formatter: Formatters.currencyCompact,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: context.textPrimary,
              fontSize: AppFontSizes.labelPlus,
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
          fontSize: AppFontSizes.micro,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ── Rhythm (trend) ────────────────────────────────────────────

enum _TrendMode { daily, weekly }

class _RhythmCard extends ConsumerStatefulWidget {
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
  ConsumerState<_RhythmCard> createState() => _RhythmCardState();
}

class _RhythmCardState extends ConsumerState<_RhythmCard> {
  _TrendMode _mode = _TrendMode.weekly;
  int? _selectedIndex;

  void _setMode(_TrendMode mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      _selectedIndex = null;
    });
  }

  DateTimeRange _rangeForPoint(_TrendChartPoint point) {
    if (widget.isYearly) {
      final d = point.date!;
      return DateTimeRange(
        start: DateTime(d.year, d.month, 1),
        end: DateTime(d.year, d.month + 1, 0, 23, 59, 59),
      );
    }
    if (_mode == _TrendMode.daily) {
      final d = point.date!;
      return DateTimeRange(
        start: DateTime(d.year, d.month, d.day),
        end: DateTime(d.year, d.month, d.day, 23, 59, 59),
      );
    }
    return DateTimeRange(start: point.rangeStart!, end: point.rangeEnd!);
  }

  void _openTransactions(_TrendChartPoint point) {
    final range = _rangeForPoint(point);
    ref
        .read(transactionFilterProvider.notifier)
        .setCustomRange(range.start, range.end);
    context.push('/transactions');
  }

  @override
  Widget build(BuildContext context) {
    final trend = widget.trend;
    final isYearly = widget.isYearly;
    final budget = widget.budget;
    final month = widget.month;

    return _AnalyticsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeading(
            eyebrow: 'RHYTHM',
            title: isYearly
                ? 'Month by month'
                : (_mode == _TrendMode.daily ? 'Day by day' : 'Week by week'),
            trailing: isYearly
                ? null
                : _GranularityToggle(mode: _mode, onChanged: _setMode),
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
                    fontSize: AppFontSizes.small,
                  ),
                ),
              ),
            ),
            data: (data) {
              final daily = !isYearly && _mode == _TrendMode.daily;
              final built = _buildTrendChartPoints(
                data,
                isYearly,
                month: month,
                daily: daily,
              );
              if (built.isEmpty) {
                return _EmptyState(
                  icon: AppIcons.analytics,
                  color: _blue(context),
                  title: 'No spending trend yet',
                  caption: isYearly
                      ? 'Log expenses to see how your months compare.'
                      : 'Log expenses to see your spending rhythm.',
                );
              }
              int? activeIndex = _selectedIndex;
              if (activeIndex != null &&
                  (activeIndex < 0 || activeIndex >= built.length)) {
                activeIndex = null;
              }
              if (activeIndex == null) {
                for (var i = built.length - 1; i >= 0; i--) {
                  if (built[i].value > 0) {
                    activeIndex = i;
                    break;
                  }
                }
                activeIndex ??= built.length - 1;
              }
              final activePoint = built[activeIndex];
              final peak = built.reduce((a, b) => a.value >= b.value ? a : b);
              final activeCount = built.where((p) => p.value > 0).length;
              final activeLabel = isYearly
                  ? 'ACTIVE MONTHS'
                  : (daily ? 'ACTIVE DAYS' : 'ACTIVE WEEKS');
              final peakLabel = isYearly
                  ? 'PEAK MONTH'
                  : (daily ? 'PEAK DAY' : 'PEAK WEEK');

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SelectedPointDetail(
                    point: activePoint,
                    previous: activeIndex > 0 ? built[activeIndex - 1] : null,
                    onView: () => _openTransactions(activePoint),
                    hint: _selectedIndex == null
                        ? 'Tap or drag to explore'
                        : 'Drag across chart',
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 190,
                    child: _TrendChart(
                      chartPoints: built,
                      isYearly: isYearly,
                      daily: daily,
                      budget: budget,
                      selectedIndex: activeIndex,
                      onSelected: (i) => setState(() => _selectedIndex = i),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _SnapshotTile(
                          icon: AppIcons.activity,
                          color: _purple(context),
                          label: activeLabel,
                          value: activeCount.toString(),
                          caption: 'with spend',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SnapshotTile(
                          icon: AppIcons.flame,
                          color: _amber(context),
                          label: peakLabel,
                          valueWidget: AmountView(
                            peak.value,
                            formatter: Formatters.currencyCompact,
                            style: TextStyle(
                              color: context.textPrimary,
                              fontSize: AppFontSizes.labelPlus,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.1,
                            ),
                            maskColor: context.textPrimary,
                          ),
                          caption: peak.shortLabel,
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

class _GranularityToggle extends StatelessWidget {
  const _GranularityToggle({required this.mode, required this.onChanged});

  final _TrendMode mode;
  final ValueChanged<_TrendMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: context.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: context.border.withValues(alpha: 0.75)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _GranularityChip(
            label: 'Weekly',
            selected: mode == _TrendMode.weekly,
            onTap: () => onChanged(_TrendMode.weekly),
          ),
          _GranularityChip(
            label: 'Daily',
            selected: mode == _TrendMode.daily,
            onTap: () => onChanged(_TrendMode.daily),
          ),
        ],
      ),
    );
  }
}

class _GranularityChip extends StatelessWidget {
  const _GranularityChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = _purple(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? color : context.textSecondary,
            fontSize: AppFontSizes.caption,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _SelectedPointDetail extends StatelessWidget {
  const _SelectedPointDetail({
    required this.point,
    required this.onView,
    this.previous,
    this.hint,
  });

  final _TrendChartPoint point;
  final _TrendChartPoint? previous;
  final VoidCallback onView;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final color = _purple(context);
    final delta = _delta(context);
    final avg = point.daysInPeriod > 1
        ? point.value / point.daysInPeriod
        : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: context.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: context.border.withValues(alpha: 0.75)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  point.title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: AppFontSizes.overlinePlus,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              if (hint != null)
                Text(
                  hint!,
                  style: TextStyle(
                    color: context.textSecondary.withValues(alpha: 0.75),
                    fontSize: AppFontSizes.overline,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AmountView(
                      point.value,
                      formatter: Formatters.currencyCompact,
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: AppFontSizes.largeHeading,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        height: 1.0,
                      ),
                      maskColor: context.textPrimary,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (delta != null)
                          _MiniPill(
                            label: delta.label,
                            color: delta.color,
                            icon: delta.icon,
                          ),
                        if (avg != null)
                          _MiniPill(
                            label: '${Formatters.currencyCompact(avg)}/day avg',
                            color: context.textSecondary,
                          ),
                        if (point.periodLabel != 'Daily spend' &&
                            point.periodLabel != 'Monthly spend')
                          _MiniPill(
                            label: point.periodLabel,
                            color: context.textSecondary,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: onView,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View',
                        style: TextStyle(
                          color: color,
                          fontSize: AppFontSizes.caption,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(AppIcons.chevronRight, size: 13, color: color),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  _DeltaPill? _delta(BuildContext context) {
    if (previous == null) return null;
    final prev = previous!.value;
    final curr = point.value;
    if (prev <= 0 && curr <= 0) return null;
    if (prev <= 0) {
      return _DeltaPill(
        label: 'New spend',
        color: _amber(context),
        icon: AppIcons.trendingUp,
      );
    }
    final pct = ((curr - prev) / prev) * 100;
    if (pct.abs() < 0.5) {
      return _DeltaPill(
        label: 'No change',
        color: context.textSecondary,
        icon: null,
      );
    }
    final up = pct > 0;
    return _DeltaPill(
      label: '${up ? '+' : ''}${pct.toStringAsFixed(0)}% vs prev',
      color: up ? _red(context) : _green(context),
      icon: up ? AppIcons.trendingUp : AppIcons.trendingDown,
    );
  }
}

class _DeltaPill {
  const _DeltaPill({
    required this.label,
    required this.color,
    required this.icon,
  });
  final String label;
  final Color color;
  final IconData? icon;
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({required this.label, required this.color, this.icon});
  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: AppFontSizes.overline,
              fontWeight: FontWeight.w600,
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
              AppIconBadge(
                icon: icon,
                color: color,
                size: 22,
                iconSize: 11,
                circular: true,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: AppFontSizes.micro,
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
            child:
                valueWidget ??
                Text(
                  value!,
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: AppFontSizes.body,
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
              fontSize: AppFontSizes.overline,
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
    required this.chartPoints,
    required this.isYearly,
    required this.daily,
    required this.budget,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<_TrendChartPoint> chartPoints;
  final bool isYearly;
  final bool daily;
  final double budget;
  final int? selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    if (chartPoints.isEmpty) return const SizedBox.shrink();

    final maxY = chartPoints.map((e) => e.value).fold<double>(0, math.max);
    final budgetPerPeriod = isYearly
        ? 0.0
        : (daily ? (budget / math.max(1, chartPoints.length)) : (budget / 4));
    final overallMax = [
      maxY,
      if (budgetPerPeriod > 0) budgetPerPeriod,
    ].fold<double>(0, math.max);
    final safeMaxY = overallMax <= 0 ? 1.0 : overallMax * 1.2;
    final accent = _purple(context);

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: math.max(0, chartPoints.length - 1).toDouble(),
        minY: 0,
        maxY: safeMaxY,
        clipData: const FlClipData.all(),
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
                strokeWidth: 1.1,
                dashArray: const [5, 4],
                label: HorizontalLineLabel(
                  show: true,
                  alignment: Alignment.topRight,
                  style: TextStyle(
                    color: _amber(context),
                    fontSize: AppFontSizes.overline,
                    fontWeight: FontWeight.w600,
                  ),
                  labelResolver: (_) => 'Budget',
                ),
              ),
          ],
        ),
        lineTouchData: LineTouchData(
          enabled: true,
          handleBuiltInTouches: true,
          touchSpotThreshold: 40,
          touchCallback: (event, response) {
            final spots = response?.lineBarSpots;
            if (spots == null || spots.isEmpty) return;
            final index = spots.first.x.round().clamp(
              0,
              chartPoints.length - 1,
            );
            if (event is FlTapDownEvent ||
                event is FlTapUpEvent ||
                event is FlPanStartEvent ||
                event is FlPanUpdateEvent ||
                event is FlLongPressStart ||
                event is FlLongPressMoveUpdate) {
              onSelected(index);
            }
          },
          touchTooltipData: LineTouchTooltipData(getTooltipItems: (_) => []),
          getTouchedSpotIndicator: (barData, spotIndexes) {
            return spotIndexes.map((_) {
              return TouchedSpotIndicatorData(
                FlLine(
                  color: context.textSecondary.withValues(alpha: 0.45),
                  strokeWidth: 1,
                  dashArray: const [4, 4],
                ),
                FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, barData, i) =>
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
              reservedSize: 42,
              interval: safeMaxY / 4,
              getTitlesWidget: (value, meta) {
                if (value == 0) return const SizedBox.shrink();
                return SideTitleWidget(
                  meta: meta,
                  space: 6,
                  child: Text(
                    _formatAxisAmount(value),
                    style: TextStyle(
                      color: context.textSecondary,
                      fontSize: AppFontSizes.micro,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final index = value.round();
                if (index < 0 || index >= chartPoints.length) {
                  return const SizedBox.shrink();
                }
                if (daily) {
                  final day = chartPoints[index].date?.day ?? (index + 1);
                  final last = chartPoints.last.date?.day ?? chartPoints.length;
                  final show = day == 1 || day == last || day % 5 == 0;
                  if (!show) return const SizedBox.shrink();
                }
                return SideTitleWidget(
                  meta: meta,
                  space: 8,
                  child: Text(
                    chartPoints[index].label,
                    style: TextStyle(
                      color: context.textSecondary,
                      fontSize: AppFontSizes.micro,
                      fontWeight: FontWeight.w500,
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
            color: accent,
            barWidth: 2.6,
            isStrokeCapRound: true,
            showingIndicators: [
              if (selectedIndex != null &&
                  selectedIndex! >= 0 &&
                  selectedIndex! < chartPoints.length)
                selectedIndex!,
            ],
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                final isSelected = index == selectedIndex;
                if (daily && !isSelected) {
                  return FlDotCirclePainter(
                    radius: 0,
                    color: Colors.transparent,
                    strokeWidth: 0,
                    strokeColor: Colors.transparent,
                  );
                }
                return FlDotCirclePainter(
                  radius: isSelected ? 4.5 : 3,
                  color: context.surface,
                  strokeWidth: 2,
                  strokeColor: accent,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  accent.withValues(alpha: 0.20),
                  accent.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ],
      ),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
  }
}

String _formatAxisAmount(double value) {
  if (value <= 0) return '0';
  if (value < 1000) {
    return '${AppConstants.currencySymbol}${value.toStringAsFixed(0)}';
  }
  return '${AppConstants.currencySymbol}${(value / 1000).toStringAsFixed(1)}k';
}

class _PaymentMixCard extends StatelessWidget {
  const _PaymentMixCard({required this.breakdown, required this.expense});

  final Map<String, double> breakdown;
  final double expense;

  @override
  Widget build(BuildContext context) {
    final entries = <_PayEntry>[
      _PayEntry(
        'UPI',
        breakdown['upi'] ?? 0,
        _purple(context),
        AppIcons.smartphone,
      ),
      _PayEntry(
        'Card',
        breakdown['card'] ?? 0,
        _blue(context),
        AppIcons.creditCard,
      ),
      _PayEntry(
        'Cash',
        breakdown['cash'] ?? 0,
        _green(context),
        AppIcons.banknote,
      ),
    ].where((e) => e.percent > 0.5).toList(growable: false);

    if (entries.isEmpty || expense <= 0) return const SizedBox.shrink();

    return _AnalyticsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardHeading(eyebrow: 'PAYMENT MIX', title: 'How you pay'),
          const SizedBox(height: 4),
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
        AppIconBadge(
          icon: entry.icon,
          color: entry.color,
          size: 26,
          iconSize: 12.5,
          circular: true,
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
                  fontSize: AppFontSizes.micro,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${entry.percent.round()}%',
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: AppFontSizes.labelPlus,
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
  required double investment,
  required double goalTransfer,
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
  final monthsElapsed = isYearly
      ? (month.year == now.year ? now.month : 12)
      : 1;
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
        text: 'First $periodWord of tracked spending ─ nice start.',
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
              '${Formatters.currencyCompact(projectedTotal - projectionBudget)}.',
        ),
      );
    } else {
      signals.add(
        _Signal(
          icon: AppIcons.piggyBank,
          color: _green(context),
          text:
              'On pace to finish '
              '${Formatters.currencyCompact(projectionBudget - projectedTotal)} under budget.',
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
    final available = income - expense - investment - goalTransfer;
    if (available < 0) {
      signals.add(
        _Signal(
          icon: AppIcons.piggyBank,
          color: _red(context),
          text:
              'Outflow is ${Formatters.currencyCompact(available.abs())} above income '
              'this $periodWord.',
        ),
      );
    } else {
      final ratio = (available / income) * 100;
      signals.add(
        _Signal(
          icon: AppIcons.piggyBank,
          color: ratio >= 20 ? _green(context) : _amber(context),
          text:
              'You kept ${ratio.round()}% of income after outflow '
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
                '${peak.label} at ${Formatters.currencyCompact(peak.value)}.',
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
                    child: FormattedAmountText(
                      signals[i].text,
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: AppFontSizes.smallPlus,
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

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = _purple(context);
    return AppCard(
      radius: 20,
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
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
                  child: Icon(AppIcons.share, size: 16, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Share PDF report',
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: AppFontSizes.labelPlus,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Preview and share this period',
                        style: TextStyle(
                          color: context.textSecondary,
                          fontSize: AppFontSizes.caption,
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
      ),
    );
  }
}

class _ReportPreviewStat extends StatelessWidget {
  const _ReportPreviewStat({
    required this.label,
    required this.value,
    this.color,
  });
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      decoration: BoxDecoration(
        color: context.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.border.withValues(alpha: 0.65)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              color: context.textSecondary,
              fontSize: AppFontSizes.micro,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color ?? context.textPrimary,
              fontSize: AppFontSizes.label,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

List<_TrendChartPoint> _buildTrendChartPoints(
  List<InsightPoint> points,
  bool isYearly, {
  DateTime? month,
  bool daily = false,
}) {
  if (points.isEmpty) return const [];

  if (isYearly) {
    return [
      for (final point in points)
        if (point.value > 0)
          _TrendChartPoint(
            label: DateFormat('MMM').format(point.date),
            shortLabel: DateFormat('MMM').format(point.date),
            title: DateFormat('MMMM yyyy').format(point.date),
            periodLabel: 'Monthly spend',
            daysInPeriod: DateTime(
              point.date.year,
              point.date.month + 1,
              0,
            ).day,
            value: point.value,
            date: point.date,
          ),
    ];
  }

  final monthDate = month ?? points.first.date;
  final daysInMonth = DateTime(monthDate.year, monthDate.month + 1, 0).day;

  if (daily) {
    final totals = List<double>.filled(daysInMonth, 0);
    for (final point in points) {
      final day = point.date.day;
      if (day >= 1 && day <= daysInMonth) {
        totals[day - 1] += point.value;
      }
    }
    return [
      for (var i = 0; i < totals.length; i++)
        () {
          final date = DateTime(monthDate.year, monthDate.month, i + 1);
          return _TrendChartPoint(
            label: '${i + 1}',
            shortLabel: DateFormat('d MMM').format(date),
            title: DateFormat('EEE, d MMM yyyy').format(date),
            periodLabel: 'Daily spend',
            daysInPeriod: 1,
            value: totals[i],
            date: date,
            rangeStart: DateTime(date.year, date.month, date.day),
            rangeEnd: DateTime(date.year, date.month, date.day, 23, 59, 59),
          );
        }(),
    ];
  }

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
        () {
          final startDay = (i * 7) + 1;
          final endDay = math.min(startDay + 6, daysInMonth);
          return _TrendChartPoint(
            label: 'W${i + 1}',
            shortLabel: 'W${i + 1}',
            title: 'Week ${i + 1}',
            periodLabel: _weekRangeLabel(monthDate, i),
            daysInPeriod: _daysInWeekBucket(daysInMonth, i),
            value: totals[i],
            date: DateTime(monthDate.year, monthDate.month, startDay),
            rangeStart: DateTime(monthDate.year, monthDate.month, startDay),
            rangeEnd: DateTime(
              monthDate.year,
              monthDate.month,
              endDay,
              23,
              59,
              59,
            ),
          );
        }(),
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
    required this.shortLabel,
    required this.title,
    required this.periodLabel,
    required this.daysInPeriod,
    required this.value,
    this.date,
    this.rangeStart,
    this.rangeEnd,
  });

  final String label;
  final String shortLabel;
  final String title;
  final String periodLabel;
  final int daysInPeriod;
  final double value;
  final DateTime? date;
  final DateTime? rangeStart;
  final DateTime? rangeEnd;
}
