import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:spendly/core/constants/app_enums.dart';
import 'package:spendly/core/database/database_providers.dart';
import 'package:spendly/core/utils/money.dart';
import 'package:spendly/features/insights/domain/entities/outflow_breakdown.dart';
import 'package:spendly/features/insights/data/repositories/insights_repository_impl.dart';
import 'package:spendly/features/settings/presentation/providers/settings_provider.dart';
import 'package:spendly/features/transactions/data/repositories/transactions_repository_impl.dart';

enum InsightsViewMode { monthly, yearly }

final insightsSelectedMonthProvider = StateProvider<DateTime>(
  (_) => DateTime(DateTime.now().year, DateTime.now().month, 1),
);

final insightsViewModeProvider = StateProvider<InsightsViewMode>(
  (_) => InsightsViewMode.monthly,
);

final insightsMonthKeyProvider = Provider<String>((ref) {
  final month = ref.watch(insightsSelectedMonthProvider);
  return DateFormat('yyyy-MM').format(month);
});

final expenseDistributionProvider = StreamProvider((ref) {
  final period = ref.watch(insightsSelectedMonthProvider);
  final yearly = ref.watch(insightsViewModeProvider) == InsightsViewMode.yearly;
  return ref
      .watch(insightsRepositoryProvider)
      .watchExpenseDistribution(period, yearly: yearly);
});

final dailyTrendProvider = StreamProvider((ref) {
  final period = ref.watch(insightsSelectedMonthProvider);
  final yearly = ref.watch(insightsViewModeProvider) == InsightsViewMode.yearly;
  return ref
      .watch(insightsRepositoryProvider)
      .watchTrend(period, yearly: yearly);
});

final incomeVsExpenseProvider = StreamProvider((ref) {
  final period = ref.watch(insightsSelectedMonthProvider);
  final yearly = ref.watch(insightsViewModeProvider) == InsightsViewMode.yearly;
  return ref
      .watch(insightsRepositoryProvider)
      .watchIncomeVsExpense(period, yearly: yearly);
});

final yearlyIncomeVsExpenseProvider = StreamProvider((ref) {
  final period = ref.watch(insightsSelectedMonthProvider);
  return ref
      .watch(insightsRepositoryProvider)
      .watchYearlyIncomeVsExpense(period.year);
});

final paymentModeBreakdownProvider = StreamProvider((ref) {
  final period = ref.watch(insightsSelectedMonthProvider);
  final yearly = ref.watch(insightsViewModeProvider) == InsightsViewMode.yearly;
  return ref
      .watch(insightsRepositoryProvider)
      .watchPaymentModeBreakdown(period, yearly: yearly);
});

final projectedExpenseProvider = StreamProvider((ref) {
  final month = ref.watch(insightsSelectedMonthProvider);
  return ref.watch(insightsRepositoryProvider).watchProjectedExpense(month);
});

final expenseChangePercentProvider = StreamProvider((ref) {
  final period = ref.watch(insightsSelectedMonthProvider);
  final yearly = ref.watch(insightsViewModeProvider) == InsightsViewMode.yearly;
  return ref
      .watch(insightsRepositoryProvider)
      .watchExpenseChangePercent(period, yearly: yearly);
});

final monthlyBudgetProvider = Provider<double>((ref) {
  final settings = ref.watch(settingsStreamProvider).valueOrNull;
  return settings?.monthlyBudget ?? 0;
});

final monthlyReflectionProvider = StreamProvider((ref) {
  final monthKey = ref.watch(insightsMonthKeyProvider);
  return ref.watch(insightsRepositoryProvider).watchMonthlyReflection(monthKey);
});

final saveMonthlyReflectionProvider =
    Provider<Future<void> Function(String note)>((ref) {
      return (note) {
        final monthKey = ref.read(insightsMonthKeyProvider);
        return ref
            .read(insightsRepositoryProvider)
            .saveMonthlyReflection(monthKey: monthKey, note: note);
      };
    });

DateTime _previousPeriod(DateTime period, bool yearly) {
  return yearly
      ? DateTime(period.year - 1, 1, 1)
      : DateTime(period.year, period.month - 1, 1);
}

