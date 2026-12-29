import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/core/widgets/app_header.dart';
import 'package:spendly/core/widgets/app_icon_badge.dart';
import 'package:spendly/core/widgets/amount_mask.dart';
import 'package:spendly/features/home/presentation/providers/home_provider.dart';
import 'package:spendly/features/settings/presentation/providers/settings_provider.dart';

String _formatReminderTime(int hour, int minute) {
  final tod = TimeOfDay(hour: hour, minute: minute);
  final h = tod.hourOfPeriod == 0 ? 12 : tod.hourOfPeriod;
  final m = tod.minute.toString().padLeft(2, '0');
  final period = tod.period == DayPeriod.am ? 'AM' : 'PM';
  return '$h:$m $period';
}

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardSummaryProvider).valueOrNull;
    final settings = ref.watch(settingsStreamProvider).valueOrNull;

    return Scaffold(
      backgroundColor: context.background,
      appBar: AppHeader(
        mode: AppHeaderMode.back,
        title: 'Notifications',
        onLeadingTap: () => Navigator.of(context).maybePop(),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.smPlus,
          AppSpacing.md,
          AppSpacing.smPlus,
          AppSpacing.md,
        ),
        children: [
          Text(
            'Stay informed about your finances.',
            style: TextStyle(
              color: context.textSecondary,
              fontSize: AppFontSizes.bodyLarge,
            ),
          ),
          const SizedBox(height: 20),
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
              return '$reminder ? $alerts ? $recurring';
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: context.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: context.border),
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIconBadge(icon: icon, color: color, size: 42, iconSize: 20),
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
                                fontSize: AppFontSizes.subhead,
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
                          fontSize: AppFontSizes.body,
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
