import 'package:flutter/material.dart';
import 'package:spendly/core/constants/app_enums.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/theme/app_typography.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/core/widgets/amount_mask.dart';
import 'package:spendly/features/categories/domain/entities/category_entity.dart';
import 'package:spendly/features/transactions/domain/entities/transaction_entity.dart';

IconData _categoryIcon(String categoryName) {
  return AppIcons.getIconForCategory(categoryName);
}

Color _categoryIconColor(
  CategoryEntity? category,
  TransactionType type,
  Brightness brightness,
) {
  if (category != null) {
    return Formatters.parseHexColor(
      category.color,
      fallback: AppIcons.getColorForCategory(
        category.name,
        type,
        brightness,
      ),
    );
  }
  return switch (type) {
    TransactionType.income => AppColors.income,
    TransactionType.investment => const Color(0xFF8B5CF6),
    TransactionType.expense => AppColors.expense,
  };
}

String _transactionTitle(TransactionEntity tx, Map<String, CategoryEntity> categoryById) {
  return tx.note?.trim().isNotEmpty == true
      ? tx.note!.trim()
      : (categoryById[tx.categoryId]?.name ?? tx.categoryId);
}

String _transactionSubtitle(TransactionEntity tx, Map<String, CategoryEntity> categoryById) {
  return categoryById[tx.categoryId]?.name ?? tx.categoryId;
}

class TransactionRow extends StatelessWidget {
  const TransactionRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.type,
    required this.isLast,
    required this.dateLabel,
    required this.icon,
    required this.iconColor,
    this.paymentMode,
    this.cardType,
    this.compact = false,
  });

  final bool compact;

  factory TransactionRow.fromEntity({
    required TransactionEntity tx,
    required Map<String, CategoryEntity> categoryById,
    required String dateLabel,
    required bool isLast,
    Key? key,
    bool compact = false,
    Brightness brightness = Brightness.dark,
  }) {
    return TransactionRow(
      key: key,
      title: _transactionTitle(tx, categoryById),
      subtitle: _transactionSubtitle(tx, categoryById),
      amount: tx.amount,
      type: tx.type,
      isLast: isLast,
      dateLabel: dateLabel,
      icon: _categoryIcon(categoryById[tx.categoryId]?.name ?? tx.categoryId),
      iconColor: _categoryIconColor(
        categoryById[tx.categoryId],
        tx.type,
        brightness,
      ),
      paymentMode: tx.paymentMode,
      cardType: tx.cardType,
      compact: compact,
    );
  }

  final String title;
  final String subtitle;
  final double amount;
  final TransactionType type;
  final bool isLast;
  final String dateLabel;
  final IconData icon;
  final Color iconColor;
  final PaymentMode? paymentMode;
  final CardType? cardType;

  @override
  Widget build(BuildContext context) {
    final paymentLabel = paymentMode == null
        ? null
        : transactionPaymentLabel(
            type: type,
            paymentMode: paymentMode!,
            cardType: cardType,
          );
    final meta = paymentLabel == null ? subtitle : '$subtitle · $paymentLabel';
    final isNonExpense = type != TransactionType.expense;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            14,
            compact ? 8 : 11,
            14,
            compact ? 8 : 11,
          ),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: compact ? 38 : 42,
                    height: compact ? 38 : 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          iconColor.withValues(alpha: 0.24),
                          iconColor.withValues(alpha: 0.06),
                        ],
                      ),
                      border: Border.all(
                        color: iconColor.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Icon(icon, size: 19, color: iconColor),
                  ),
                  if (isNonExpense)
                    Positioned(
                      right: -1,
                      bottom: -1,
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: type == TransactionType.income
                              ? context.homeAccentGreen
                              : AppColors.homeAccentPurple,
                          shape: BoxShape.circle,
                          border: Border.all(color: context.surface, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: compact ? 13.5 : 14.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: AppFontSizes.label,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _AmountWithSign(
                    amount: amount,
                    type: type,
                    textColor: type == TransactionType.income
                        ? context.homeAccentGreen
                        : type == TransactionType.investment
                        ? AppColors.homeAccentPurple
                        : context.textPrimary,
                  ),
                  if (dateLabel.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      dateLabel,
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        if (!isLast)
          Padding(
            padding: const EdgeInsets.only(left: 68, right: 14),
            child: Container(
              height: 1,
              color: context.border.withValues(alpha: 0.45),
            ),
          ),
      ],
    );
  }
}

String amountWithSign(double amount, TransactionType type) {
  if (type == TransactionType.income) {
    return '+${Formatters.currency(amount)}';
  }
  if (type == TransactionType.investment && amount < 0) {
    return '+${Formatters.currency(amount.abs())}';
  }
  return '-${Formatters.currency(amount.abs())}';
}

class _AmountWithSign extends StatelessWidget {
  const _AmountWithSign({
    required this.amount,
    required this.type,
    required this.textColor,
  });

  final double amount;
  final TransactionType type;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final isPositive = type == TransactionType.income ||
        (type == TransactionType.investment && amount < 0);
    final sign = isPositive ? '+' : '-';
    final absAmount = amount.abs();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          sign,
          style: TextStyle(
            color: textColor,
            fontSize: AppFontSizes.subhead,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 1),
        AmountView(
          absAmount,
          style: AppTypography.amount(context, fontSize: AppFontSizes.subhead).copyWith(
            color: textColor,
          ),
          maskColor: textColor,
        ),
      ],
    );
  }
}

