import 'package:flutter/material.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/widgets/app_header.dart';
import 'package:spendly/core/widgets/app_icon_badge.dart';

class AppGuidePage extends StatelessWidget {
  const AppGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.background,
      appBar: const AppHeader(
        mode: AppHeaderMode.back,
        title: 'How Spendly works',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: const [
          _GuideHero(),
          SizedBox(height: 18),
          _SectionLabel('THE IDEA'),
          SizedBox(height: 10),
          _GuideCard(
            icon: Icons.savings_outlined,
            color: Color(0xFF22C55E),
            title: 'Know what is safe to spend',
            body:
                'Spendly is built around one question: how much can you safely spend right now? '
                'It looks at the money that came in and the money already committed to spending, '
                'investments, and goals so the number feels useful, not just decorative.',
          ),
          SizedBox(height: 10),
          _GuideCard(
            icon: Icons.visibility_off_outlined,
            color: Color(0xFF5A9FDB),
            title: 'Private by default',
            body:
                'You can hide amounts anywhere in the app, protect access with Privacy Shield, '
                'and block screenshots. Some totals are shown without exposing your income '
                'directly, so you can still use the app around others.',
          ),
          SizedBox(height: 22),
          _SectionLabel('HOME'),
          SizedBox(height: 10),
          _GuideCard(
            icon: AppIcons.home,
            color: Color(0xFF8B5CF6),
            title: 'Your daily money snapshot',
            body:
                'Available to spend is the money left after spending, investments, and goal '
                'transfers. Spent this month shows your actual expenses. Today, Budget left, '
                'Invested, and Goals give quick context. The chart shows how spending moved '
                'through the month.',
          ),
          SizedBox(height: 22),
          _SectionLabel('PAGES'),
          SizedBox(height: 10),
          _GuideCard(
            icon: AppIcons.history,
            color: Color(0xFFF59E0B),
            title: 'History',
            body:
                'See every transaction in one place. Use search and filters to narrow by type, '
                'date, category, payment mode, or amount. This is the best place to review or '
                'find a specific entry.',
          ),
          SizedBox(height: 10),
          _GuideCard(
            icon: AppIcons.analytics,
            color: Color(0xFF5A9FDB),
            title: 'Analytics',
            body:
                'Analytics explains where money went. Overview shows spending, burn rate, '
                'investments, goal transfers, and budget pace. Income outflow shows how income '
                'was used across expenses, investments, goals, and what was left unspent.',
          ),
          SizedBox(height: 10),
          _GuideCard(
            icon: AppIcons.budget,
            color: Color(0xFF22C55E),
            title: 'Budget',
            body:
                'Set a monthly budget and optional category limits. Budget left on Home and the '
                'budget pace in Analytics use this to show whether you are on track.',
          ),
          SizedBox(height: 10),
          _GuideCard(
            icon: AppIcons.goals,
            color: Color(0xFF8B5CF6),
            title: 'Goals',
            body:
                'Track savings goals and an emergency fund. Money added to goals is counted as a '
                'goal transfer/allocation, so it reduces available-to-spend without being counted '
                'as an expense.',
          ),
          SizedBox(height: 22),
          _SectionLabel('ACTIONS'),
          SizedBox(height: 10),
          _GuideCard(
            icon: AppIcons.plus,
            color: Color(0xFF22C55E),
            title: 'Add transactions',
            body:
                'Use the + button to record an expense, income, or investment. Pick the right '
                'type and category so reports stay accurate. On the Goals tab, + creates a goal '
                'instead.',
          ),
          SizedBox(height: 10),
          _GuideCard(
            icon: Icons.repeat_rounded,
            color: Color(0xFFF97316),
            title: 'Recurring, lend & borrow',
            body:
                'Recurring tracks repeating bills or income. Lend/Borrow helps you remember '
                'money you gave or owe, without mixing it into normal spending.',
          ),
          SizedBox(height: 22),
          _SectionLabel('QUICK TIPS'),
          SizedBox(height: 10),
          _TipCard(
            tips: [
              'Set a monthly budget first to make Home and Analytics more useful.',
              'Log investments and goal transfers separately from expenses for accurate "available to spend".',
              'Use categories consistently; they power the breakdown charts.',
              'Turn on Privacy Shield if you open Spendly in public.',
              'Use backup/export before switching phones or clearing data.',
            ],
          ),
        ],
      ),
    );
  }
}

class _GuideHero extends StatelessWidget {
  const _GuideHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.border.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppIconBadge(
            icon: Icons.auto_awesome_rounded,
            color: AppColors.gold,
            size: 44,
            iconSize: 22,
            borderRadius: 14,
          ),
          const SizedBox(height: 14),
          Text(
            'A calmer way to understand money',
            style: TextStyle(
              color: context.textPrimary,
              fontSize: AppFontSizes.heading,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Spendly focuses on clarity: what you spent, what is committed, and what is still safe to spend.',
            style: TextStyle(
              color: context.textSecondary,
              fontSize: AppFontSizes.bodyPlus,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        color: context.textSecondary,
        fontSize: AppFontSizes.overlinePlus,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.border.withValues(alpha: 0.65)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBadge(
            icon: icon,
            color: color,
            size: 36,
            iconSize: 18,
            borderRadius: 12,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: AppFontSizes.bodyLarge,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: AppFontSizes.body,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.tips});
  final List<String> tips;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.border.withValues(alpha: 0.65)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < tips.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontSize: AppFontSizes.caption,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tips[i],
                    style: TextStyle(
                      color: context.textSecondary,
                      fontSize: AppFontSizes.body,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
            if (i != tips.length - 1) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
