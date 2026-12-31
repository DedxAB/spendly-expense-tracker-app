import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/database/app_database.dart';
import 'package:spendly/core/database/database_providers.dart';
import 'package:spendly/features/goals/presentation/providers/goals_provider.dart';
import 'package:spendly/features/home/presentation/providers/home_provider.dart';
import 'package:spendly/features/settings/presentation/providers/settings_provider.dart';
import 'package:spendly/features/transactions/presentation/providers/transactions_provider.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('new database starts with empty goals and can add a goal', () async {
    expect(await db.watchActiveGoals().first, isEmpty);
    expect(await db.watchEmergencyGoalFunds().first, isEmpty);

    await container
        .read(goalsActionsProvider)
        .addGoal(
          title: 'Trip',
          category: 'Travel',
          targetAmount: 50000,
          initialSaved: 5000,
          targetDate: DateTime.now().add(const Duration(days: 180)),
          monthlyContribution: 7500,
        );

    final goals = await db.watchActiveGoals().first;
    expect(goals, hasLength(1));
    expect(goals.single.title, 'Trip');
    expect(goals.single.savedAmount, 5000);

    final contributions = await db
        .watchGoalContributions(goals.single.id)
        .first;
    expect(contributions, hasLength(1));
    expect(contributions.single.amount, 5000);
  });

  test('existing goal can be updated', () async {
    await container
        .read(goalsActionsProvider)
        .addGoal(
          title: 'Trip',
          category: 'Travel',
          targetAmount: 50000,
          initialSaved: 5000,
          targetDate: DateTime.now().add(const Duration(days: 180)),
          monthlyContribution: 7500,
        );

    final createdGoal = (await db.watchActiveGoals().first).single;

    await container
        .read(goalsActionsProvider)
        .updateGoal(
          goalId: createdGoal.id,
          title: 'Japan Trip',
          category: 'Vacation',
          targetAmount: 65000,
          savedAmount: 8000,
          targetDate: DateTime.now().add(const Duration(days: 240)),
          monthlyContribution: 9000,
        );

    final updatedGoal = (await db.watchActiveGoals().first).single;
    expect(updatedGoal.title, 'Japan Trip');
    expect(updatedGoal.category, 'Vacation');
    expect(updatedGoal.targetAmount, 65000);
    expect(updatedGoal.savedAmount, 8000);
    expect(updatedGoal.monthlyContribution, 9000);

    final contributions = await db.watchGoalContributions(createdGoal.id).first;
    expect(contributions, hasLength(2));
    expect(
      contributions.any(
        (item) => item.amount == 3000 && item.note == 'Balance adjustment',
      ),
      isTrue,
    );
  });

  test('opening balances never count towards monthly allocation', () async {
    final actions = container.read(goalsActionsProvider);
    final now = DateTime.now();

    await actions.addGoal(
      title: 'Trip',
      category: 'Travel',
      targetAmount: 50000,
      initialSaved: 5000,
      targetDate: now.add(const Duration(days: 180)),
      monthlyContribution: 7500,
    );

    expect(await db.watchMonthlyGoalAllocation(now).first, 0);

    final goal = (await db.watchActiveGoals().first).single;
    await actions.updateGoal(
      goalId: goal.id,
      title: goal.title,
      category: goal.category,
      targetAmount: goal.targetAmount,
      savedAmount: 8000,
      targetDate: now.add(const Duration(days: 180)),
      monthlyContribution: goal.monthlyContribution,
    );

    // The edit becomes a non-deducting balance adjustment.
    expect(await db.watchMonthlyGoalAllocation(now).first, 0);
  });

  test('manual contributions are allocated to their effective month', () async {
    final actions = container.read(goalsActionsProvider);
    final now = DateTime.now();
    final thisMonth = DateTime(now.year, now.month, 15);
    final lastMonth = DateTime(now.year, now.month - 1, 15);

    await actions.addGoal(
      title: 'Trip',
      category: 'Travel',
      targetAmount: 50000,
      initialSaved: 0,
      targetDate: now.add(const Duration(days: 180)),
      monthlyContribution: 7500,
    );
    final goal = (await db.watchActiveGoals().first).single;

    await actions.addToGoal(goal.id, 3000, effectiveDate: lastMonth);
    expect(await db.watchMonthlyGoalAllocation(now).first, 0);
    expect(
      await db.watchMonthlyGoalAllocation(lastMonth).first,
      closeTo(3000, 0.001),
    );

    await actions.addToGoal(goal.id, 2000, effectiveDate: thisMonth);
    expect(
      await db.watchMonthlyGoalAllocation(now).first,
      closeTo(2000, 0.001),
    );

    // A withdrawal in the same month adds money back to available to spend.
    await actions.removeFromGoal(goal.id, 1000, effectiveDate: thisMonth);
    expect(
      await db.watchMonthlyGoalAllocation(now).first,
      closeTo(1000, 0.001),
    );
  });

  test(
    'future-dated goal and emergency contributions count in their month',
    () async {
      final actions = container.read(goalsActionsProvider);
      final now = DateTime.now();
      final nextMonth = DateTime(now.year, now.month + 1, 1);

      await actions.addGoal(
        title: 'Trip',
        category: 'Travel',
        targetAmount: 50000,
        initialSaved: 0,
        targetDate: now.add(const Duration(days: 365)),
        monthlyContribution: 0,
      );
      final goal = (await db.watchActiveGoals().first).single;
      await actions.addToGoal(goal.id, 3000, effectiveDate: nextMonth);

      await actions.addEmergencyFund(
        title: 'Emergency',
        targetAmount: 10000,
        initialSaved: 0,
        monthlyExpense: 1000,
      );
      final fund = (await db.watchEmergencyGoalFunds().first).single;
      await actions.addToEmergencyFund(
        1500,
        fundId: fund.id,
        effectiveDate: nextMonth,
      );

      expect(await db.watchMonthlyGoalAllocation(now).first, 0);
      expect(
        await db.watchMonthlyGoalAllocation(nextMonth).first,
        closeTo(4500, 0.001),
      );
    },
  );

  test('home available to spend uses net goal allocation', () async {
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
    await addTx('investment-1', 'investment', 1000, 'cat_investment');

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
    await actions.addToGoal(goal.id, 5000, effectiveDate: now);
    await actions.removeFromGoal(goal.id, 1500, effectiveDate: now);

    await container.read(monthlyTotalsProvider.future);
    await container.read(monthlyGoalAllocationProvider.future);
    await container.read(settingsStreamProvider.future);
    final summary = container.read(dashboardSummaryProvider).requireValue;

    expect(summary.monthlyGoalAllocation, closeTo(3500, 0.001));
    expect(summary.availableToSpend, closeTo(3500, 0.001));
  });

  test('home available to spend adds back goal withdrawals', () async {
    final now = DateTime.now();
    final ms = DateTime(now.year, now.month, 10, 12).millisecondsSinceEpoch;

    await db.upsertTransaction(
      TransactionsCompanion.insert(
        id: 'income-1',
        type: 'income',
        amount: 10000,
        categoryId: 'cat_salary',
        paymentMode: 'upi',
        date: ms,
        createdAt: ms,
        updatedAt: ms,
      ),
    );

    final actions = container.read(goalsActionsProvider);
    await actions.addGoal(
      title: 'Trip',
      category: 'Travel',
      targetAmount: 50000,
      initialSaved: 5000,
      targetDate: now.add(const Duration(days: 180)),
      monthlyContribution: 0,
    );
    final goal = (await db.watchActiveGoals().first).single;
    await actions.removeFromGoal(goal.id, 1000, effectiveDate: now);

    await container.read(monthlyTotalsProvider.future);
    await container.read(monthlyGoalAllocationProvider.future);
    await container.read(settingsStreamProvider.future);
    final summary = container.read(dashboardSummaryProvider).requireValue;

    expect(summary.monthlyGoalAllocation, closeTo(-1000, 0.001));
    expect(summary.availableToSpend, closeTo(11000, 0.001));
  });
}
