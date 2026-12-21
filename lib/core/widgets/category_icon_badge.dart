import 'package:flutter/material.dart';
import 'package:spendly/core/constants/app_enums.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/utils/formatters.dart';
import 'package:spendly/features/categories/domain/entities/category_entity.dart';

/// Centralized category icon+color resolver and badge for the whole app.
///
/// Use [CategoryIconBadge.fromCategory] when you have a [CategoryEntity].
/// Use [CategoryIconBadge] directly when you already have resolved values.
/// This keeps category icon look consistent across Home/History/Analytics/Budget etc.
class CategoryIconBadge extends StatelessWidget {
  const CategoryIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 42,
    this.iconSize,
  });

  /// Resolves icon and color from a category entity (stored color is preferred,
  /// matching Home/History/Analytics behavior).
  factory CategoryIconBadge.fromCategory({
    Key? key,
    required CategoryEntity category,
    required Brightness brightness,
    double size = 42,
    double? iconSize,
  }) {
    final icon = CategoryIconResolver.iconFor(category);
    final color = CategoryIconResolver.colorFor(
      category,
      brightness: brightness,
    );
    return CategoryIconBadge(
      key: key,
      icon: icon,
      color: color,
      size: size,
      iconSize: iconSize,
    );
  }

  /// Resolves icon and color from a category name (fallback when no entity).
  factory CategoryIconBadge.fromName({
    Key? key,
    required String name,
    String? colorHex,
    TransactionType type = TransactionType.expense,
    required Brightness brightness,
    double size = 42,
    double? iconSize,
  }) {
    final icon = AppIcons.getIconForCategory(name, type);
    final color = colorHex != null && colorHex.isNotEmpty
        ? Formatters.parseHexColor(
            colorHex,
            fallback: AppIcons.getColorForCategory(name, type, brightness),
          )
        : AppIcons.getColorForCategory(name, type, brightness);
    return CategoryIconBadge(
      key: key,
      icon: icon,
      color: color,
      size: size,
      iconSize: iconSize,
    );
  }

  final IconData icon;
  final Color color;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final resolvedIconSize = iconSize ?? (size * 0.45).clamp(14.0, 22.0);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.24),
            color.withValues(alpha: 0.06),
          ],
        ),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Icon(icon, size: resolvedIconSize, color: color),
    );
  }
}

/// Central place to resolve category icon/color consistently.
class CategoryIconResolver {
  const CategoryIconResolver._();

  static IconData iconFor(CategoryEntity category) {
    return AppIcons.getIconForCategory(category.name, category.type);
  }

  static IconData iconForName(String name, [TransactionType? type]) {
    return AppIcons.getIconForCategory(name, type);
  }

  static Color colorFor(
    CategoryEntity category, {
    required Brightness brightness,
  }) {
    return Formatters.parseHexColor(
      category.color,
      fallback: AppIcons.getColorForCategory(
        category.name,
        category.type,
        brightness,
      ),
    );
  }

  static Color colorForName(
    String name, {
    String? colorHex,
    TransactionType type = TransactionType.expense,
    required Brightness brightness,
  }) {
    if (colorHex != null && colorHex.isNotEmpty) {
      return Formatters.parseHexColor(
        colorHex,
        fallback: AppIcons.getColorForCategory(name, type, brightness),
      );
    }
    return AppIcons.getColorForCategory(name, type, brightness);
  }
}
