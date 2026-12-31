import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spendly/core/notifications/local_notification_service.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/core/widgets/app_card.dart';
import 'package:spendly/core/widgets/app_header.dart';
import 'package:spendly/core/widgets/app_icon_badge.dart';
import 'package:spendly/core/widgets/amount_mask.dart';
import 'package:spendly/core/widgets/app_toast.dart';
import 'package:spendly/features/home/presentation/providers/home_provider.dart';
import 'package:spendly/features/settings/presentation/providers/settings_provider.dart';

String _formatReminderTime(int hour, int minute) {
  final tod = TimeOfDay(hour: hour, minute: minute);
  final h = tod.hourOfPeriod == 0 ? 12 : tod.hourOfPeriod;
  final m = tod.minute.toString().padLeft(2, '0');
  final period = tod.period == DayPeriod.am ? 'AM' : 'PM';
  return '$h:$m $period';
}

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  bool? _permissionGranted;
  bool? _exactAlarmGranted;
  bool _checkingPermission = false;
  bool _sendingTest = false;

  @override
  void initState() {
    super.initState();
    _refreshPermission();
  }

  Future<void> _refreshPermission() async {
    if (_checkingPermission) return;
    setState(() => _checkingPermission = true);
    final service = ref.read(localNotificationServiceProvider);
    await service.initialize();
    final enabled = await service.areNotificationsEnabled();
    final exact = await service.canScheduleExactAlarms();
    if (!mounted) return;
    setState(() {
      _permissionGranted = enabled;
      _exactAlarmGranted = exact;
      _checkingPermission = false;
    });
  }

  Future<void> _requestPermission() async {
    final service = ref.read(localNotificationServiceProvider);
    await service.initialize();
    await service.requestPermission();
    if (!await service.canScheduleExactAlarms()) {
      await service.requestExactAlarmPermission();
    }
    await _refreshPermission();
  }

  Future<void> _sendTestNotification() async {
    if (_sendingTest) return;
    setState(() => _sendingTest = true);
    final service = ref.read(localNotificationServiceProvider);
    final ok = await service.showTestNotification();
    await _refreshPermission();
    if (!mounted) return;
    setState(() => _sendingTest = false);
    showAppToast(
      context,
      ok
          ? 'Test notification sent. Check notification shade.'
          : 'Could not send test notification. Check permission/settings.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(dashboardSummaryProvider).valueOrNull;
    final settings = ref.watch(settingsStreamProvider).valueOrNull;

    final permissionLabel = _checkingPermission
        ? 'Checking...'
        : (_permissionGranted == true
              ? (_exactAlarmGranted == true ? 'Allowed' : 'Partial')
              : _permissionGranted == false
              ? 'Not allowed'
              : 'Unknown');
    final permissionColor = _permissionGranted == true
        ? (_exactAlarmGranted == true
              ? const Color(0xFF3DD07B)
              : AppColors.gold)
        : _permissionGranted == false
        ? AppColors.expense
        : context.textSecondary;

    return Scaffold(
      backgroundColor: context.background,
      appBar: AppHeader(
        mode: AppHeaderMode.back,
        title: 'Notifications',
        onLeadingTap: () => Navigator.of(context).maybePop(),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.smPlus,
          AppSpacing.md,
          AppSpacing.smPlus,
          AppSpacing.md,
        ),
        children: [
          _NotificationCard(
            icon: AppIcons.bell,
            title: 'System notification permission',
            message: _permissionGranted == true
                ? (_exactAlarmGranted == true
                      ? 'Notifications and precise alarms are allowed.'
                      : 'Notifications allowed. Tap Allow / Refresh and enable “Alarms & reminders” so reminders fire on time even with battery optimization on.')
                : 'Allow notifications so daily reminders and alerts can appear.',
            color: permissionColor,
            trailing: _StatusBadge(
              label: permissionLabel,
              color: permissionColor,
            ),
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _checkingPermission ? null : _requestPermission,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    textStyle: const TextStyle(
                      fontSize: AppFontSizes.label,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Allow / Refresh'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: _sendingTest ? null : _sendTestNotification,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    textStyle: const TextStyle(
                      fontSize: AppFontSizes.label,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Text(_sendingTest ? 'Sending...' : 'Send test'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (summary != null && summary.remainingBudget < 0)
            _NotificationCard(
              icon: AppIcons.budget,
              title: 'Budget exceeded',
              message:
                  'You are over budget by ${Formatters.currency(summary.remainingBudget.abs())} this month.',
              color: AppColors.expense,
              trailing: _StatusBadge(label: 'OVER', color: AppColors.expense),
            ),
          _NotificationCard(
            icon: AppIcons.bell,
            title: 'Notification preferences',
            message: () {
              final reminderOn = settings?.dailyReminderEnabled ?? false;
              final alertsOn = settings?.budgetAlertsEnabled ?? false;
              final recurringOn =
                  ref.watch(recurringRemindersEnabledProvider).valueOrNull ??
                  false;
              final time = ref.watch(dailyReminderTimeProvider).valueOrNull;
              final timeLabel = time == null
                  ? '8:00 PM'
                  : _formatReminderTime(time.hour, time.minute);
              final reminder = reminderOn
                  ? 'Daily reminder: On ($timeLabel)'
                  : 'Daily reminder: Off';
              final alerts = alertsOn
                  ? 'Budget alerts: On'
                  : 'Budget alerts: Off';
              final recurring = recurringOn
                  ? 'Recurring: On'
                  : 'Recurring: Off';
              return '$reminder · $alerts · $recurring';
            }(),
            color: context.homeAccentPurple,
            onTap: () => context.push('/settings'),
            trailing: Icon(
              AppIcons.chevronRight,
              size: 18,
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.color,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color color;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      radius: AppRadii.lg,
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIconBadge(icon: icon, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontSize: AppFontSizes.body,
                                fontWeight: FontWeight.w600,
                                color: context.textPrimary,
                              ),
                            ),
                          ),
                          if (trailing != null) trailing!,
                        ],
                      ),
                      const SizedBox(height: 4),
                      FormattedAmountText(
                        message,
                        style: TextStyle(
                          fontSize: AppFontSizes.label,
                          color: context.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: AppFontSizes.caption,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
