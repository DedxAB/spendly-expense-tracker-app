import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
      expect(yearlyOutflow.outflow, 4500);
    },
  );
}
