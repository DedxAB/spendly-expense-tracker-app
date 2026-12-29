import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:spendly/core/constants/app_constants.dart';
import 'package:spendly/core/constants/app_enums.dart';
import 'package:spendly/core/theme/app_date_picker_theme.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/widgets/category_icon_badge.dart';
import 'package:spendly/core/theme/app_typography.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/core/utils/money.dart';
import 'package:spendly/core/widgets/app_toast.dart';
import 'package:spendly/core/widgets/app_modal_surface.dart';
import 'package:spendly/core/widgets/app_icon_button.dart';
import 'package:spendly/core/widgets/amount_mask.dart';
import 'package:spendly/features/categories/domain/entities/category_entity.dart';
import 'package:spendly/features/categories/presentation/providers/categories_provider.dart';
import 'package:spendly/features/transactions/domain/entities/transaction_entity.dart';
import 'package:spendly/features/transactions/presentation/providers/transactions_provider.dart';
import 'package:uuid/uuid.dart';

Future<void> showAddExpenseSheet(
  BuildContext context, {
  TransactionEntity? existing,
  TransactionType? initialType,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (_) =>
        AddExpenseSheet(existing: existing, initialType: initialType),
  );
}

class AddTransactionPage extends StatelessWidget {
  const AddTransactionPage({super.key, this.existing, this.initialType});

  final TransactionEntity? existing;
  final TransactionType? initialType;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.background,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            const Expanded(child: SizedBox()),
            AddExpenseSheet(
              existing: existing,
              initialType: initialType,
              embedded: true,
            ),
          ],
        ),
      ),
    );
  }
}

class AddExpenseSheet extends ConsumerStatefulWidget {
  const AddExpenseSheet({
    super.key,
    this.existing,
    this.initialType,
    this.embedded = false,
  });

  final TransactionEntity? existing;
  final TransactionType? initialType;
  final bool embedded;

