import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/database/app_database.dart';
import 'package:spendly/core/database/database_providers.dart';
import 'package:spendly/features/goals/presentation/providers/goals_provider.dart';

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
}