final previousExpenseDistributionProvider = StreamProvider((ref) {
  final period = ref.watch(insightsSelectedMonthProvider);
  final yearly = ref.watch(insightsViewModeProvider) == InsightsViewMode.yearly;
  return ref
      .watch(insightsRepositoryProvider)
      .watchExpenseDistribution(
        _previousPeriod(period, yearly),
        yearly: yearly,
      );
});

final previousIncomeVsExpenseProvider = StreamProvider((ref) {
  final period = ref.watch(insightsSelectedMonthProvider);
  final yearly = ref.watch(insightsViewModeProvider) == InsightsViewMode.yearly;
  return ref
      .watch(insightsRepositoryProvider)
      .watchIncomeVsExpense(_previousPeriod(period, yearly), yearly: yearly);
});

typedef InsightsAllocation = ({
  double investment,
  double goalContributions,
  double goalWithdrawals,
  double goalTransfer,
});

final insightsAllocationProvider = StreamProvider<InsightsAllocation>((ref) {
  final period = ref.watch(insightsSelectedMonthProvider);
  final yearly = ref.watch(insightsViewModeProvider) == InsightsViewMode.yearly;
  return _watchAllocation(ref, period, yearly);
});

Stream<InsightsAllocation> _watchAllocation(
  Ref ref,
  DateTime period,
  bool yearly,
) {
  final txRepo = ref.watch(transactionsRepositoryProvider);
  final db = ref.watch(appDatabaseProvider);
  final start = yearly
      ? DateTime(period.year, 1, 1)
      : DateTime(period.year, period.month, 1);
  final end = yearly
      ? DateTime(period.year + 1, 1, 1)
      : DateTime(period.year, period.month + 1, 1);

  // Goal transfers use the same manual-contribution allocation as Home
  // (`watchMonthlyGoalAllocation`), so both pages always agree.
  final investmentStream = yearly
      ? txRepo.watchAll().map((items) {
          final y = period.year;
          double investment = 0;
          for (final t in items) {
            if (t.isDeleted || t.date.year != y) continue;
            if (t.type == TransactionType.investment &&
                t.amount > 0 &&
                t.categoryId != 'cat_goal_transfer') {
              investment += t.amount;
            }
          }
          return investment;
        })
      : txRepo
            .watchMonthlyTotals(period)
            .map((m) => (m['grossInvestment'] ?? 0).toDouble());

  return _combineLatest2(
    investmentStream,
    db.watchGoalFlowBetween(start, end),
    (investment, goalFlow) => (
      investment: investment,
      goalContributions: goalFlow.contributions,
      goalWithdrawals: goalFlow.withdrawals,
      goalTransfer: goalFlow.contributions - goalFlow.withdrawals,
    ),
  );
}

/// Outflow breakdown (income, expenses, investments, goal transfers) for the
/// currently selected period.
final insightsOutflowProvider = StreamProvider<OutflowBreakdown>((ref) {
  final period = ref.watch(insightsSelectedMonthProvider);
  final yearly = ref.watch(insightsViewModeProvider) == InsightsViewMode.yearly;
  return _watchOutflow(ref, period, yearly);
});

/// Outflow breakdown for the period immediately before the selected one.
final previousInsightsOutflowProvider = StreamProvider<OutflowBreakdown>((ref) {
  final period = ref.watch(insightsSelectedMonthProvider);
  final yearly = ref.watch(insightsViewModeProvider) == InsightsViewMode.yearly;
  return _watchOutflow(ref, _previousPeriod(period, yearly), yearly);
});

Stream<OutflowBreakdown> _watchOutflow(Ref ref, DateTime period, bool yearly) {
  final insightsRepo = ref.watch(insightsRepositoryProvider);
  final incomeExpenseStream = insightsRepo.watchIncomeVsExpense(
    period,
    yearly: yearly,
  );
  final allocationStream = _watchAllocation(ref, period, yearly);
  return _combineLatest2(
    incomeExpenseStream,
    allocationStream,
    (incomeExpense, allocation) => OutflowBreakdown(
      income: (incomeExpense['income'] ?? 0).toDouble(),
      expense: (incomeExpense['expense'] ?? 0).toDouble(),
      investment: allocation.investment,
      goalTransfer: allocation.goalTransfer,
      goalContributions: allocation.goalContributions,
      goalWithdrawals: allocation.goalWithdrawals,
    ),
  );
}