  @override
  ConsumerState<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends ConsumerState<AddExpenseSheet> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late TransactionType _type;
  PaymentMode _account = PaymentMode.upi;
  CardType? _cardType;
  DateTime _date = DateTime.now();
  String? _selectedCategoryId;
  bool _formAttempted = false;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _type = existing.type;
      _account = existing.paymentMode;
      _cardType = existing.cardType;
      _date = existing.date;
      _selectedCategoryId = existing.categoryId;
      _amountController.text = existing.amount.toStringAsFixed(2);
      _noteController.text = existing.note ?? '';
      _step = 1;
    } else {
      _type = widget.initialType ?? TransactionType.expense;
      _cardType = _type != TransactionType.income ? CardType.debit : null;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double? get _amount => Money.tryParse(_amountController.text.trim());

  String get _amountDisplay {
    final raw = _amountController.text;
    if (raw.isEmpty) return '0';
    final trailingDot = raw.endsWith('.');
    final value = double.tryParse(raw) ?? 0;
    final formatted = NumberFormat('#,##0.##', 'en_IN').format(value);
    return trailingDot ? '$formatted.' : formatted;
  }

  String _typeName(TransactionType type) {
    switch (type) {
      case TransactionType.expense:
        return 'expense';
      case TransactionType.income:
        return 'income';
      case TransactionType.investment:
        return 'investment';
    }
  }

  void _appendAmount(String token) {
    HapticFeedback.selectionClick();
    final text = _amountController.text;
    if (token == '.') {
      if (text.contains('.')) return;
      setState(() {
        _amountController.text = text.isEmpty ? '0.' : '$text.';
      });
      return;
    }

    var next = text;
    if (next == '0') next = '';
    if (next.contains('.')) {
      final decimals = next.split('.').last;
      if (decimals.length >= 2) return;
    }
    if (next.replaceAll('.', '').length >= 9) return;
    setState(() => _amountController.text = '$next$token');
  }

  void _backspace() {
    final text = _amountController.text;
    if (text.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _amountController.text = text.substring(0, text.length - 1);
    });
  }

  void _changeType(TransactionType value) {
    if (value == _type) return;
    HapticFeedback.selectionClick();
    setState(() {
      _type = value;
      _selectedCategoryId = null;
      _formAttempted = false;
      if (value == TransactionType.income) {
        _cardType = null;
      } else if (_account == PaymentMode.card && _cardType == null) {
        _cardType = CardType.debit;
      }
    });
  }

  void _continueToDetails() {
    final amount = _amount;
    if (amount == null || amount <= 0) return;
    HapticFeedback.selectionClick();
    // Defer the heavier details-step build so the tap feedback paints first.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _step != 0) return;
      setState(() => _step = 1);
    });
  }

  Future<void> _save(List<CategoryEntity> categories) async {
    setState(() => _formAttempted = true);
    final amount = _amount;
    if (amount == null || amount <= 0 || _selectedCategoryId == null) {
      return;
    }

    final now = DateTime.now();

    final entity = TransactionEntity(
      id: widget.existing?.id ?? const Uuid().v4(),
      type: _type,
      amount: amount,
      categoryId: _selectedCategoryId!,
      paymentMode: _account,
      cardType: _type != TransactionType.income && _account == PaymentMode.card
          ? _cardType
          : null,
      note: _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim(),
      date: _date,
      createdAt: widget.existing?.createdAt ?? now,
      updatedAt: now,
      recurringRuleId: widget.existing?.recurringRuleId,
      isRecurringInstance: widget.existing?.isRecurringInstance ?? false,
      isDeleted: false,
    );

    final transactionActions = ref.read(transactionActionsProvider);

    if (widget.existing == null) {
      await transactionActions.save(entity);
    } else {
      await transactionActions.update(entity);
    }

    HapticFeedback.selectionClick();

    if (!mounted) return;
    final navigator = Navigator.of(context);

    if (!widget.embedded) {
      navigator.pop();
    } else {
      navigator.maybePop();
    }

    showAppToast(
      context,
      widget.existing == null ? 'Transaction added' : 'Transaction updated',
      actionLabel: widget.existing == null ? 'Undo' : null,
      onAction: widget.existing == null
          ? () => transactionActions.softDelete(entity.id)
          : null,
    );
  }

  Future<void> _pickDate() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(AppConstants.earliestYear),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      builder: (context, child) {
        final base = Theme.of(context);
        return Theme(
          data: base.copyWith(
            colorScheme: isDark
                ? const ColorScheme.dark(
                    primary: Colors.white,
                    onPrimary: Colors.black,
                    surface: Color(0xFF0E0E0E),
                    onSurface: Colors.white,
                  )
                : const ColorScheme.light(
                    primary: Color(0xFF111111),
                    onPrimary: Colors.white,
                    surface: Color(0xFFFFFFFF),
                    onSurface: Color(0xFF111111),
                  ),
            dialogTheme: DialogThemeData(
              backgroundColor: isDark
                  ? const Color(0xFF0E0E0E)
                  : const Color(0xFFFFFFFF),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.lg),
              ),
            ),
            datePickerTheme: isDark
                ? AppDatePickerTheme.darkBoxy()
                : AppDatePickerTheme.lightBoxy(),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: isDark
                    ? Colors.white
                    : const Color(0xFF111111),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  String get _dateLabel {
    final now = DateTime.now();
    if (_date.year == now.year &&
        _date.month == now.month &&
        _date.day == now.day) {
      return 'Today';
    }
    return Formatters.shortDate(_date);
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoryByTypeProvider(_type.value));
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;

    return MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: const TextScaler.linear(1)),
      child: AppModalSurface(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.94,
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.mdPlus,
              AppSpacing.xs,
              AppSpacing.mdPlus,
              viewInsets + AppSpacing.sm,
            ),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: _step == 0
                    ? KeyedSubtree(
                        key: const ValueKey('amount-step'),
                        child: _buildAmountStep(context),
                      )
                    : KeyedSubtree(
                        key: const ValueKey('details-step'),
                        child: _buildDetailsStep(context, categoriesAsync),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAmountStep(BuildContext context) {
    final canContinue = (_amount ?? 0) > 0;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SheetHandle(),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.existing == null
                      ? 'New ${_typeName(_type)}'
                      : 'Edit transaction',
                  style: AppTypography.sectionTitle(context),
                ),
              ),
              AppIconButton(
                icon: AppIcons.close,
                tooltip: 'Close',
                size: 40,
                iconSize: 19,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _TypePills(selected: _type, onChanged: _changeType),
          const SizedBox(height: 30),
          Center(
            child: Column(
              children: [
                Text(
                  'AMOUNT',
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: AppFontSizes.label,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Text(
                        AppConstants.currencySymbol,
                        style: TextStyle(
                          color: context.textSecondary,
                          fontSize: AppFontSizes.displayXl,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _amountDisplay,
                          style: TextStyle(
                            color: canContinue
                                ? context.textPrimary
                                : context.textSecondary.withValues(alpha: 0.45),
                            fontSize: AppFontSizes.displayHero,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -2,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: context.surfaceAlt,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      border: Border.all(color: context.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          AppIcons.calendar,
                          size: 14,
                          color: context.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _dateLabel,
                          style: TextStyle(
                            color: context.textPrimary,
                            fontSize: AppFontSizes.body,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _AmountKeypad(onDigit: _appendAmount, onBackspace: _backspace),
          const SizedBox(height: 18),
          SizedBox(
            height: 54,
            width: double.infinity,
            child: FilledButton(
              onPressed: canContinue ? _continueToDetails : null,
              child: const Text(
                'Continue',
                style: TextStyle(
                  fontSize: AppFontSizes.subhead,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsStep(
    BuildContext context,
    AsyncValue<List<CategoryEntity>> categoriesAsync,
  ) {
    return categoriesAsync.when(
      data: (categories) {
        if (categories.isNotEmpty && _selectedCategoryId == null) {
          _selectedCategoryId = categories.first.id;
        }

        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SheetHandle(),
              const SizedBox(height: 6),
              Row(
                children: [
                  AppIconButton(
                    icon: AppIcons.arrowBack,
                    tooltip: 'Back',
                    size: 40,
                    iconSize: 18,
                    onTap: () => setState(() => _step = 0),
                  ),
                  Expanded(
                    child: Text(
                      widget.existing == null ? 'Details' : 'Edit transaction',
                      textAlign: TextAlign.center,
                      style: AppTypography.sectionTitle(context),
                    ),
                  ),
                  AppIconButton(
                    icon: AppIcons.close,
                    tooltip: 'Close',
                    size: 40,
                    iconSize: 19,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _AmountSummary(
                amount: _amount ?? 0,
                onEdit: () => setState(() => _step = 0),
              ),
              const SizedBox(height: 20),
              const _SheetLabel('CATEGORY', required: true),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: categories.length + 1,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1,
                ),
                itemBuilder: (context, index) {
                  if (index == categories.length) {
                    return _CategoryTile(
                      label: 'New',
                      icon: AppIcons.plus,
                      color: context.textSecondary,
                      selected: false,
                      onTap: () => context.push('/categories'),
                    );
                  }
                  final category = categories[index];
                  final color = CategoryIconResolver.colorFor(
                    category,
                    brightness: Theme.of(context).brightness,
                  );
                  return _CategoryTile(
                    label: category.name,
                    icon: CategoryIconResolver.iconFor(category),
                    color: color,
                    selected: _selectedCategoryId == category.id,
                    onTap: () =>
                        setState(() => _selectedCategoryId = category.id),
                  );
                },
              ),
              if (_formAttempted && _selectedCategoryId == null)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Select a category',
                    style: TextStyle(
                      color: Color(0xFFF55C5C),
                      fontSize: AppFontSizes.small,
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              const _SheetLabel('PAYMENT MODE'),
              const SizedBox(height: 10),
              _ChoiceSegment<PaymentMode>(
                items: const [
                  (PaymentMode.upi, 'UPI'),
                  (PaymentMode.card, 'Card'),
                  (PaymentMode.cash, 'Cash'),
                ],
                selected: _account,
                onChanged: (value) => setState(() {
                  _account = value;
                  if (value == PaymentMode.card &&
                      _type != TransactionType.income &&
                      _cardType == null) {
                    _cardType = CardType.debit;
                  }
                }),
              ),
              if (_type != TransactionType.income &&
                  _account == PaymentMode.card) ...[
                const SizedBox(height: 12),
                const _SheetLabel('CARD TYPE'),
                const SizedBox(height: 10),
                _ChoiceSegment<CardType>(
                  items: const [
                    (CardType.debit, 'Debit'),
                    (CardType.credit, 'Credit'),
                  ],
                  selected: _cardType ?? CardType.debit,
                  onChanged: (value) => setState(() => _cardType = value),
                ),
              ],
              const SizedBox(height: 20),
              const _SheetLabel('DATE'),
              const SizedBox(height: 10),
              _DateField(date: _date, onTap: _pickDate),
              const SizedBox(height: 16),
              const _SheetLabel('NOTE (OPTIONAL)'),
              const SizedBox(height: 10),
              _NoteField(controller: _noteController),
              const SizedBox(height: 24),
              SizedBox(
                height: 54,
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => _save(categories),
                  child: Text(
                    widget.existing == null
                        ? _saveButtonLabel(_type)
                        : _updateButtonLabel(_type),
                    style: const TextStyle(
                      fontSize: AppFontSizes.subhead,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ),
              if (widget.embedded) const SizedBox(height: 8),
            ],
          ),
        );
      },
      loading: () => const SizedBox(
        height: 180,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => SizedBox(
        height: 100,
        child: Center(child: Text('Failed to load categories: $error')),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 76,
        height: 5,
        decoration: BoxDecoration(
          color: context.textSecondary.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
      ),
    );
  }
}

class _TypePills extends StatelessWidget {
  const _TypePills({required this.selected, required this.onChanged});

  final TransactionType selected;
  final ValueChanged<TransactionType> onChanged;

  @override
  Widget build(BuildContext context) {
    final options = const [
      (
        type: TransactionType.expense,
        label: 'Expense',
        icon: AppIcons.receipt,
        tint: AppColors.expense,
      ),
      (
        type: TransactionType.income,
        label: 'Income',
        icon: AppIcons.money,
        tint: AppColors.income,
      ),
      (
        type: TransactionType.investment,
        label: 'Invest',
        icon: AppIcons.trendingUp,
        tint: AppColors.homeAccentPurple,
      ),
    ];

    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _TypePill(
              label: options[i].label,
              icon: options[i].icon,
              tint: options[i].tint,
              selected: selected == options[i].type,
              onTap: () => onChanged(options[i].type),
            ),
          ),
        ],
      ],
    );
  }
}

class _TypePill extends StatelessWidget {
  const _TypePill({
    required this.label,
    required this.icon,
    required this.tint,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color tint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 62,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? tint.withValues(alpha: 0.12) : context.surface,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(
            color: selected ? tint : context.border,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? tint : context.textSecondary,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? context.textPrimary : context.textSecondary,
                fontSize: AppFontSizes.label,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountKeypad extends StatelessWidget {
  const _AmountKeypad({required this.onDigit, required this.onBackspace});

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['.', '0', 'backspace'],
    ];

    return Column(
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          if (r > 0) const SizedBox(height: 7),
          Row(
            children: [
              for (var c = 0; c < rows[r].length; c++) ...[
                if (c > 0) const SizedBox(width: 7),
                Expanded(
                  child: rows[r][c] == 'backspace'
                      ? _KeypadKey(
                          icon: Icons.backspace_outlined,
                          label: 'Backspace',
                          onTap: onBackspace,
                        )
                      : _KeypadKey(
                          label: rows[r][c],
                          onTap: () => onDigit(rows[r][c]),
                        ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _KeypadKey extends StatelessWidget {
  const _KeypadKey({this.label, this.icon, required this.onTap});

  final String? label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label ?? 'Backspace',
      child: Material(
        color: context.surfaceAlt,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: 52,
            child: Center(
              child: icon != null
                  ? Icon(icon, size: 21, color: context.textPrimary)
                  : Text(
                      label ?? '',
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: AppFontSizes.display,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AmountSummary extends StatelessWidget {
  const _AmountSummary({required this.amount, required this.onEdit});

  final double amount;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: context.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: context.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AMOUNT',
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: AppFontSizes.caption,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: FormattedAmountText(
                    Formatters.currency(amount),
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: AppFontSizes.display,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onEdit,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Change',
              style: TextStyle(fontSize: AppFontSizes.body),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : context.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? color : context.border,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CategoryIconBadge(icon: icon, color: color, size: 36, iconSize: 19),
            const SizedBox(height: 7),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: context.textPrimary,
                fontSize: AppFontSizes.label,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.date, required this.onTap});

  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          border: Border.all(color: context.border),
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            Expanded(
              child: Text(
                MaterialLocalizations.of(context).formatMediumDate(date),
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: AppFontSizes.title,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(AppIcons.calendar, color: context.textSecondary, size: 20),
          ],
        ),
      ),
    );
  }
}

class _NoteField extends StatelessWidget {
  const _NoteField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: context.border),
      ),
      alignment: Alignment.center,
      child: TextField(
        controller: controller,
        maxLines: 1,
        style: TextStyle(
          color: context.textPrimary,
          fontSize: AppFontSizes.title,
        ),
        decoration: InputDecoration(
          filled: false,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          hintText: 'What was this for?',
          hintStyle: TextStyle(
            color: context.textSecondary,
            fontSize: AppFontSizes.title,
            fontWeight: FontWeight.w500,
          ),
          border: InputBorder.none,
          isCollapsed: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 14),
        ),
      ),
    );
  }
}

class _SheetLabel extends StatelessWidget {
  const _SheetLabel(this.text, {this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          text,
          style: TextStyle(
            color: context.textSecondary,
            fontSize: AppFontSizes.label,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (required)
          const Padding(
            padding: EdgeInsets.only(left: 4),
            child: Text(
              '*',
              style: TextStyle(
                color: Color(0xFFF55C5C),
                fontSize: AppFontSizes.bodyLarge,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

class _ChoiceSegment<T> extends StatelessWidget {
  const _ChoiceSegment({
    required this.items,
    required this.selected,
    required this.onChanged,
  });

  final List<(T, String)> items;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: context.border),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: Row(
          children: List.generate(items.length, (index) {
            final item = items[index];
            final isSelected = selected == item.$1;
            return Expanded(
              child: InkWell(
                onTap: () => onChanged(item.$1),
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: isSelected ? context.textPrimary : context.surface,
                    border: Border(
                      right: BorderSide(
                        color: index == items.length - 1
                            ? Colors.transparent
                            : context.border,
                      ),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    item.$2,
                    style: TextStyle(
                      color: isSelected ? context.surface : context.textPrimary,
                      fontSize: AppFontSizes.body,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

String _saveButtonLabel(TransactionType type) {
  switch (type) {
    case TransactionType.income:
      return 'Save income';
    case TransactionType.investment:
      return 'Save investment';
    case TransactionType.expense:
      return 'Save expense';
  }
}

String _updateButtonLabel(TransactionType type) {
  switch (type) {
    case TransactionType.income:
      return 'Update income';
    case TransactionType.investment:
      return 'Update investment';
    case TransactionType.expense:
      return 'Update expense';
  }
}

Future<void> showQuickAddSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (_) => const _QuickAddSheet(),
  );
}

class _QuickAddSheet extends StatelessWidget {
  const _QuickAddSheet();

  @override
  Widget build(BuildContext context) {
    final options = [
      (
        type: TransactionType.expense,
        label: 'Expense',
        icon: AppIcons.receipt,
        tint: AppColors.expense,
      ),
      (
        type: TransactionType.income,
        label: 'Income',
        icon: AppIcons.money,
        tint: AppColors.income,
      ),
      (
        type: TransactionType.investment,
        label: 'Investment',
        icon: AppIcons.trendingUp,
        tint: AppColors.homeAccentPurple,
      ),
    ];

    return AppModalSurface(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 76,
                height: 5,
                decoration: BoxDecoration(
                  color: context.textSecondary,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text('Add Transaction', style: AppTypography.sectionTitle(context)),
            const SizedBox(height: 14),
            for (final option in options) ...[
              _QuickAddOption(
                type: option.type,
                label: option.label,
                icon: option.icon,
                tint: option.tint,
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickAddOption extends StatelessWidget {
  const _QuickAddOption({
    required this.type,
    required this.label,
    required this.icon,
    required this.tint,
  });

  final TransactionType type;
  final String label;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Navigator.of(context).pop();
        showAddExpenseSheet(context, initialType: type);
      },
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: tint, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: context.textPrimary,
                fontSize: AppFontSizes.bodyLarge,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Icon(AppIcons.chevronRight, size: 18, color: context.textSecondary),
        ],
      ),
    );
  }
}
