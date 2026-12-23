import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spendly/core/widgets/app_confirm_dialog.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/widgets/amount_mask.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/core/widgets/app_header.dart';
import 'package:spendly/core/widgets/app_glass_fab.dart';
import 'package:spendly/core/widgets/app_initials_avatar.dart';
import 'package:spendly/core/widgets/app_editorial_hero.dart';
import 'package:spendly/core/widgets/app_input_dialog.dart';
import 'package:spendly/core/widgets/swipe_actions_info_button.dart';
import 'package:spendly/core/widgets/swipe_hint_coach.dart';
import 'package:spendly/features/lend/domain/repositories/lend_repository.dart';
import 'package:spendly/features/lend/data/repositories/lend_repository_impl.dart';
import 'package:spendly/features/lend/presentation/providers/lend_provider.dart';

const _kLendGreen = Color(0xFF38D97A);
const _kLendRed = Color(0xFFFF5C6C);
const _kLendPurple = Color(0xFF8B5CF6);
const _kLendGreenTint = Color(0xFF0F2A1C);
const _kLendRedTint = Color(0xFF2A1313);
const _kLendGreenLight = Color(0xFF0E9C58);
const _kLendRedLight = Color(0xFFE03550);
const _kLendPurpleLight = Color(0xFF7157D8);
const _kLendGreenTintLight = Color(0xFFE7F7EE);
const _kLendRedTintLight = Color(0xFFFDE7EA);

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _green(BuildContext context) =>
    _isDark(context) ? _kLendGreen : _kLendGreenLight;

Color _red(BuildContext context) =>
    _isDark(context) ? _kLendRed : _kLendRedLight;

Color _purple(BuildContext context) =>
    _isDark(context) ? _kLendPurple : _kLendPurpleLight;

Color _greenTint(BuildContext context) =>
    _isDark(context) ? _kLendGreenTint : _kLendGreenTintLight;

Color _redTint(BuildContext context) =>
    _isDark(context) ? _kLendRedTint : _kLendRedTintLight;

class LendPage extends ConsumerWidget {
  const LendPage({super.key});

  Future<void> _editPerson(
    BuildContext context,
    LendRepository repository, {
    required String personId,
    required String personName,
  }) async {
    final renamed = await showAppTextInputDialog(
      context,
      title: 'Edit Person',
      hintText: 'Person name',
      confirmText: 'Save',
      textCapitalization: TextCapitalization.words,
      initialValue: personName,
    );
    if (renamed == null || renamed.trim().isEmpty) return;
    await repository.renamePerson(personId: personId, name: renamed.trim());
  }

