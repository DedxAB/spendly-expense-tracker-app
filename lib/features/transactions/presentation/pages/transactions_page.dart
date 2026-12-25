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
const _kTxPurple = Color(0xFFB9A2FF);
const _kTxPurpleTint = Color(0xFF211B33);
const _kTxPurpleLight = Color(0xFF7050E8);
const _kTxPurpleTintLight = Color(0xFFF0ECFF);

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _green(BuildContext context) =>
    _isDark(context) ? _kTxGreen : _kTxGreenLight;

Color _red(BuildContext context) => _isDark(context) ? _kTxRed : _kTxRedLight;

Color _purple(BuildContext context) =>
    _isDark(context) ? _kTxPurple : _kTxPurpleLight;

Color _greenTint(BuildContext context) =>
    _isDark(context) ? _kTxGreenTint : _kTxGreenTintLight;

Color _redTint(BuildContext context) =>
    _isDark(context) ? _kTxRedTint : _kTxRedTintLight;

Color _purpleTint(BuildContext context) =>
    _isDark(context) ? _kTxPurpleTint : _kTxPurpleTintLight;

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
          _buildQuickTypeFilters(filters),
          const SizedBox(height: AppSpacing.smPlus),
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

  Widget _buildQuickTypeFilters(TransactionFilterState filters) {
    final controller = ref.read(transactionFilterProvider.notifier);
    final selected = filters.type;
    final isDark = _isDark(context);
    final items =
        <
          ({
            String label,
            String? value,
            IconData icon,
            Color accent,
            Color tint,
          })
        >[
          (
            label: 'All',
            value: null,
            icon: Icons.all_inclusive_rounded,
            accent: context.textPrimary,
            tint: context.surface,
          ),
          (
            label: 'Expense',
            value: TransactionType.expense.value,
            icon: AppIcons.arrowUpRight,
            accent: _red(context),
            tint: _redTint(context),
          ),
          (
            label: 'Income',
            value: TransactionType.income.value,
            icon: AppIcons.arrowDownLeft,
            accent: _green(context),
            tint: _greenTint(context),
          ),
          (
            label: 'Investment',
            value: TransactionType.investment.value,
            icon: AppIcons.trendingUp,
            accent: _purple(context),
            tint: _purpleTint(context),
          ),
        ];

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = items[index];
          final isAll = item.value == null;
          final isSelected = selected == item.value;
          final foreground = isSelected
              ? (isAll ? context.surface : item.accent)
              : context.textPrimary;
          final iconColor = isSelected
              ? (isAll ? context.surface : item.accent)
              : context.textSecondary;
          return Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              onTap: () => controller.setType(isSelected ? null : item.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (isAll ? context.textPrimary : item.tint)
                      : context.surface,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  border: Border.all(
                    color: isSelected
                        ? (isAll
                              ? context.textPrimary
                              : item.accent.withValues(alpha: 0.55))
                        : context.border,
                  ),
                  boxShadow: isSelected && !isAll
                      ? [
                          BoxShadow(
                            color: item.accent.withValues(
                              alpha: isDark ? 0.18 : 0.12,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(item.icon, size: 15, color: iconColor),
                    const SizedBox(width: 6),
                    Text(
                      item.label,
                      style: TextStyle(
                        color: foreground,
                        fontSize: AppFontSizes.label,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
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
    var activeTab = initialTab ?? _FilterTab.date;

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
        return _FilterSheetControllerScope(
          controllers: [minAmountController, maxAmountController],
          child: AppModalSurface(
            child: StatefulBuilder(
              builder: (context, setState) {
                void syncAmountState() {
                  selectedMinAmount = _parseAmountInput(
                    minAmountController.text,
                  );
                  selectedMaxAmount = _parseAmountInput(
                    maxAmountController.text,
                  );
                }

                Future<void> chooseFrom() async {
                  final picked =
                      await pickDate(customFrom ?? DateTime.now()) ??
                      customFrom;
                  if (picked == null) return;
                  setState(() {
                    customFrom = DateTime(
                      picked.year,
                      picked.month,
                      picked.day,
                    );
                    if (customTo != null && customTo!.isBefore(customFrom!)) {
                      customTo = customFrom;
                    }
                    selectedDatePreset = TransactionDatePreset.custom;
                  });
                }

                Future<void> chooseTo() async {
                  final picked =
                      await pickDate(
                        customFrom ?? customTo ?? DateTime.now(),
                      ) ??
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
                    selectedDatePreset = TransactionDatePreset.thisMonth;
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

                final tabs = [
                  (
                    tab: _FilterTab.date,
                    label: 'Date',
                    icon: AppIcons.calendar,
                    active:
                        selectedDatePreset != TransactionDatePreset.thisMonth,
                  ),
                  (
                    tab: _FilterTab.payment,
                    label: 'Payment',
                    icon: AppIcons.creditCard,
                    active: selectedPaymentMode != null,
                  ),
                  (
                    tab: _FilterTab.category,
                    label: 'Category',
                    icon: AppIcons.categories,
                    active: selectedCategoryId != null,
                  ),
                  (
                    tab: _FilterTab.amount,
                    label: 'Amount',
                    icon: AppIcons.banknote,
                    active:
                        selectedMinAmount != null || selectedMaxAmount != null,
                  ),
                  (
                    tab: _FilterTab.sort,
                    label: 'Sort',
                    icon: AppIcons.sort,
                    active:
                        selectedSortOption != TransactionSortOption.newestFirst,
                  ),
                ];
                final activeCount = tabs.where((t) => t.active).length;
                final media = MediaQuery.of(sheetContext);
                final availableHeight =
                    media.size.height - media.viewInsets.bottom;
                final maxSheetHeight = availableHeight * 0.86;

                return Padding(
                  padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: maxSheetHeight > 320 ? maxSheetHeight : 320,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 10, 12, 0),
                          child: Column(
                            children: [
                              Container(
                                width: 38,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: context.border,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Filters',
                                          style: TextStyle(
                                            color: context.textPrimary,
                                            fontSize: AppFontSizes.headingPlus,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.3,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          activeCount == 0
                                              ? 'Refine your transaction history'
                                              : '$activeCount active filter${activeCount == 1 ? '' : 's'}',
                                          style: TextStyle(
                                            color: context.textSecondary,
                                            fontSize: AppFontSizes.captionPlus,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  AppIconButton(
                                    icon: AppIcons.close,
                                    tooltip: 'Close',
                                    size: 38,
                                    iconSize: 19,
                                    onTap: () => Navigator.pop(sheetContext),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 38,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: tabs.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final spec = tabs[index];
                              final isSelected = spec.tab == activeTab;
                              return Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                  onTap: () =>
                                      setState(() => activeTab = spec.tab),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? context.textPrimary
                                          : context.surfaceAlt,
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.pill,
                                      ),
                                      border: Border.all(
                                        color: isSelected
                                            ? context.textPrimary
                                            : context.border,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          spec.icon,
                                          size: 14,
                                          color: isSelected
                                              ? context.surface.withValues(
                                                  alpha: 0.85,
                                                )
                                              : context.textSecondary,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          spec.label,
                                          style: TextStyle(
                                            color: isSelected
                                                ? context.surface
                                                : context.textPrimary,
                                            fontSize: AppFontSizes.label,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        if (spec.active) ...[
                                          const SizedBox(width: 5),
                                          Container(
                                            width: 5,
                                            height: 5,
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? context.surface
                                                  : _green(context),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                            child: _buildFilterPanel(
                              context: context,
                              tab: activeTab,
                              selectedDatePreset: selectedDatePreset,
                              customFrom: customFrom,
                              customTo: customTo,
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
                              onSetPaymentMode: (p) =>
                                  setState(() => selectedPaymentMode = p),
                              onSetCategoryId: (id) =>
                                  setState(() => selectedCategoryId = id),
                              onSyncAmount: () => setState(syncAmountState),
                              onApplyAmountPreset: (min, max) {
                                setState(() {
                                  amountRangeError = false;
                                  selectedMinAmount = min;
                                  selectedMaxAmount = max;
                                  minAmountController.text = min == null
                                      ? ''
                                      : _formatAmountInput(min);
                                  maxAmountController.text = max == null
                                      ? ''
                                      : _formatAmountInput(max);
                                });
                              },
                              onSetSort: (s) =>
                                  setState(() => selectedSortOption = s),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(color: context.border),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: resetFilters,
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(50),
                                    foregroundColor: context.textPrimary,
                                    side: BorderSide(color: context.border),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.md,
                                      ),
                                    ),
                                  ),
                                  child: const Text('Reset'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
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
                                        .read(
                                          transactionFilterProvider.notifier,
                                        )
                                        .setCategory(selectedCategoryId);
                                    ref
                                        .read(
                                          transactionFilterProvider.notifier,
                                        )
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
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size.fromHeight(50),
                                    backgroundColor: context.textPrimary,
                                    foregroundColor: context.surface,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.md,
                                      ),
                                    ),
                                  ),
                                  child: const Text('Apply filters'),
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
          ),
        );
      },
    );
  }
}

class _FilterSheetControllerScope extends StatefulWidget {
  const _FilterSheetControllerScope({
    required this.controllers,
    required this.child,
  });

  final List<TextEditingController> controllers;
  final Widget child;

  @override
  State<_FilterSheetControllerScope> createState() =>
      _FilterSheetControllerScopeState();
}

class _FilterSheetControllerScopeState
    extends State<_FilterSheetControllerScope> {
  @override
  void dispose() {
    for (final controller in widget.controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

enum _FilterTab { date, payment, category, amount, sort }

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
    return '${_compactAmount(min)} - ${_compactAmount(max)}';
  }
  if (min != null) return 'From ${_compactAmount(min)}';
  return 'Up to ${_compactAmount(max!)}';
}

String _compactAmount(double value) {
  final formatted = NumberFormat('#,##0.##', 'en_IN').format(value);
  return '${AppConstants.currencySymbol}$formatted';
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
  required ValueChanged<PaymentMode?> onSetPaymentMode,
  required ValueChanged<String?> onSetCategoryId,
  required VoidCallback onSyncAmount,
  required void Function(double? min, double? max) onApplyAmountPreset,
  required ValueChanged<TransactionSortOption> onSetSort,
}) {
  switch (tab) {
    case _FilterTab.date:
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FilterPanelHeading(
            title: 'Date range',
            subtitle: 'Pick a preset or set your own window.',
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final preset in TransactionDatePreset.values)
                    SizedBox(
                      width: tileWidth,
                      child: _FilterOptionTile(
                        label: _datePresetLabel(preset),
                        selected: selectedDatePreset == preset,
                        icon: preset == TransactionDatePreset.custom
                            ? AppIcons.calendar
                            : null,
                        onTap: () => onSetDatePreset(preset),
                      ),
                    ),
                ],
              );
            },
          ),
          if (selectedDatePreset == TransactionDatePreset.custom) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _FilterOptionTile(
                    label: customFrom != null
                        ? DateFormat('MMM d, yyyy').format(customFrom)
                        : 'From date',
                    selected: customFrom != null,
                    icon: AppIcons.calendar,
                    onTap: onChooseFrom,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _FilterOptionTile(
                    label: customTo != null
                        ? DateFormat('MMM d, yyyy').format(customTo)
                        : 'To date',
                    selected: customTo != null,
                    icon: AppIcons.calendar,
                    onTap: onChooseTo,
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    case _FilterTab.payment:
      final options = <({PaymentMode? mode, String label, IconData icon})>[
        (mode: null, label: 'All methods', icon: AppIcons.categories),
        (mode: PaymentMode.upi, label: 'UPI', icon: AppIcons.smartphone),
        (mode: PaymentMode.card, label: 'Card', icon: AppIcons.creditCard),
        (mode: PaymentMode.cash, label: 'Cash', icon: AppIcons.banknote),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FilterPanelHeading(
            title: 'Payment method',
            subtitle: 'Show transactions from a specific payment mode.',
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final option in options)
                    SizedBox(
                      width: tileWidth,
                      child: _FilterOptionTile(
                        label: option.label,
                        icon: option.icon,
                        selected: selectedPaymentMode == option.mode,
                        onTap: () => onSetPaymentMode(
                          option.mode == selectedPaymentMode
                              ? null
                              : option.mode,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      );
    case _FilterTab.category:
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FilterPanelHeading(
            title: 'Category',
            subtitle: 'Narrow the list down to a single category.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _FilterSelectionChip(
                label: 'All categories',
                selected: selectedCategoryId == null,
                onTap: () => onSetCategoryId(null),
              ),
              for (final category in availableCategories)
                _FilterSelectionChip(
                  label: category.name,
                  selected: selectedCategoryId == category.id,
                  onTap: () => onSetCategoryId(
                    selectedCategoryId == category.id ? null : category.id,
                  ),
                ),
            ],
          ),
        ],
      );
    case _FilterTab.amount:
      final presets = <({String label, double? min, double? max})>[
        (label: 'Under ${_compactAmount(500)}', min: null, max: 500),
        (
          label: '${_compactAmount(500)} - ${_compactAmount(2000)}',
          min: 500,
          max: 2000,
        ),
        (
          label: '${_compactAmount(2000)} - ${_compactAmount(5000)}',
          min: 2000,
          max: 5000,
        ),
        (label: '${_compactAmount(5000)}+', min: 5000, max: null),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FilterPanelHeading(
            title: 'Amount range',
            subtitle: 'Set a minimum, maximum, or use a quick range.',
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _AmountInputField(
                  controller: minAmountController,
                  label: 'Minimum',
                  hint: '0',
                  onChanged: onSyncAmount,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _AmountInputField(
                  controller: maxAmountController,
                  label: 'Maximum',
                  hint: 'Any',
                  onChanged: onSyncAmount,
                ),
              ),
            ],
          ),
          if (amountRangeError) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(AppIcons.close, size: 13, color: _red(context)),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    'Min amount cannot be greater than max.',
                    style: TextStyle(
                      color: _red(context),
                      fontSize: AppFontSizes.small,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'Quick ranges',
            style: TextStyle(
              color: context.textSecondary,
              fontSize: AppFontSizes.captionPlus,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in presets)
                _FilterSelectionChip(
                  label: preset.label,
                  selected:
                      selectedMinAmount == preset.min &&
                      selectedMaxAmount == preset.max,
                  onTap: () => onApplyAmountPreset(preset.min, preset.max),
                ),
            ],
          ),
        ],
      );
    case _FilterTab.sort:
      final options = <({TransactionSortOption option, String label})>[
        (option: TransactionSortOption.newestFirst, label: 'Newest first'),
        (option: TransactionSortOption.oldestFirst, label: 'Oldest first'),
        (option: TransactionSortOption.highestAmount, label: 'Highest amount'),
        (option: TransactionSortOption.lowestAmount, label: 'Lowest amount'),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FilterPanelHeading(
            title: 'Sort order',
            subtitle: 'Choose how transactions are ordered in the list.',
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final item in options)
                    SizedBox(
                      width: tileWidth,
                      child: _FilterOptionTile(
                        label: item.label,
                        selected: selectedSortOption == item.option,
                        onTap: () => onSetSort(item.option),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      );
  }
}

class _FilterPanelHeading extends StatelessWidget {
  const _FilterPanelHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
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
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: TextStyle(
            color: context.textSecondary,
            fontSize: AppFontSizes.captionPlus,
            fontWeight: FontWeight.w500,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _FilterOptionTile extends StatelessWidget {
  const _FilterOptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? context.textPrimary : context.surfaceAlt,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? context.textPrimary : context.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 46,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 15,
                    color: selected
                        ? context.surface.withValues(alpha: 0.85)
                        : context.textSecondary,
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? context.surface : context.textPrimary,
                      fontSize: AppFontSizes.body,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (selected) ...[
                  const SizedBox(width: 6),
                  Icon(AppIcons.check, size: 15, color: context.surface),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AmountInputField extends StatelessWidget {
  const _AmountInputField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: context.textSecondary,
            fontSize: AppFontSizes.captionPlus,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
          ],
          onChanged: (_) => onChanged(),
          style: TextStyle(
            color: context.textPrimary,
            fontSize: AppFontSizes.bodyLarge,
            fontWeight: FontWeight.w700,
          ),
          decoration: InputDecoration(
            prefixText: '${AppConstants.currencySymbol} ',
            prefixStyle: TextStyle(
              color: context.textSecondary,
              fontSize: AppFontSizes.bodyLarge,
              fontWeight: FontWeight.w700,
            ),
            hintText: hint,
            hintStyle: TextStyle(
              color: context.textSecondary.withValues(alpha: 0.6),
              fontSize: AppFontSizes.bodyLarge,
              fontWeight: FontWeight.w600,
            ),
            filled: true,
            fillColor: context.surfaceAlt,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            isDense: true,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: context.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: context.textPrimary, width: 1.4),
            ),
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
      color: selected ? context.textPrimary : context.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? context.textPrimary : context.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: selected ? context.surface : context.textPrimary,
                  fontSize: AppFontSizes.label,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 5),
                Icon(AppIcons.check, size: 13, color: context.surface),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
