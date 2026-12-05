import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/constants/app_enums.dart';
import 'package:spendly/core/database/app_database.dart';
import 'package:spendly/core/database/database_providers.dart';
import 'package:spendly/features/goals/presentation/providers/goals_provider.dart';
import 'package:spendly/features/settings/data/repositories/settings_repository_impl.dart';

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

  test('export and import preserve activity and usage history', () async {
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insertActivityEvent(
      ActivityEventsCompanion.insert(
        id: 'event-1',
        kind: 'sync',
        title: 'Cloud backup',
        description: 'Manual backup completed.',
        occurredAt: now,
      ),
    );
    await db.addScreenTimeSeconds(120);

    final payload = await container.read(settingsRepositoryProvider).exportJson();
    final decoded = jsonDecode(payload) as Map<String, dynamic>;
    final data = decoded['data'] as Map<String, dynamic>;

    expect(data['activityEvents'], isA<List>());
    expect(data['appUsageDays'], isA<List>());
    expect((data['activityEvents'] as List).length, 1);
    expect((data['appUsageDays'] as List).length, 1);

    await db.clearAllAndReseed();

    expect(await db.getActivityEvents(), isEmpty);
    expect(await db.getAppUsageDays(), isEmpty);

    await container.read(settingsRepositoryProvider).importJson(payload);

    final restoredEvents = await db.getActivityEvents();
    final restoredUsage = await db.getAppUsageDays();

    expect(restoredEvents, hasLength(2));
    expect(
      restoredEvents.any((event) => event.id == 'event-1' && event.kind == 'sync'),
      isTrue,
    );
    expect(
      restoredEvents.any((event) => event.kind == 'privacy' && event.title == 'Imported JSON'),
      isTrue,
    );
    expect(restoredUsage, hasLength(1));
    expect(restoredUsage.single.totalSeconds, 120);
  });

  test('export and import preserve contribution effective dates and sources', () async {
    final actions = container.read(goalsActionsProvider);
    final now = DateTime.now();

    await actions.addGoal(
      title: 'Trip',
      category: 'Travel',
      targetAmount: 50000,
      initialSaved: 2000,
      targetDate: now.add(const Duration(days: 180)),
      monthlyContribution: 7500,
    );
    final goal = (await db.watchActiveGoals().first).single;
    final backdated = DateTime(now.year - 1, 4, 10);
    await actions.addToGoal(
      goal.id,
      1500,
      note: 'Backdated',
      effectiveDate: backdated,
    );

    final payload = await container.read(settingsRepositoryProvider).exportJson();
    await db.clearAllAndReseed();
    await container.read(settingsRepositoryProvider).importJson(payload);

    final contributions = await db.getGoalContributions();
    final backdatedRow = contributions.firstWhere(
      (item) => item.note == 'Backdated',
    );
    expect(backdatedRow.amount, 1500);
    expect(backdatedRow.effectiveDate, backdated.millisecondsSinceEpoch);
    expect(backdatedRow.source, GoalContributionSource.manual.value);

    final openingRow = contributions.firstWhere(
      (item) => item.note == 'Opening balance',
    );
    expect(openingRow.amount, 2000);
    expect(openingRow.source, GoalContributionSource.opening.value);
  });
}