  Future<void> _showAddPersonDialog(
    BuildContext context,
    LendRepository repository,
  ) async {
    final name = await showAppTextInputDialog(
      context,
      title: 'Add Person',
      hintText: 'Person name',
      confirmText: 'Add',
      textCapitalization: TextCapitalization.words,
      requiredLabel: 'Name',
    );
    if (name == null) return;
    await repository.addPerson(name.trim());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(lendOverviewProvider);

    return Scaffold(
      backgroundColor: context.background,
      appBar: AppHeader(
        mode: AppHeaderMode.back,
        title: 'Lend & Borrow',
        onLeadingTap: () => Navigator.of(context).maybePop(),
      ),
      body: overview.when(
        data: (data) {
          final net = data.totalToReceive - data.totalToPay;
          return ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.smPlus,
              AppSpacing.xs,
              AppSpacing.smPlus,
              120 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              _LendHero(
                toReceive: data.totalToReceive,
                toPay: data.totalToPay,
                net: net,
                peopleCount: data.peopleBalances.length,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Text(
                    'People',
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: AppFontSizes.heading,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (data.peopleBalances.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: context.surfaceAlt,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        border: Border.all(
                          color: context.border.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Text(
                        '${data.peopleBalances.length}',
                        style: TextStyle(
                          color: context.textSecondary,
                          fontSize: AppFontSizes.caption,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  const Spacer(),
                  const SwipeActionsInfoButton(
                    tooltip: 'Lend and borrow swipe help',
                    title: 'Lend & Borrow actions',
                    message:
                        'People can be swiped to edit or delete from the list.',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (data.peopleBalances.isEmpty)
                const _InlineEmpty(
                  icon: AppIcons.usersRound,
                  message:
                      'No people yet. Tap + to add someone and track what you lend or borrow.',
                ),
              ...data.peopleBalances.indexed.map((entry) {
                final index = entry.$1;
                final item = entry.$2;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Dismissible(
                    key: ValueKey(item.person.id),
                    direction: DismissDirection.horizontal,
                    confirmDismiss: (direction) async {
                      if (direction == DismissDirection.startToEnd) {
                        final repo = ref.read(lendRepositoryProvider);
                        await _editPerson(
                          context,
                          repo,
                          personId: item.person.id,
                          personName: item.person.name,
                        );
                        return false;
                      }
                      return showAppDeleteConfirmDialog(
                        context,
                        title: 'Delete person?',
                        message:
                            'Delete ${item.person.name} and all related lend/borrow entries?',
                      );
                    },
                    onDismissed: (_) {
                      final repo = ref.read(lendRepositoryProvider);
                      repo.deletePerson(item.person.id);
                    },
                    background: Container(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      color: _greenTint(context),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(AppIcons.edit, color: _green(context)),
                          const SizedBox(width: 8),
                          Text(
                            'EDIT',
                            style: TextStyle(
                              color: _green(context),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    secondaryBackground: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      color: _redTint(context),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'DELETE',
                            style: TextStyle(
                              color: _red(context),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(AppIcons.trash, color: _red(context)),
                        ],
                      ),
                    ),
                    child: SwipeHintCoach(
                      enabled: index == 0,
                      child: _PersonCard(item: item),
                    ),
                  ),
                );
              }),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Failed to load: $error')),
      ),
      floatingActionButton: AppGlassFab(
        tooltip: 'Add person',
        onPressed: () {
          final repo = ref.read(lendRepositoryProvider);
          _showAddPersonDialog(context, repo);
        },
      ),
    );
  }
}

class _LendHero extends StatelessWidget {
  const _LendHero({
    required this.toReceive,
    required this.toPay,
    required this.net,
    required this.peopleCount,
  });

  final double toReceive;
  final double toPay;
  final double net;
  final int peopleCount;

  @override
  Widget build(BuildContext context) {
    final netColor = net > 0
        ? AppHeroColors.green
        : net < 0
        ? AppHeroColors.red
        : AppHeroColors.inkSoft;
    final netLabel = net > 0
        ? 'YOU GET'
        : net < 0
        ? 'YOU OWE'
        : 'SETTLED';
    return AppEditorialHero(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      glows: const [
        AppHeroGlow(
          color: AppHeroColors.green,
          alpha: 0.16,
          size: 168,
          top: -56,
          right: -30,
        ),
        AppHeroGlow(
          color: AppHeroColors.purple,
          alpha: 0.14,
          size: 180,
          bottom: -68,
          left: -44,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHeroEyebrow(
            label: 'LEND & BORROW',
            dotColor: netColor,
            trailing: AppHeroPill(label: netLabel, color: netColor),
          ),
          const SizedBox(height: 12),
          const Text(
            'Net balance',
            style: TextStyle(
              color: AppHeroColors.inkSoft,
              fontSize: AppFontSizes.captionPlus,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                if (net != 0)
                  Text(
                    net > 0 ? '+' : '-',
                    style: TextStyle(
                      color: netColor,
                      fontSize: AppFontSizes.largeDisplay,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                    ),
                  ),
                AmountView(
                  net.abs(),
                  formatter: Formatters.currencyCompact,
                  style: TextStyle(
                    color: net == 0 ? AppHeroColors.ink : netColor,
                    fontSize: AppFontSizes.hero,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.9,
                    height: 1.05,
                  ),
                  maskColor: net == 0 ? AppHeroColors.ink : netColor,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            net == 0
                ? 'All settled up with everyone.'
                : net > 0
                ? 'Overall, people owe you more than you owe.'
                : 'Overall, you owe more than you will receive.',
            style: TextStyle(
              color: AppHeroColors.inkSoft.withValues(alpha: 0.85),
              fontSize: AppFontSizes.captionPlus,
              fontWeight: FontWeight.w500,
            ),
          ),
          const AppHeroHairline(verticalMargin: 13),
          Row(
            children: [
              Expanded(
                child: AppHeroMetric.custom(
                  label: 'TO RECEIVE',
                  child: AmountView(
                    toReceive,
                    formatter: Formatters.compactCurrency,
                    style: const TextStyle(
                      color: AppHeroColors.green,
                      fontSize: AppFontSizes.body,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.1,
                    ),
                    maskColor: AppHeroColors.green,
                  ),
                ),
              ),
              const AppHeroDivider(),
              Expanded(
                child: AppHeroMetric.custom(
                  label: 'YOU OWE',
                  child: AmountView(
                    toPay,
                    formatter: Formatters.compactCurrency,
                    style: const TextStyle(
                      color: AppHeroColors.red,
                      fontSize: AppFontSizes.body,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.1,
                    ),
                    maskColor: AppHeroColors.red,
                  ),
                ),
              ),
              const AppHeroDivider(),
              Expanded(
                child: AppHeroMetric(label: 'PEOPLE', value: '$peopleCount'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({required this.item});

  final LendPersonBalance item;

  @override
  Widget build(BuildContext context) {
    final isDark = _isDark(context);
    final net = item.netBalance;
    final isPositive = net > 0;
    final isNegative = net < 0;
    final color = isPositive
        ? _green(context)
        : isNegative
        ? _red(context)
        : context.textSecondary;
    final status = isPositive
        ? 'You get'
        : isNegative
        ? 'You owe'
        : 'Settled up';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push('/lend/${item.person.id}'),
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(
                  Colors.white.withValues(alpha: isDark ? 0.035 : 0),
                  context.surface,
                ),
                context.surface,
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: context.border.withValues(alpha: isDark ? 0.8 : 0.65),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.03),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              AppInitialsAvatar(name: item.person.name, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.person.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: AppFontSizes.bodyLargePlus,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.activeEntryCount == 0
                          ? 'No active entries'
                          : '${item.activeEntryCount} active ${item.activeEntryCount == 1 ? 'entry' : 'entries'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: AppFontSizes.captionPlus,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      if (net != 0)
                        Text(
                          isPositive ? '+' : '-',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w800,
                            fontSize: AppFontSizes.subhead,
                          ),
                        ),
                      AmountView(
                        net.abs(),
                        formatter: Formatters.currencyCompact,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w800,
                          fontSize: AppFontSizes.subhead,
                          letterSpacing: -0.2,
                        ),
                        maskColor: color,
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (net != 0) ...[
                        Icon(
                          isPositive ? AppIcons.download : AppIcons.upload,
                          size: 11,
                          color: color.withValues(alpha: 0.85),
                        ),
                        const SizedBox(width: 3),
                      ],
                      Text(
                        status,
                        style: TextStyle(
                          color: color.withValues(alpha: 0.85),
                          fontSize: AppFontSizes.overlinePlus,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(width: 6),
              Icon(
                AppIcons.chevronRight,
                size: 16,
                color: context.textSecondary.withValues(alpha: 0.55),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final isDark = _isDark(context);
    final purple = _purple(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            purple.withValues(alpha: isDark ? 0.10 : 0.07),
            context.surface,
          ],
        ),
        border: Border.all(
          color: context.border.withValues(alpha: isDark ? 0.8 : 0.65),
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  purple.withValues(alpha: 0.18),
                  purple.withValues(alpha: 0),
                ],
              ),
            ),
            child: Icon(icon, color: purple, size: 26),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.textSecondary,
              fontSize: AppFontSizes.body,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
