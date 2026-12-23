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
import 'package:spendly/core/widgets/app_confirm_dialog.dart';
import 'package:spendly/core/widgets/app_modal_surface.dart';
import 'package:spendly/core/widgets/app_toast.dart';
import 'package:spendly/core/widgets/app_header.dart';
import 'package:spendly/core/widgets/app_icon_button.dart';
import 'package:spendly/core/widgets/amount_mask.dart';
import 'package:spendly/core/widgets/app_bottom_nav.dart';
import 'package:spendly/core/widgets/empty_transaction_illustration.dart';
import 'package:spendly/core/widgets/transaction_row.dart';
import 'package:spendly/core/widgets/swipe_actions_info_button.dart';
import 'package:spendly/core/widgets/swipe_hint_coach.dart';
import 'package:spendly/features/categories/domain/entities/category_entity.dart';
import 'package:spendly/features/categories/presentation/providers/categories_provider.dart';
import 'package:spendly/features/transactions/domain/entities/transaction_entity.dart';
import 'package:spendly/features/transactions/presentation/pages/add_transaction_page.dart';
import 'package:spendly/features/transactions/presentation/providers/transactions_provider.dart';

const _kTxGreen = Color(0xFF38D97A);
const _kTxRed = Color(0xFFFF5C6C);
const _kTxGreenTint = Color(0xFF0F2A1C);
const _kTxRedTint = Color(0xFF2A1313);
const _kTxGreenLight = Color(0xFF0E9C58);
const _kTxRedLight = Color(0xFFE03550);
const _kTxGreenTintLight = Color(0xFFE7F7EE);
const _kTxRedTintLight = Color(0xFFFDE7EA);

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _green(BuildContext context) =>
    _isDark(context) ? _kTxGreen : _kTxGreenLight;

Color _red(BuildContext context) => _isDark(context) ? _kTxRed : _kTxRedLight;

Color _greenTint(BuildContext context) =>
    _isDark(context) ? _kTxGreenTint : _kTxGreenTintLight;

Color _redTint(BuildContext context) =>
    _isDark(context) ? _kTxRedTint : _kTxRedTintLight;

class TransactionsPage extends ConsumerStatefulWidget {
  const TransactionsPage({super.key});

