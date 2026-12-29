import 'package:spendly/core/constants/app_enums.dart';
import 'package:spendly/features/settings/domain/entities/settings_entity.dart';

abstract class SettingsRepository {
  Stream<SettingsEntity> watchSettings();

  Future<void> setBudget(double budget);

  Future<void> setNotificationPreferences({
    required bool budgetAlertsEnabled,
    required bool dailyReminderEnabled,
  });

  Future<({int hour, int minute})> getDailyReminderTime();

  Future<void> setDailyReminderTime({required int hour, required int minute});

  Future<bool> getRecurringRemindersEnabled();

  Future<void> setRecurringRemindersEnabled(bool enabled);

  Future<void> markBudgetAlertNotified(DateTime at);

  Future<void> setThemeMode(AppThemeMode mode);

  Future<void> setPrivacyLockEnabled(bool enabled);

  Future<void> setPreventScreenshotsEnabled(bool enabled);

  Future<void> setShowAmountsEnabled(bool enabled);

  Future<String> exportJson();

  Future<void> importJson(String payload);

  Future<void> clearAllData();
}
