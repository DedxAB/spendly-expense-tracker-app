import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendly/core/constants/app_constants.dart';
import 'package:spendly/core/widgets/app_toast.dart';
import 'package:spendly/core/constants/app_enums.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/widgets/category_icon_badge.dart';
import 'package:spendly/core/widgets/app_editorial_hero.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/core/utils/money.dart';
import 'package:spendly/core/widgets/amount_mask.dart';
import 'package:spendly/core/widgets/app_confirm_dialog.dart';
import 'package:spendly/core/widgets/dialog_actions_row.dart';
import 'package:spendly/core/widgets/app_header.dart';
import 'package:spendly/core/widgets/app_glass_fab.dart';
import 'package:spendly/core/widgets/swipe_actions_info_button.dart';
import 'package:spendly/core/widgets/swipe_hint_coach.dart';
import 'package:spendly/features/categories/data/repositories/categories_repository_impl.dart';
import 'package:spendly/features/categories/domain/entities/category_entity.dart';
import 'package:spendly/features/categories/presentation/providers/categories_provider.dart';
import 'package:spendly/features/recurring/data/repositories/recurring_repository_impl.dart';
import 'package:spendly/features/recurring/domain/entities/recurring_rule_entity.dart';
import 'package:spendly/features/recurring/presentation/providers/recurring_provider.dart';
import 'package:uuid/uuid.dart';

const _kRecGreen = Color(0xFF38D97A);
const _kRecRed = Color(0xFFFF5C6C);
const _kRecAmber = Color(0xFFF5B83D);
const _kRecPurple = Color(0xFF8B5CF6);
const _kRecGreenTint = Color(0xFF0F2A1C);
const _kRecRedTint = Color(0xFF2A1313);
const _kRecGreenLight = Color(0xFF0E9C58);
const _kRecRedLight = Color(0xFFE03550);
const _kRecAmberLight = Color(0xFFA87409);
const _kRecPurpleLight = Color(0xFF7157D8);
const _kRecGreenTintLight = Color(0xFFE7F7EE);
const _kRecRedTintLight = Color(0xFFFDE7EA);

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _green(BuildContext context) =>
    _isDark(context) ? _kRecGreen : _kRecGreenLight;

Color _red(BuildContext context) => _isDark(context) ? _kRecRed : _kRecRedLight;

Color _amber(BuildContext context) =>
    _isDark(context) ? _kRecAmber : _kRecAmberLight;

Color _purple(BuildContext context) =>
    _isDark(context) ? _kRecPurple : _kRecPurpleLight;

Color _greenTint(BuildContext context) =>
    _isDark(context) ? _kRecGreenTint : _kRecGreenTintLight;

Color _redTint(BuildContext context) =>
    _isDark(context) ? _kRecRedTint : _kRecRedTintLight;

class RecurringPage extends ConsumerWidget {
  const RecurringPage({super.key});

