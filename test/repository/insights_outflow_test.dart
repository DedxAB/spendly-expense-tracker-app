import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/constants/app_enums.dart';
import 'package:spendly/core/database/app_database.dart';
import 'package:spendly/core/database/database_providers.dart';
import 'package:spendly/features/goals/presentation/providers/goals_provider.dart';
import 'package:spendly/features/insights/presentation/providers/insights_provider.dart';

void main() {
  test(
    'outflow breakdown and trend include expenses, investments and goals',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(() async {
        container.dispose();
        await db.close();
      });

      final now = DateTime.now();
      final ms = DateTime(now.year, now.month, 10, 12).millisecondsSinceEpoch;

      Future<void> addTx(
        String id,
        String type,
        double amount,
        String categoryId,
      ) {
        return db.upsertTransaction(
          TransactionsCompanion.insert(
            id: id,
            type: type,
            amount: amount,
            categoryId: categoryId,
            paymentMode: 'upi',
            date: ms,
            createdAt: ms,
            updatedAt: ms,
          ),
        );
      }

      await addTx('income-1', 'income', 10000, 'cat_salary');
      await addTx('expense-1', 'expense', 2000, 'cat_food');
      await addTx('investment-1', 'investment', 1500, 'cat_investment');
      await addTx('legacy-goal', 'investment', 999, 'cat_goal_transfer');

      final actions = container.read(goalsActionsProvider);
      await actions.addGoal(
        title: 'Trip',
        category: 'Travel',
        targetAmount: 50000,
        initialSaved: 0,
        targetDate: now.add(const Duration(days: 180)),
        monthlyContribution: 0,
      );
      final goal = (await db.watchActiveGoals().first).single;
      await actions.addToGoal(goal.id, 700, effectiveDate: now);

      await actions.addEmergencyFund(
        title: 'Emergency',
        targetAmount: 10000,
        initialSaved: 0,
        monthlyExpense: 1000,
      );
      final fund = (await db.watchEmergencyGoalFunds().first).single;
      await actions.addToEmergencyFund(
        300,
        fundId: fund.id,
        effectiveDate: now,
      );

      final outflow = await container.read(insightsOutflowProvider.future);
      expect(outflow.income, 10000);
      expect(outflow.expense, 2000);
      expect(outflow.investment, 1500);
      expect(outflow.goalTransfer, 1000);
      expect(outflow.goalContributions, 1000);
      expect(outflow.goalWithdrawals, 0);
      expect(outflow.outflow, 4500);
      expect(outflow.left, 5500);

      final trend = await container.read(insightsOutflowTrendProvider.future);
      expect(trend.fold<double>(0, (sum, p) => sum + p.expense), 2000);
      expect(trend.fold<double>(0, (sum, p) => sum + p.investment), 1500);
      expect(trend.fold<double>(0, (sum, p) => sum + p.goalTransfer), 1000);
      expect(trend.fold<double>(0, (sum, p) => sum + p.income), 10000);

      container.read(insightsViewModeProvider.notifier).state =
          InsightsViewMode.yearly;
      final yearlyOutflow = await container.read(
        insightsOutflowProvider.future,
      );
      expect(yearlyOutflow.investment, 1500);
      expect(yearlyOutflow.goalTransfer, 1000);
      expect(yearlyOutflow.goalContributions, 1000);
      expect(yearlyOutflow.goalWithdrawals, 0);
      expect(yearlyOutflow.outflow, 4500);
    },
  );

  test(
    'yearly goal transfer separates contributions from withdrawals',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(() async {
        container.dispose();
        await db.close();
      });

      container.read(insightsSelectedMonthProvider.notifier).state = DateTime(
        2026,
        12,
        1,
      );

      final actions = container.read(goalsActionsProvider);
      await actions.addGoal(
        title: 'Trip',
        category: 'Travel',
        targetAmount: 50000,
        initialSaved: 0,
        targetDate: DateTime(2027, 6, 1),
        monthlyContribution: 0,
      );
      final goal = (await db.watchActiveGoals().first).single;

      // November: contribute 5,000 and withdraw 1,500 (net 3,500).
      await actions.addToGoal(
        goal.id,
        5000,
        effectiveDate: DateTime(2026, 11, 10),
      );
      await actions.removeFromGoal(
        goal.id,
        1500,
        effectiveDate: DateTime(2026, 11, 20),
      );
      // December: contribute 2,000 and add 500 interest (interest is excluded).
      await actions.addToGoal(
        goal.id,
        2000,
        effectiveDate: DateTime(2026, 12, 5),
      );
      await actions.addToGoal(
        goal.id,
        500,
        source: GoalContributionSource.interest,
        effectiveDate: DateTime(2026, 12, 6),
      );

      final monthly = await container.read(insightsAllocationProvider.future);
      expect(monthly.goalContributions, 2000);
      expect(monthly.goalWithdrawals, 0);
      expect(monthly.goalTransfer, 2000);

      container.read(insightsViewModeProvider.notifier).state =
          InsightsViewMode.yearly;
      final yearly = await container.read(insightsAllocationProvider.future);
      expect(yearly.goalContributions, 7000);
      expect(yearly.goalWithdrawals, 1500);
      expect(yearly.goalTransfer, 5500);

      final yearlyOutflow = await container.read(
        insightsOutflowProvider.future,
      );
      expect(yearlyOutflow.goalContributions, 7000);
      expect(yearlyOutflow.goalWithdrawals, 1500);
      expect(yearlyOutflow.goalTransfer, 5500);
      expect(yearlyOutflow.outflow, 5500);
    },
  );
}