/// Per-week (monthly view) or per-month (yearly view) income allocation,
/// matching the Home available-to-spend formula.
final insightsOutflowTrendProvider = StreamProvider<List<OutflowPoint>>((ref) {
  final period = ref.watch(insightsSelectedMonthProvider);
  final yearly = ref.watch(insightsViewModeProvider) == InsightsViewMode.yearly;
  final txRepo = ref.watch(transactionsRepositoryProvider);
  final db = ref.watch(appDatabaseProvider);

  final start = yearly
      ? DateTime(period.year, 1, 1)
      : DateTime(period.year, period.month, 1);
  final end = yearly
      ? DateTime(period.year + 1, 1, 1)
      : DateTime(period.year, period.month + 1, 1);

  final txStream = txRepo.watchAll();
  final goalStream = db.watchManualGoalContributionsBetween(start, end);

  return _combineLatest2(txStream, goalStream, (transactions, goals) {
    final daysInMonth = DateTime(period.year, period.month + 1, 0).day;
    final bucketCount = yearly ? 12 : ((daysInMonth - 1) ~/ 7) + 1;
    final income = List<double>.filled(bucketCount, 0);
    final expense = List<double>.filled(bucketCount, 0);
    final investment = List<double>.filled(bucketCount, 0);
    final goalTransfer = List<double>.filled(bucketCount, 0);

    int? bucketFor(DateTime date) {
      if (date.isBefore(start) || !date.isBefore(end)) return null;
      if (yearly) return date.month - 1;
      return (date.day - 1) ~/ 7;
    }

    for (final t in transactions) {
      if (t.isDeleted || t.categoryId == 'cat_goal_transfer') continue;
      final index = bucketFor(t.date);
      if (index == null || index < 0 || index >= bucketCount) continue;
      switch (t.type) {
        case TransactionType.income:
          income[index] += t.amount;
        case TransactionType.expense:
          expense[index] += t.amount;
        case TransactionType.investment:
          if (t.amount > 0) investment[index] += t.amount;
      }
    }

    for (final row in goals) {
      final date = DateTime.fromMillisecondsSinceEpoch(row.effectiveDate);
      final index = bucketFor(date);
      if (index == null || index < 0 || index >= bucketCount) continue;
      final amount = row.amountPaise > 0
          ? Money.fromPaise(row.amountPaise)
          : row.amount;
      goalTransfer[index] += amount;
    }

    return [
      for (var i = 0; i < bucketCount; i++)
        OutflowPoint(
          date: yearly
              ? DateTime(period.year, i + 1, 1)
              : DateTime(period.year, period.month, (i * 7) + 1),
          income: income[i],
          expense: expense[i],
          investment: investment[i],
          goalTransfer: goalTransfer[i],
        ),
    ];
  });
});

Stream<R> _combineLatest2<A, B, R>(
  Stream<A> first,
  Stream<B> second,
  R Function(A first, B second) combine,
) {
  late StreamController<R> controller;
  StreamSubscription<A>? firstSub;
  StreamSubscription<B>? secondSub;
  A? lastFirst;
  B? lastSecond;
  var hasFirst = false;
  var hasSecond = false;

  void emit() {
    if (hasFirst && hasSecond) {
      controller.add(combine(lastFirst as A, lastSecond as B));
    }
  }

  controller = StreamController<R>(
    onListen: () {
      firstSub = first.listen((value) {
        lastFirst = value;
        hasFirst = true;
        emit();
      }, onError: controller.addError);
      secondSub = second.listen((value) {
        lastSecond = value;
        hasSecond = true;
        emit();
      }, onError: controller.addError);
    },
    onCancel: () async {
      final futures = <Future<void>>[
        if (firstSub != null) firstSub!.cancel(),
        if (secondSub != null) secondSub!.cancel(),
      ];
      firstSub = null;
      secondSub = null;
      await Future.wait(futures);
    },
  );
  return controller.stream;
}
