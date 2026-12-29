import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/widgets/app_card.dart';
import 'package:spendly/core/widgets/app_editorial_hero.dart';
import 'package:spendly/core/widgets/app_header.dart';
import 'package:spendly/features/activity/data/repositories/activity_repository_impl.dart';

class ActivityScreenTimePage extends ConsumerWidget {
  const ActivityScreenTimePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usage = ref.watch(allUsageDaysProvider);
    final events = ref.watch(recentActivityEventsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: context.background,
      appBar: AppHeader(
        mode: AppHeaderMode.back,
        title: 'Activity',
        onLeadingTap: () => Navigator.of(context).maybePop(),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          MediaQuery.paddingOf(context).top + 70 + 8,
          20,
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          usage.when(
            data: (items) => _ScreenTimeHero(days: items),
            loading: () => const _LoadingCard(height: 180),
            error: (_, __) =>
                const _StateCard(message: 'Screen time unavailable'),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: Text(
                  'RECENT ACTIVITY',
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: AppFontSizes.captionPlus,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
              const _WindowBadge(),
            ],
          ),
          const SizedBox(height: 10),
          events.when(
            data: (items) {
              if (items.isEmpty) {
                return const _StateCard(
                  message: 'No recent activity yet',
                  subtitle: 'Your actions in Spendly will show up here.',
                );
              }
              return AppCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      _ActivityEventRow(
                        event: items[i],
                        isFirst: i == 0,
                        isLast: i == items.length - 1,
                      ),
                  ],
                ),
              );
            },
            loading: () => const _LoadingCard(height: 120),
            error: (_, __) =>
                const _StateCard(message: 'Activity trail unavailable'),
          ),
        ],
      ),
    );
  }
}

class _ScreenTimeHero extends StatelessWidget {
  const _ScreenTimeHero({required this.days});

  final List<AppUsageDayEntry> days;

  @override
  Widget build(BuildContext context) {
    final todayKey = _dateKey(DateTime.now());
    final today = days.fold<int>(
      0,
      (sum, day) => day.dateKey == todayKey ? day.totalSeconds : sum,
    );
    final lifetime = days.fold<int>(0, (sum, day) => sum + day.totalSeconds);
    final activeDays = days.where((d) => d.totalSeconds > 0).length;

    return AppEditorialHero(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      glows: const [
        AppHeroGlow(
          color: AppHeroColors.green,
          alpha: 0.16,
          size: 160,
          top: -50,
          right: -20,
        ),
        AppHeroGlow(
          color: AppHeroColors.amber,
          alpha: 0.12,
          size: 130,
          bottom: -40,
          left: -10,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: AppHeroEyebrow(label: 'SCREEN TIME')),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppHeroColors.green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  border: Border.all(
                    color: AppHeroColors.green.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppHeroColors.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'LIVE',
                      style: TextStyle(
                        color: AppHeroColors.green,
                        fontSize: AppFontSizes.overlinePlus,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            _formatDuration(today),
            style: const TextStyle(
              color: AppHeroColors.ink,
              fontSize: AppFontSizes.heroLg,
              fontWeight: FontWeight.w700,
              letterSpacing: -1.2,
              height: 1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Used in Spendly today',
            style: TextStyle(
              color: AppHeroColors.inkSoft.withValues(alpha: 0.9),
              fontSize: AppFontSizes.label,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          const AppHeroDivider(),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AppHeroMetric.custom(
                  label: 'All time',
                  child: Text(
                    _formatDuration(lifetime),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppHeroColors.amber,
                      fontSize: AppFontSizes.body,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.1,
                    ),
                  ),
                ),
              ),
              const AppHeroDivider(height: 42),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: AppHeroMetric(
                    label: 'Active days',
                    value: '$activeDays',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) return '${hours}h ${minutes}m';
    if (minutes > 0) return '${minutes}m';
    return '${seconds}s';
  }

  String _dateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}

class _WindowBadge extends StatelessWidget {
  const _WindowBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: context.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: context.border),
      ),
      child: Text(
        'Last 3 days',
        style: TextStyle(
          color: context.textSecondary,
          fontSize: AppFontSizes.caption,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ActivityEventRow extends StatelessWidget {
  const _ActivityEventRow({
    required this.event,
    required this.isFirst,
    required this.isLast,
  });

  final ActivityEventEntry event;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final time = _timeLabel(event.occurredAt);
    final lineColor = context.border.withValues(alpha: 0.9);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 20,
              child: Column(
                children: [
                  Container(
                    width: 2,
                    height: 14,
                    color: isFirst ? Colors.transparent : lineColor,
                  ),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: AppHeroColors.green.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppHeroColors.green.withValues(alpha: 0.22),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Container(
                      width: 2,
                      color: isLast ? Colors.transparent : lineColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            event.title,
                            style: TextStyle(
                              color: context.textPrimary,
                              fontSize: AppFontSizes.bodyPlus,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            event.description,
                            style: TextStyle(
                              color: context.textSecondary,
                              fontSize: AppFontSizes.label,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      time,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: AppFontSizes.captionPlus,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _timeLabel(DateTime at) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final eventDay = DateTime(at.year, at.month, at.day);
    final prefix = eventDay == today
        ? 'Today'
        : eventDay == today.subtract(const Duration(days: 1))
        ? 'Yesterday'
        : DateFormat('MMM d').format(at);
    return '$prefix\n${DateFormat('h:mm a').format(at)}';
  }
}

class _StateCard extends StatelessWidget {
  const _StateCard({required this.message, this.subtitle});

  final String message;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: TextStyle(
              color: context.textPrimary,
              fontSize: AppFontSizes.bodyLarge,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: TextStyle(
                color: context.textSecondary,
                fontSize: AppFontSizes.label,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: SizedBox(
        height: height,
        child: const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