  @override
  ConsumerState<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends ConsumerState<TransactionsPage> {
  late final ScrollController _scrollController;
  static const _pageSize = 30;
  int _visibleCount = _pageSize;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      _loadMore();
    }
  }

  void _loadMore() {
    setState(() {
      _visibleCount += _pageSize;
    });
  }

  void _resetPagination() {
    setState(() {
      _visibleCount = _pageSize;
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
    });
  }

  Widget _buildTransactionGroups(
    Map<String, List<TransactionEntity>> grouped,
    int totalCount,
    Map<String, CategoryEntity> categoryById,
  ) {
    final entries = grouped.entries.toList();
    int shown = 0;
    final visible = <MapEntry<String, List<TransactionEntity>>>[];
    for (final entry in entries) {
      if (shown >= _visibleCount) break;
      visible.add(entry);
      shown += entry.value.length;
    }

    final totalSpent = entries.fold<double>(
      0,
      (sum, e) =>
          sum +
          e.value.fold<double>(
            0,
            (s, t) => s + (t.type == TransactionType.expense ? t.amount : 0),
          ),
    );

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        ...visible.asMap().entries.map((group) {
          final entry = group.value;
          final firstDate = entry.value.first.date;
          final isToday = entry.key == 'Today';
          final isYesterday = entry.key == 'Yesterday';
          final badgeLabel = isToday
              ? 'TODAY'
              : isYesterday
              ? 'YESTERDAY'
              : DateFormat('d MMM yyyy').format(firstDate).toUpperCase();
          final countLabel =
              '${entry.value.length} '
              '${entry.value.length == 1 ? 'entry' : 'entries'}';
          return Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 2, right: 2),
                  child: Row(
                    children: [
                      _DayBadge(label: badgeLabel, highlighted: isToday),
                      const Spacer(),
                      if (group.key == 0) ...[
                        if (totalSpent > 0) _TotalSpend(amount: totalSpent),
                        const SizedBox(width: 2),
                        const SwipeActionsInfoButton(
                          tooltip: 'Transaction swipe help',
                          title: 'Transaction actions',
                          message:
                              'Transactions can be swiped to edit or delete.',
                        ),
                      ] else
                        Text(
                          countLabel,
                          style: TextStyle(
                            color: context.textSecondary,
                            fontSize: AppFontSizes.captionPlus,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(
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
                      color: context.border.withValues(
                        alpha: isDark ? 0.8 : 0.65,
                      ),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.28 : 0.035,
                        ),
                        blurRadius: isDark ? 26 : 22,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: entry.value.asMap().entries.map((item) {
                      final tx = item.value;
                      final isLast = item.key == entry.value.length - 1;
                      final isFirstRow = group.key == 0 && item.key == 0;
                      return Dismissible(
                        key: ValueKey(tx.id),
                        confirmDismiss: (direction) async {
                          if (direction == DismissDirection.startToEnd) {
                            await showAddExpenseSheet(context, existing: tx);
                            return false;
                          }
                          return showAppDeleteConfirmDialog(
                            context,
                            title: 'Delete transaction?',
                            message: 'This transaction will be removed.',
                          );
                        },
                        onDismissed: (_) {
                          final transactionId = tx.id;
                          ref
                              .read(transactionActionsProvider)
                              .softDelete(transactionId);
                          showAppToast(
                            context,
                            'Transaction deleted',
                            actionLabel: 'Undo',
                            onAction: () => ref
                                .read(transactionActionsProvider)
                                .restore(transactionId),
                          );
                        },
                        background: Container(
                          alignment: Alignment.centerLeft,
                          color: _greenTint(context),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(AppIcons.edit, color: _green(context)),
                              const SizedBox(width: AppSpacing.xs),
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                          ),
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
                              const SizedBox(width: AppSpacing.xs),
                              Icon(AppIcons.trash, color: _red(context)),
                            ],
                          ),
                        ),
                        child: SwipeHintCoach(
                          enabled: isFirstRow,
                          child: TransactionRow.fromEntity(
                            tx: tx,
                            categoryById: categoryById,
                            dateLabel: _timeLabel(tx),
                            isLast: isLast,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          );
        }),
        if (shown < totalCount)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _loadMore,
                icon: Icon(
                  AppIcons.chevronDown,
                  size: 16,
                  color: context.textSecondary,
                ),
                label: Text(
                  'Show ${totalCount - shown} more',
                  style: TextStyle(
                    color: context.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: context.border),
                  backgroundColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: const StadiumBorder(),
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(transactionFilterProvider);
    final transactions = ref.watch(filteredTransactionsProvider);
    final categories = ref.watch(allCategoriesProvider).valueOrNull ?? const [];
    final categoryById = {for (final c in categories) c.id: c};

    ref.listen(transactionFilterProvider, (previous, next) {
      if (previous != null && previous != next) _resetPagination();
    });

    return Scaffold(
      backgroundColor: context.background,
      appBar: AppHeader(
        mode: AppHeaderMode.calendar,
        title: 'Transactions',
        onLeadingTap: () => context.push('/calendar'),
      ),
      body: ListView(
        controller: _scrollController,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.smPlus,
          AppSpacing.smPlus,
          AppSpacing.smPlus,
          AppBottomNav.contentBottomPadding(context),
        ),
        children: [
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: _buildFilterChips(filters, categories),
            ),
          ),
          SizedBox(height: AppSpacing.smPlus),
          transactions.when(
            data: (items) {
              if (items.isEmpty) {
                final hasAdvancedFilters =
                    filters.type != null ||
                    filters.categoryId != null ||
                    filters.paymentMode != null ||
                    filters.minAmount != null ||
                    filters.maxAmount != null;
                final canWiden =
                    hasAdvancedFilters ||
                    filters.datePreset != TransactionDatePreset.allTime;
                return Padding(
                  padding: const EdgeInsets.only(top: 48),
                  child: Column(
                    children: [
                      EmptyTransactionIllustration(
                        message: hasAdvancedFilters
                            ? 'Nothing matches these filters'
                            : 'No transactions in this period',
                      ),
                      if (canWiden) ...[
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: () {
                            final controller = ref.read(
                              transactionFilterProvider.notifier,
                            );
                            if (hasAdvancedFilters) {
                              controller.setType(null);
                              controller.setCategory(null);
                              controller.applyAdvanced(
                                datePreset: filters.datePreset,
                                paymentMode: null,
                                minAmount: null,
                                maxAmount: null,
                                sortOption: filters.sortOption,
                              );
                            } else {
                              controller.clearAll();
                            }
                          },
                          child: Text(
                            hasAdvancedFilters
                                ? 'Clear filters'
                                : 'Show all time',
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }

              final grouped = _groupByDate(items);
              return _buildTransactionGroups(
                grouped,
                items.length,
                categoryById,
              );
            },
            loading: () => Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: const Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('Failed to load: $e'),
          ),
        ],
      ),
    );
  }

  static Map<String, List<TransactionEntity>> _groupByDate(
    List<TransactionEntity> items,
  ) {
    final now = DateTime.now();
    final map = <String, List<TransactionEntity>>{};
    for (final tx in items) {
      final day = DateTime(tx.date.year, tx.date.month, tx.date.day);
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      final key = day == today
          ? 'Today'
          : day == yesterday
          ? 'Yesterday'
          : DateFormat('MMMM d, yyyy').format(tx.date);
      map.putIfAbsent(key, () => []).add(tx);
    }
    return map;
  }

  List<Widget> _buildFilterChips(
    TransactionFilterState filters,
    List<CategoryEntity> categories,
  ) {
    final categoryById = {for (final c in categories) c.id: c.name};
    final categoryName = filters.categoryId != null
        ? (categoryById[filters.categoryId] ?? 'Selected')
        : null;
    final hasAmountRange =
        filters.minAmount != null || filters.maxAmount != null;
    final activeCount = [
      filters.type != null,
      filters.categoryId != null,
      filters.paymentMode != null,
      hasAmountRange,
      filters.datePreset != TransactionDatePreset.thisMonth,
    ].where((active) => active).length;

    final controller = ref.read(transactionFilterProvider.notifier);

    return [
      _buildChip(
        label: 'Filters',
        icon: AppIcons.filter,
        active: activeCount > 0,
        trailing: activeCount > 0
            ? Text(
                '$activeCount',
                style: TextStyle(
                  color: context.surface,
                  fontSize: AppFontSizes.caption,
                  fontWeight: FontWeight.w700,
                ),
              )
            : null,
        onTap: () => _openFilters(context, filters),
      ),
      _buildChip(
        label: _datePresetLabel(filters.datePreset),
        icon: AppIcons.calendar,
        active: filters.datePreset != TransactionDatePreset.thisMonth,
        onTap: () => _openFilters(context, filters, _FilterTab.date),
      ),
      if (filters.type != null)
        _buildChip(
          label: _typeLabel(filters.type!),
          active: true,
          onTap: () => _openFilters(context, filters, _FilterTab.type),
          onClear: () => controller.setType(null),
        ),
      if (filters.paymentMode != null)
        _buildChip(
          label: filters.paymentMode!.label,
          active: true,
          onTap: () => _openFilters(context, filters, _FilterTab.payment),
          onClear: () => controller.applyAdvanced(
            paymentMode: null,
            minAmount: filters.minAmount,
            maxAmount: filters.maxAmount,
            sortOption: filters.sortOption,
          ),
        ),
      if (categoryName != null)
        _buildChip(
          label: categoryName,
          active: true,
          onTap: () => _openFilters(context, filters, _FilterTab.category),
          onClear: () => controller.setCategory(null),
        ),
      if (hasAmountRange)
        _buildChip(
          label: _amountRangeLabel(filters.minAmount, filters.maxAmount),
          active: true,
          onTap: () => _openFilters(context, filters, _FilterTab.amount),
          onClear: () => controller.applyAdvanced(
            paymentMode: filters.paymentMode,
            minAmount: null,
            maxAmount: null,
            sortOption: filters.sortOption,
          ),
        ),
      if (filters.sortOption != TransactionSortOption.newestFirst)
        _buildChip(
          label: _sortLabel(filters.sortOption),
          active: false,
          onTap: () => _openFilters(context, filters, _FilterTab.sort),
        ),
    ];
  }

  Widget _buildChip({
    required String label,
    IconData? icon,
    bool active = false,
    Widget? trailing,
    VoidCallback? onTap,
    VoidCallback? onClear,
  }) {
    final foreground = active ? context.surface : context.textPrimary;
    final iconColor = active
        ? context.surface.withValues(alpha: 0.75)
        : context.textSecondary;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: Ink(
            height: 36,
            padding: EdgeInsets.only(left: 12, right: onClear == null ? 12 : 6),
            decoration: BoxDecoration(
              color: active ? context.textPrimary : context.surfaceAlt,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(
                color: active ? context.textPrimary : context.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15, color: iconColor),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: foreground,
                    fontSize: AppFontSizes.body,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    width: 16,
                    height: 16,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: foreground.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: trailing,
                  ),
                ],
                if (onClear != null) ...[
                  const SizedBox(width: 2),
                  InkWell(
                    onTap: onClear,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: Icon(
                        AppIcons.close,
                        size: 13,
                        color: foreground.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openFilters(
    BuildContext context,
    TransactionFilterState filters, [
    _FilterTab? initialTab,
  ]) async {
    final availableCategories =
        ref.read(allCategoriesProvider).valueOrNull ?? const [];
    var selectedDatePreset = filters.datePreset;
    var selectedType = filters.type;
    var selectedPaymentMode = filters.paymentMode;
    var selectedMinAmount = filters.minAmount;
    var selectedMaxAmount = filters.maxAmount;
    var selectedCategoryId = filters.categoryId;
    var selectedSortOption = filters.sortOption;
    DateTime? customFrom = filters.customFrom;
    DateTime? customTo = filters.customTo;
    final minAmountController = TextEditingController(
      text: filters.minAmount == null
          ? ''
          : _formatAmountInput(filters.minAmount!),
    );
    final maxAmountController = TextEditingController(
      text: filters.maxAmount == null
          ? ''
          : _formatAmountInput(filters.maxAmount!),
    );
    var amountRangeError = false;

    Future<DateTime?> pickDate(DateTime initialDate) {
      final isDark = _isDark(context);
      return showDatePicker(
        context: context,
        initialDate: initialDate,
        firstDate: DateTime(AppConstants.earliestYear),
        lastDate: DateTime.now().add(const Duration(days: 3650)),
        builder: (context, child) {
          final base = Theme.of(context);
          return Theme(
            data: base.copyWith(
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
    }

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        var activeTab = initialTab ?? _FilterTab.date;
        return AppModalSurface(
          child: StatefulBuilder(
            builder: (context, setState) {
              void syncAmountState() {
                selectedMinAmount = _parseAmountInput(minAmountController.text);
                selectedMaxAmount = _parseAmountInput(maxAmountController.text);
              }

              Future<void> chooseFrom() async {
                final picked =
                    await pickDate(customFrom ?? DateTime.now()) ?? customFrom;
                if (picked == null) return;
                setState(() {
                  customFrom = DateTime(picked.year, picked.month, picked.day);
                  if (customTo != null && customTo!.isBefore(customFrom!)) {
                    customTo = customFrom;
                  }
                  selectedDatePreset = TransactionDatePreset.custom;
                });
              }

              Future<void> chooseTo() async {
                final picked =
                    await pickDate(customTo ?? customFrom ?? DateTime.now()) ??
                    customTo;
                if (picked == null) return;
                setState(() {
                  customTo = DateTime(picked.year, picked.month, picked.day);
                  if (customFrom != null && customFrom!.isAfter(customTo!)) {
                    customFrom = customTo;
                  }
                  selectedDatePreset = TransactionDatePreset.custom;
                });
              }

              void resetFilters() {
                activeTab = _FilterTab.date;
                setState(() {
                  amountRangeError = false;
                  selectedDatePreset = TransactionDatePreset.allTime;
                  selectedType = null;
                  selectedPaymentMode = null;
                  selectedCategoryId = null;
                  selectedMinAmount = null;
                  selectedMaxAmount = null;
                  selectedSortOption = TransactionSortOption.newestFirst;
                  customFrom = null;
                  customTo = null;
                  minAmountController.clear();
                  maxAmountController.clear();
                });
              }

              const sidebarLabels = [
                'Date',
                'Type',
                'Payment',
                'Category',
                'Amount',
                'Sort',
              ];
              const sidebarTabs = [
                _FilterTab.date,
                _FilterTab.type,
                _FilterTab.payment,
                _FilterTab.category,
                _FilterTab.amount,
                _FilterTab.sort,
              ];

              return Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.sm,
                  MediaQuery.of(sheetContext).viewInsets.bottom + AppSpacing.sm,
                ),
                child: SizedBox(
                  height: 420,
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: AppIconButton(
                          icon: AppIcons.close,
                          tooltip: 'Close',
                          size: 38,
                          iconSize: 19,
                          onTap: () => Navigator.pop(sheetContext),
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            SizedBox(
                              width: 96,
                              child: ListView(
                                padding: EdgeInsets.zero,
                                children: List.generate(sidebarLabels.length, (
                                  index,
                                ) {
                                  final isSelected =
                                      sidebarTabs[index] == activeTab;
                                  return Padding(
                                    padding: EdgeInsets.only(
                                      bottom: AppSpacing.xxs,
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(
                                          AppRadii.md,
                                        ),
                                        onTap: () => setState(
                                          () => activeTab = sidebarTabs[index],
                                        ),
                                        child: Ink(
                                          height: 42,
                                          padding: EdgeInsets.symmetric(
                                            horizontal: AppSpacing.sm,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? context.textPrimary
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              AppRadii.md,
                                            ),
                                          ),
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              sidebarLabels[index],
                                              style: TextStyle(
                                                color: isSelected
                                                    ? context.surface
                                                    : context.textPrimary,
                                                fontSize: AppFontSizes.body,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                            SizedBox(width: AppSpacing.smPlus),
                            Container(width: 1, color: context.border),
                            SizedBox(width: AppSpacing.smPlus),
                            Expanded(
                              child: SingleChildScrollView(
                                child: _buildFilterPanel(
                                  context: context,
                                  tab: activeTab,
                                  selectedDatePreset: selectedDatePreset,
                                  customFrom: customFrom,
                                  customTo: customTo,
                                  selectedType: selectedType,
                                  selectedPaymentMode: selectedPaymentMode,
                                  selectedCategoryId: selectedCategoryId,
                                  selectedMinAmount: selectedMinAmount,
                                  selectedMaxAmount: selectedMaxAmount,
                                  selectedSortOption: selectedSortOption,
                                  availableCategories: availableCategories,
                                  minAmountController: minAmountController,
                                  maxAmountController: maxAmountController,
                                  amountRangeError: amountRangeError,
                                  onChooseFrom: chooseFrom,
                                  onChooseTo: chooseTo,
                                  onSetDatePreset: (p) {
                                    setState(() {
                                      selectedDatePreset = p;
                                      if (p != TransactionDatePreset.custom) {
                                        customFrom = null;
                                        customTo = null;
                                      }
                                    });
                                  },
                                  onSetType: (t) =>
                                      setState(() => selectedType = t),
                                  onSetPaymentMode: (p) =>
                                      setState(() => selectedPaymentMode = p),
                                  onSetCategoryId: (id) =>
                                      setState(() => selectedCategoryId = id),
                                  onSyncAmount: syncAmountState,
                                  onSetSort: (s) =>
                                      setState(() => selectedSortOption = s),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(top: AppSpacing.md),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: resetFilters,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(52),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.md,
                                    ),
                                  ),
                                ),
                                child: const Text('Reset'),
                              ),
                            ),
                            SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: FilledButton(
                                onPressed: () {
                                  syncAmountState();
                                  final hasRangeError =
                                      selectedMinAmount != null &&
                                      selectedMaxAmount != null &&
                                      selectedMinAmount! > selectedMaxAmount!;
                                  if (hasRangeError) {
                                    setState(() => amountRangeError = true);
                                    return;
                                  }
                                  setState(() => amountRangeError = false);
                                  ref
                                      .read(transactionFilterProvider.notifier)
                                      .setType(selectedType);
                                  ref
                                      .read(transactionFilterProvider.notifier)
                                      .setCategory(selectedCategoryId);
                                  ref
                                      .read(transactionFilterProvider.notifier)
                                      .applyAdvanced(
                                        datePreset: selectedDatePreset,
                                        paymentMode: selectedPaymentMode,
                                        minAmount: selectedMinAmount,
                                        maxAmount: selectedMaxAmount,
                                        sortOption: selectedSortOption,
                                        customFrom:
                                            selectedDatePreset ==
                                                TransactionDatePreset.custom
                                            ? customFrom
                                            : null,
                                        customTo:
                                            selectedDatePreset ==
                                                TransactionDatePreset.custom
                                            ? customTo
                                            : null,
                                      );
                                  Navigator.pop(sheetContext);
                                },
                                child: const Text('Apply'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );

    minAmountController.dispose();
    maxAmountController.dispose();
  }
}

enum _FilterTab { date, type, payment, category, amount, sort }

String _typeLabel(String type) {
  switch (type) {
    case 'income':
      return 'Income';
    case 'expense':
      return 'Expense';
    case 'investment':
      return 'Investment';
    default:
      return type;
  }
}

String _datePresetLabel(TransactionDatePreset preset) {
  switch (preset) {
    case TransactionDatePreset.allTime:
      return 'All time';
    case TransactionDatePreset.thisMonth:
      return 'This month';
    case TransactionDatePreset.lastMonth:
      return 'Last month';
    case TransactionDatePreset.thisYear:
      return 'This year';
    case TransactionDatePreset.custom:
      return 'Custom range';
  }
}

String _sortLabel(TransactionSortOption sortOption) {
  switch (sortOption) {
    case TransactionSortOption.newestFirst:
      return 'Newest';
    case TransactionSortOption.oldestFirst:
      return 'Oldest';
    case TransactionSortOption.highestAmount:
      return 'Highest';
    case TransactionSortOption.lowestAmount:
      return 'Lowest';
  }
}

String _amountRangeLabel(double? min, double? max) {
  if (min != null && max != null) {
    return '${_compactAmount(min)}–${_compactAmount(max)}';
  }
  if (min != null) return '≥ ${_compactAmount(min)}';
  return '≤ ${_compactAmount(max!)}';
}

String _compactAmount(double value) {
  final formatted = NumberFormat('#,##0.##', 'en_IN').format(value);
  return '${AppConstants.currencySymbol}$formatted';
}

class _DateRangeButton extends StatelessWidget {
  const _DateRangeButton({
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 38,
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.smPlus),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: selected ? context.textPrimary : context.surface,
          border: Border.all(
            color: selected ? context.textPrimary : context.border,
          ),
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? context.surface : context.textPrimary,
                  fontSize: AppFontSizes.body,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (selected)
              Icon(AppIcons.check, size: 16, color: context.surface),
          ],
        ),
      ),
    );
  }
}

String _formatAmountInput(double amount) {
  final text = amount.toStringAsFixed(2);
  return text.endsWith('.00') ? amount.toStringAsFixed(0) : text;
}

double? _parseAmountInput(String text) {
  final normalized = text.trim().replaceAll(',', '');
  if (normalized.isEmpty) return null;
  return double.tryParse(normalized);
}

String _timeLabel(TransactionEntity tx) {
  final date = tx.date;
  if (date.hour == 0 && date.minute == 0) return '';
  return DateFormat('h:mm a').format(date);
}

class _DayBadge extends StatelessWidget {
  const _DayBadge({required this.label, this.highlighted = false});

  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final fill = highlighted ? context.textPrimary : context.surfaceAlt;
    final foreground = highlighted ? context.surface : context.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: highlighted
              ? context.textPrimary
              : context.border.withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (highlighted) ...[
            Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(
                color: AppColors.homeAccentGreen,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: AppFontSizes.caption,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalSpend extends StatelessWidget {
  const _TotalSpend({required this.amount});

  final double amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'TOTAL SPEND',
          style: TextStyle(
            color: context.textSecondary,
            fontSize: AppFontSizes.overline,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(width: 6),
        AmountView(
          amount,
          style: TextStyle(
            color: context.textPrimary,
            fontSize: AppFontSizes.smallPlus,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
          maskColor: context.textPrimary,
        ),
      ],
    );
  }
}

Widget _buildFilterPanel({
  required BuildContext context,
  required _FilterTab tab,
  required TransactionDatePreset selectedDatePreset,
  required DateTime? customFrom,
  required DateTime? customTo,
  required String? selectedType,
  required PaymentMode? selectedPaymentMode,
  required String? selectedCategoryId,
  required double? selectedMinAmount,
  required double? selectedMaxAmount,
  required TransactionSortOption selectedSortOption,
  required List<CategoryEntity> availableCategories,
  required TextEditingController minAmountController,
  required TextEditingController maxAmountController,
  required bool amountRangeError,
  required VoidCallback onChooseFrom,
  required VoidCallback onChooseTo,
  required ValueChanged<TransactionDatePreset> onSetDatePreset,
  required ValueChanged<String?> onSetType,
  required ValueChanged<PaymentMode?> onSetPaymentMode,
  required ValueChanged<String?> onSetCategoryId,
  required VoidCallback onSyncAmount,
  required ValueChanged<TransactionSortOption> onSetSort,
}) {
  switch (tab) {
    case _FilterTab.date:
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...TransactionDatePreset.values.map(
            (preset) => Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.sm),
              child: _DateRangeButton(
                label: _datePresetLabel(preset),
                selected: selectedDatePreset == preset,
                onTap: () => onSetDatePreset(preset),
              ),
            ),
          ),
          if (selectedDatePreset == TransactionDatePreset.custom) ...[
            SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: _DateRangeButton(
                    label: customFrom != null
                        ? DateFormat('MMM d, yyyy').format(customFrom)
                        : 'From',
                    selected: customFrom != null,
                    onTap: onChooseFrom,
                  ),
                ),
                SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _DateRangeButton(
                    label: customTo != null
                        ? DateFormat('MMM d, yyyy').format(customTo)
                        : 'To',
                    selected: customTo != null,
                    onTap: onChooseTo,
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    case _FilterTab.type:
      return Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final t in TransactionType.values)
            _FilterSelectionChip(
              label: t.value,
              selected: selectedType == t.value,
              onTap: () => onSetType(selectedType == t.value ? null : t.value),
            ),
        ],
      );
    case _FilterTab.payment:
      return Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final m in PaymentMode.values)
            _FilterSelectionChip(
              label: m.label,
              selected: selectedPaymentMode == m,
              onTap: () =>
                  onSetPaymentMode(selectedPaymentMode == m ? null : m),
            ),
        ],
      );
    case _FilterTab.category:
      return Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final c in availableCategories)
            _FilterSelectionChip(
              label: c.name,
              selected: selectedCategoryId == c.id,
              onTap: () =>
                  onSetCategoryId(selectedCategoryId == c.id ? null : c.id),
            ),
        ],
      );
    case _FilterTab.amount:
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: minAmountController,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                  ],
                  onChanged: (_) => onSyncAmount(),
                  decoration: InputDecoration(
                    hintText: 'Min',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.sm,
                    ),
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextField(
                  controller: maxAmountController,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                  ],
                  onChanged: (_) => onSyncAmount(),
                  decoration: InputDecoration(
                    hintText: 'Max',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.sm,
                    ),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          if (amountRangeError) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Min amount cannot be greater than max.',
              style: TextStyle(
                color: _red(context),
                fontSize: AppFontSizes.small,
              ),
            ),
          ],
        ],
      );
    case _FilterTab.sort:
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final s in TransactionSortOption.values)
            Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.sm),
              child: _DateRangeButton(
                label: _sortLabel(s),
                selected: selectedSortOption == s,
                onTap: () => onSetSort(s),
              ),
            ),
        ],
      );
  }
}

class _FilterSelectionChip extends StatelessWidget {
  const _FilterSelectionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.smPlus,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: selected ? context.textPrimary : context.surface,
            border: Border.all(
              color: selected ? context.textPrimary : context.border,
            ),
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
          child: Text(
            label[0].toUpperCase() + label.substring(1),
            style: TextStyle(
              color: selected ? context.surface : context.textPrimary,
              fontSize: AppFontSizes.label,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