  Future<void> _openAddDialog(
    BuildContext context,
    WidgetRef ref, {
    RecurringRuleEntity? existing,
  }) async {
    final titleController = TextEditingController(text: existing?.title ?? '');
    final amountController = TextEditingController(
      text: existing == null ? '' : existing.amount.toStringAsFixed(2),
    );
    final noteController = TextEditingController(text: existing?.note ?? '');

    final categories = await ref
        .read(categoriesRepositoryProvider)
        .watchByType(TransactionType.expense.value)
        .first;
    if (!context.mounted) return;

    if (categories.isEmpty) {
      showAppToast(context, 'Please create an expense category first.');
      return;
    }

    CategoryEntity selectedCategory = categories.first;
    if (existing != null) {
      final match = categories.where((c) => c.id == existing.categoryId);
      if (match.isNotEmpty) selectedCategory = match.first;
    }
    PaymentMode selectedPaymentMode = existing?.paymentMode ?? PaymentMode.upi;
    CardType selectedCardType = existing?.cardType ?? CardType.debit;
    RecurringFrequency selectedFrequency =
        existing?.frequency ?? RecurringFrequency.monthly;
    DateTime selectedStartDate = existing?.nextDueDate ?? DateTime.now();

    bool formAttempted = false;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: AppModalSizes.horizontalInset,
              vertical: AppModalSizes.verticalInset,
            ),
            title: Text(existing == null ? 'Add Recurring' : 'Edit Recurring'),
            content: SizedBox(
              width: AppModalSizes.dialogContentWidth,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _ModalFieldLabel('Title', required: true),
                    const SizedBox(height: 6),
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Netflix, Rent',
                      ),
                    ),
                    if (formAttempted && titleController.text.trim().isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Title is required',
                          style: TextStyle(
                            color: _red(context),
                            fontSize: AppFontSizes.small,
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    const _ModalFieldLabel('Amount', required: true),
                    const SizedBox(height: 6),
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        prefixText: '${AppConstants.currencySymbol} ',
                        hintText: '0.00',
                      ),
                    ),
                    if (formAttempted &&
                        (Money.tryParse(amountController.text.trim()) == null ||
                            Money.tryParse(amountController.text.trim())! <= 0))
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Amount is required',
                          style: TextStyle(
                            color: _red(context),
                            fontSize: AppFontSizes.small,
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    const _ModalFieldLabel('Category'),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<CategoryEntity>(
                      dropdownColor: context.surface,
                      initialValue: selectedCategory,
                      decoration: const InputDecoration(),
                      items: categories
                          .map(
                            (c) =>
                                DropdownMenuItem(value: c, child: Text(c.name)),
                          )
                          .toList(growable: false),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => selectedCategory = value);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const _ModalFieldLabel('Frequency'),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<RecurringFrequency>(
                      dropdownColor: context.surface,
                      initialValue: selectedFrequency,
                      decoration: const InputDecoration(),
                      items: const [
                        DropdownMenuItem(
                          value: RecurringFrequency.daily,
                          child: Text('Daily'),
                        ),
                        DropdownMenuItem(
                          value: RecurringFrequency.weekly,
                          child: Text('Weekly'),
                        ),
                        DropdownMenuItem(
                          value: RecurringFrequency.monthly,
                          child: Text('Monthly'),
                        ),
                        DropdownMenuItem(
                          value: RecurringFrequency.yearly,
                          child: Text('Yearly'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => selectedFrequency = value);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const _ModalFieldLabel('Account'),
                    const SizedBox(height: 6),
                    _PaymentModeSegment(
                      selected: selectedPaymentMode,
                      onChanged: (value) {
                        setState(() => selectedPaymentMode = value);
                      },
                    ),
                    if (selectedPaymentMode == PaymentMode.card) ...[
                      const SizedBox(height: 8),
                      _CardTypeSegment(
                        selected: selectedCardType,
                        onChanged: (value) {
                          setState(() => selectedCardType = value);
                        },
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    const _ModalFieldLabel('Note (optional)'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: noteController,
                      decoration: const InputDecoration(hintText: 'Add note'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _ModalFieldLabel(
                      existing == null ? 'Start Date' : 'Next due date',
                    ),
                    const SizedBox(height: 4),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(Formatters.date(selectedStartDate)),
                      trailing: const Icon(AppIcons.calendar),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedStartDate,
                          firstDate: DateTime(AppConstants.earliestYear),
                          lastDate: DateTime.now().add(
                            const Duration(days: 3650),
                          ),
                        );
                        if (picked != null) {
                          setState(() => selectedStartDate = picked);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              DialogActionsRow(
                cancelText: 'Cancel',
                confirmText: existing == null ? 'Save' : 'Update',
                onCancel: () => Navigator.pop(context),
                onConfirm: () async {
                  formAttempted = true;
                  setState(() {});
                  final title = titleController.text.trim();
                  final amount = Money.tryParse(amountController.text.trim());
                  if (title.isEmpty || amount == null || amount <= 0) return;

                  final now = DateTime.now();
                  final rule = RecurringRuleEntity(
                    id: existing?.id ?? const Uuid().v4(),
                    title: title,
                    type: TransactionType.expense,
                    amount: amount,
                    categoryId: selectedCategory.id,
                    paymentMode: selectedPaymentMode,
                    cardType: selectedPaymentMode == PaymentMode.card
                        ? selectedCardType
                        : null,
                    frequency: selectedFrequency,
                    note: noteController.text.trim().isEmpty
                        ? null
                        : noteController.text.trim(),
                    startDate: existing?.startDate ?? selectedStartDate,
                    nextDueDate: selectedStartDate,
                    createdAt: existing?.createdAt ?? now,
                    updatedAt: now,
                    isActive: existing?.isActive ?? true,
                    isDeleted: existing?.isDeleted ?? false,
                  );

                  await ref.read(recurringRepositoryProvider).addOrUpdate(rule);
                  await ref.read(recurringRepositoryProvider).processDueRules();
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(recurringRulesProvider);
    final categories = ref.watch(allCategoriesProvider).valueOrNull ?? const [];
    final categoryById = {for (final c in categories) c.id: c};

    return Scaffold(
      backgroundColor: context.background,
      appBar: AppHeader(
        mode: AppHeaderMode.back,
        title: 'Recurring',
        onLeadingTap: () => Navigator.of(context).maybePop(),
      ),
      floatingActionButton: AppGlassFab(
        tooltip: 'Add recurring',
        onPressed: () => _openAddDialog(context, ref),
      ),
      body: rules.when(
        data: (items) {
          final active = items.where((r) => r.isActive).toList(growable: false);
          final monthlyTotal = active.fold<double>(
            0,
            (sum, r) => sum + r.monthlyAmount,
          );
          final today = DateTime(
            DateTime.now().year,
            DateTime.now().month,
            DateTime.now().day,
          );
          final dueCount = active.where((r) {
            final due = DateTime(
              r.nextDueDate.year,
              r.nextDueDate.month,
              r.nextDueDate.day,
            );
            return !due.isAfter(today);
          }).length;

          return ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.smPlus,
              AppSpacing.xs,
              AppSpacing.smPlus,
              120 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              _RecurringHero(
                monthlyTotal: monthlyTotal,
                activeCount: active.length,
                totalCount: items.length,
                dueCount: dueCount,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Text(
                    'Rules',
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: AppFontSizes.heading,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (items.isNotEmpty)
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
                        '${items.length}',
                        style: TextStyle(
                          color: context.textSecondary,
                          fontSize: AppFontSizes.caption,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  const Spacer(),
                  const SwipeActionsInfoButton(
                    tooltip: 'Recurring swipe help',
                    title: 'Recurring actions',
                    message: 'Recurring rules can be swiped to edit or delete.',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (items.isEmpty)
                const _InlineEmpty(
                  icon: AppIcons.repeat,
                  message:
                      'No recurring expenses yet. Tap + to add your first rule.',
                )
              else
                ...items.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Dismissible(
                      key: ValueKey(item.id),
                      direction: DismissDirection.horizontal,
                      confirmDismiss: (direction) async {
                        if (direction == DismissDirection.startToEnd) {
                          await _openAddDialog(context, ref, existing: item);
                          return false;
                        }
                        final shouldDelete = await showAppDeleteConfirmDialog(
                          context,
                          title: 'Delete recurring rule?',
                          message: 'Delete "${item.title}"?',
                        );
                        return shouldDelete;
                      },
                      onDismissed: (_) async {
                        await ref
                            .read(recurringRepositoryProvider)
                            .softDelete(item.id);
                      },
                      background: Container(
                        alignment: Alignment.centerLeft,
                        color: _greenTint(context),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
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
                        color: _redTint(context),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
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
                        child: _RecurringRuleCard(
                          rule: item,
                          category: categoryById[item.categoryId],
                          onToggleActive: (value) {
                            ref
                                .read(recurringRepositoryProvider)
                                .setActive(item.id, value);
                          },
                        ),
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
    );
  }
}

class _PaymentModeSegment extends StatelessWidget {
  const _PaymentModeSegment({required this.selected, required this.onChanged});

  final PaymentMode selected;
  final ValueChanged<PaymentMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppModalSizes.dialogContentWidth,
      child: SegmentedButton<PaymentMode>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: PaymentMode.upi, label: Text('UPI')),
          ButtonSegment(value: PaymentMode.card, label: Text('Card')),
          ButtonSegment(value: PaymentMode.cash, label: Text('Cash')),
        ],
        selected: {selected},
        onSelectionChanged: (value) => onChanged(value.first),
        style: SegmentedButton.styleFrom(
          foregroundColor: context.textSecondary,
          selectedForegroundColor: Theme.of(context).colorScheme.onPrimary,
          backgroundColor: context.surface,
          selectedBackgroundColor: Theme.of(context).colorScheme.primary,
          side: BorderSide(color: context.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
        ),
      ),
    );
  }
}

class _CardTypeSegment extends StatelessWidget {
  const _CardTypeSegment({required this.selected, required this.onChanged});

  final CardType selected;
  final ValueChanged<CardType> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppModalSizes.dialogContentWidth,
      child: SegmentedButton<CardType>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: CardType.debit, label: Text('Debit')),
          ButtonSegment(value: CardType.credit, label: Text('Credit')),
        ],
        selected: {selected},
        onSelectionChanged: (value) => onChanged(value.first),
        style: SegmentedButton.styleFrom(
          foregroundColor: context.textSecondary,
          selectedForegroundColor: Theme.of(context).colorScheme.onPrimary,
          backgroundColor: context.surface,
          selectedBackgroundColor: Theme.of(context).colorScheme.primary,
          side: BorderSide(color: context.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
        ),
      ),
    );
  }
}

class _ModalFieldLabel extends StatelessWidget {
  const _ModalFieldLabel(this.label, {this.required = false});

  final String label;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            color: context.textSecondary,
            fontSize: AppFontSizes.label,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (required)
          Text(
            ' *',
            style: TextStyle(
              color: _red(context),
              fontSize: AppFontSizes.bodyLarge,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );
  }
}

class _RecurringHero extends StatelessWidget {
  const _RecurringHero({
    required this.monthlyTotal,
    required this.activeCount,
    required this.totalCount,
    required this.dueCount,
  });

  final double monthlyTotal;
  final int activeCount;
  final int totalCount;
  final int dueCount;

  @override
  Widget build(BuildContext context) {
    final dueColor = dueCount > 0 ? AppHeroColors.amber : AppHeroColors.green;
    return AppEditorialHero(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      glows: const [
        AppHeroGlow(
          color: AppHeroColors.purple,
          alpha: 0.18,
          size: 168,
          top: -56,
          right: -30,
        ),
        AppHeroGlow(
          color: AppHeroColors.green,
          alpha: 0.12,
          size: 180,
          bottom: -68,
          left: -44,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHeroEyebrow(
            label: 'RECURRING EXPENSES',
            dotColor: dueColor,
            trailing: AppHeroPill(
              label: dueCount > 0 ? '$dueCount DUE' : 'ALL CLEAR',
              color: dueColor,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Monthly commitment',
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
            child: AmountView(
              monthlyTotal,
              formatter: Formatters.currencyCompact,
              style: const TextStyle(
                color: AppHeroColors.ink,
                fontSize: AppFontSizes.hero,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.9,
                height: 1.05,
              ),
              maskColor: AppHeroColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Estimated from your active rules',
            style: TextStyle(
              color: AppHeroColors.inkSoft.withValues(alpha: 0.8),
              fontSize: AppFontSizes.captionPlus,
              fontWeight: FontWeight.w500,
            ),
          ),
          const AppHeroHairline(verticalMargin: 13),
          Row(
            children: [
              Expanded(
                child: AppHeroMetric(
                  label: 'ACTIVE',
                  value: '$activeCount / $totalCount',
                ),
              ),
              const AppHeroDivider(),
              Expanded(
                child: AppHeroMetric(
                  label: 'DUE NOW',
                  value: dueCount == 0 ? 'None' : '$dueCount',
                ),
              ),
              const AppHeroDivider(),
              Expanded(
                child: AppHeroMetric.custom(
                  label: 'PER MONTH',
                  child: AmountView(
                    monthlyTotal,
                    formatter: Formatters.compactCurrency,
                    style: const TextStyle(
                      color: AppHeroColors.ink,
                      fontSize: AppFontSizes.body,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.1,
                    ),
                    maskColor: AppHeroColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecurringRuleCard extends StatelessWidget {
  const _RecurringRuleCard({
    required this.rule,
    required this.category,
    required this.onToggleActive,
  });

  final RecurringRuleEntity rule;
  final CategoryEntity? category;
  final ValueChanged<bool> onToggleActive;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    final nextDue = DateTime(
      rule.nextDueDate.year,
      rule.nextDueDate.month,
      rule.nextDueDate.day,
    );
    final isOverdue = nextDue.isBefore(today);
    final isDue = isOverdue || nextDue == today;

    final baseIcon = category != null
        ? CategoryIconResolver.iconFor(category!)
        : AppIcons.repeat;

    final Color iconColor;
    final Color amountColor;
    if (!rule.isActive) {
      iconColor = context.textSecondary;
      amountColor = context.textSecondary;
    } else {
      iconColor = category != null
          ? CategoryIconResolver.colorFor(
              category!,
              brightness: isDark ? Brightness.dark : Brightness.light,
            )
          : AppIcons.getColorForIcon(
              baseIcon,
              type: rule.type,
              brightness: isDark ? Brightness.dark : Brightness.light,
            );
      amountColor = context.textPrimary;
    }

    final dangerColor = _red(context);
    final warnColor = _amber(context);
    final statusColor = !rule.isActive
        ? context.textSecondary
        : isOverdue
        ? dangerColor
        : isDue
        ? warnColor
        : context.textSecondary;

    final statusLabel = !rule.isActive
        ? 'Paused'
        : isOverdue
        ? 'Overdue · ${Formatters.date(rule.nextDueDate)}'
        : isDue
        ? 'Due today'
        : 'Next ${Formatters.date(rule.nextDueDate)}';

    final meta = rule.note?.isNotEmpty == true
        ? '${rule.frequency.label} · ${transactionPaymentLabel(type: rule.type, paymentMode: rule.paymentMode, cardType: rule.cardType)} · ${rule.note!.trim()}'
        : '${rule.frequency.label} · ${transactionPaymentLabel(type: rule.type, paymentMode: rule.paymentMode, cardType: rule.cardType)}';

    return Container(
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
          color: isDue && rule.isActive
              ? statusColor.withValues(alpha: isDark ? 0.45 : 0.35)
              : context.border.withValues(alpha: isDark ? 0.8 : 0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.03),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 10, 10),
        child: Column(
          children: [
            Row(
              children: [
                CategoryIconBadge(
                  icon: baseIcon,
                  color: iconColor,
                  size: 42,
                  iconSize: 19,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rule.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: amountColor,
                          fontWeight: FontWeight.w700,
                          fontSize: AppFontSizes.bodyLargePlus,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        meta,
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
                AmountView(
                  rule.amount,
                  formatter: Formatters.currencyCompact,
                  style: TextStyle(
                    color: amountColor,
                    fontSize: AppFontSizes.subhead,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                  maskColor: amountColor,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(10, 6, 2, 6),
              decoration: BoxDecoration(
                color: context.surfaceAlt.withValues(alpha: isDark ? 0.5 : 0.7),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      statusLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: AppFontSizes.captionPlus,
                        fontWeight: isDue && rule.isActive
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    rule.isActive ? 'Active' : 'Paused',
                    style: TextStyle(
                      color: context.textSecondary,
                      fontSize: AppFontSizes.captionPlus,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(
                    height: 30,
                    child: Switch(
                      value: rule.isActive,
                      onChanged: onToggleActive,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
            ),
          ],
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
