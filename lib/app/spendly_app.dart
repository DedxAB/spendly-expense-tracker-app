import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendly/app/app_router.dart';
import 'package:spendly/core/lock/privacy_lock_gate.dart';
import 'package:spendly/core/notifications/local_notification_service.dart';
import 'package:spendly/core/theme/app_theme.dart';
import 'package:spendly/core/theme/app_theme_provider.dart';
import 'package:spendly/core/utils/amount_visibility.dart';
import 'package:spendly/core/utils/privacy_guard.dart';
import 'package:spendly/features/home/presentation/providers/home_provider.dart';
import 'package:spendly/features/recurring/presentation/providers/recurring_provider.dart';
import 'package:spendly/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:spendly/features/settings/domain/entities/settings_entity.dart';
import 'package:spendly/features/settings/presentation/providers/settings_provider.dart';

final _notificationBootstrapProvider = FutureProvider<void>((ref) async {
  final settings = ref.read(settingsStreamProvider).valueOrNull;
  if (settings == null) {
    final loaded = await ref.watch(settingsStreamProvider.future);
    await _syncNotifications(ref, loaded);
    return;
  }
  await _syncNotifications(ref, settings);
});

Future<void> _syncNotifications(Ref ref, SettingsEntity settings) async {
  try {
    final notifications = ref.read(localNotificationServiceProvider);
    await notifications.initialize();
    if (settings.dailyReminderEnabled) {
      final time = await ref
          .read(settingsRepositoryProvider)
          .getDailyReminderTime();
      await notifications.scheduleDailyReminder(
        hour: time.hour,
        minute: time.minute,
      );
    } else {
      await notifications.cancelDailyReminder();
    }

    final recurringEnabled = await ref
        .read(settingsRepositoryProvider)
        .getRecurringRemindersEnabled();
    final rules = ref.read(recurringRulesProvider).valueOrNull ?? const [];
    if (recurringEnabled) {
      await notifications.syncRecurringReminders(rules);
    } else {
      for (final r in rules) {
        await notifications.cancelRecurringReminder(r.id);
      }
    }
  } catch (_) {
    // Never crash app because notification sync failed.
  }
}

class SpendlyApp extends ConsumerWidget {
  const SpendlyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(recurringBootstrapProvider);
    ref.watch(_notificationBootstrapProvider);
    ref.listen(settingsStreamProvider, (previous, next) async {
      final settings = next.valueOrNull;
      if (settings == null) return;
      final prev = previous?.valueOrNull;
      try {
        if (prev?.showAmountsEnabled != settings.showAmountsEnabled) {
          AmountVisibilityController.setVisible(settings.showAmountsEnabled);
        }
        if (prev?.preventScreenshotsEnabled !=
            settings.preventScreenshotsEnabled) {
          await PrivacyGuard.setWindowSecure(
            settings.preventScreenshotsEnabled,
          );
        }

        final reminderChanged =
            prev?.dailyReminderEnabled != settings.dailyReminderEnabled;
        // Only reschedule on reminder toggle changes. Time changes are handled
        // by the time picker flow; unrelated settings updates are ignored.
        if (!reminderChanged && prev != null) return;

        final notifications = ref.read(localNotificationServiceProvider);
        await notifications.initialize();
        if (settings.dailyReminderEnabled) {
          final time = await ref
              .read(settingsRepositoryProvider)
              .getDailyReminderTime();
          await notifications.scheduleDailyReminder(
            hour: time.hour,
            minute: time.minute,
          );
        } else {
          await notifications.cancelDailyReminder();
        }
      } catch (_) {
        // Keep app running even if a side-effect fails.
      }
    });
    ref.listen(dashboardSummaryProvider, (previous, next) async {
      final summary = next.valueOrNull;
      final settings = ref.read(settingsStreamProvider).valueOrNull;
      if (summary == null || settings == null) return;
      if (!settings.budgetAlertsEnabled) return;
      if (summary.remainingBudget >= 0) return;
      final now = DateTime.now();
      final last = settings.lastBudgetAlertAt;
      final alreadySentToday =
          last != null &&
          last.year == now.year &&
          last.month == now.month &&
          last.day == now.day;
      if (alreadySentToday) return;
      await ref
          .read(localNotificationServiceProvider)
          .showBudgetAlert(summary.remainingBudget.abs());
      await ref.read(settingsRepositoryProvider).markBudgetAlertNotified(now);
    });
    ref.listen(recurringRulesProvider, (previous, next) async {
      final rules = next.valueOrNull;
      if (rules == null) return;
      try {
        final enabled = await ref
            .read(settingsRepositoryProvider)
            .getRecurringRemindersEnabled();
        final notifications = ref.read(localNotificationServiceProvider);
        await notifications.initialize();
        if (enabled) {
          await notifications.syncRecurringReminders(rules);
        } else {
          for (final r in rules) {
            await notifications.cancelRecurringReminder(r.id);
          }
        }
      } catch (_) {
        // Notification sync is best-effort.
      }
    });
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isMono = ref.watch(isMonoThemeProvider);

    return ValueListenableBuilder<bool>(
      valueListenable: AmountVisibilityController.showAmounts,
      builder: (context, _, __) {
        return MaterialApp.router(
          title: 'Spendly',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme(),
          darkTheme: isMono ? AppTheme.monoTheme() : AppTheme.darkTheme(),
          themeMode: themeMode,
          routerConfig: router,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en', 'US'), Locale('en', 'GB')],
          builder: (context, child) {
            final brightness = Theme.of(context).brightness;
            Widget content = PrivacyLockGate(
              child: child ?? const SizedBox.shrink(),
            );
            if (isMono) {
              content = ColorFiltered(
                colorFilter: const ColorFilter.matrix(_monoColorMatrix),
                child: content,
              );
            }
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: brightness == Brightness.dark
                  ? const SystemUiOverlayStyle(
                      statusBarColor: Colors.transparent,
                      statusBarIconBrightness: Brightness.light,
                      systemStatusBarContrastEnforced: false,
                      systemNavigationBarColor: Colors.transparent,
                      systemNavigationBarDividerColor: Colors.transparent,
                      systemNavigationBarIconBrightness: Brightness.light,
                      systemNavigationBarContrastEnforced: false,
                    )
                  : const SystemUiOverlayStyle(
                      statusBarColor: Colors.transparent,
                      statusBarIconBrightness: Brightness.dark,
                      systemStatusBarContrastEnforced: false,
                      systemNavigationBarColor: Colors.transparent,
                      systemNavigationBarDividerColor: Colors.transparent,
                      systemNavigationBarIconBrightness: Brightness.dark,
                      systemNavigationBarContrastEnforced: false,
                    ),
              child: content,
            );
          },
        );
      },
    );
  }

  /// Luminance-preserving grayscale used by the optional Mono appearance.
  /// Keeps relative brightness so charts, badges and hero glows stay legible
  /// while all hue is removed.
  static const List<double> _monoColorMatrix = <double>[
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ];
}
