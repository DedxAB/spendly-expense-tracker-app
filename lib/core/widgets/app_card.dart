import 'package:flutter/material.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';

/// Shared neutral card surface used across the app for normal cards.
///
/// Keeps the same frosted-surface look as Goals/History cards:
/// subtle top-left lift gradient, soft border, and light shadow.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.radius = 22,
    this.borderRadius,
    this.borderColor,
    this.clipBehavior = Clip.none,
    this.showShadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final BorderRadiusGeometry? borderRadius;
  final Color? borderColor;
  final Clip clipBehavior;
  final bool showShadow;

  static BoxDecoration decoration(
    BuildContext context, {
    double radius = 22,
    BorderRadiusGeometry? borderRadius,
    Color? borderColor,
    bool showShadow = true,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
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
      borderRadius: borderRadius ?? BorderRadius.circular(radius),
      border: Border.all(
        color:
            borderColor ??
            context.border.withValues(alpha: isDark ? 0.8 : 0.65),
      ),
      boxShadow: showShadow
          ? [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.03),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ]
          : const [],
    );
  }

  @override
  Widget build(BuildContext context) {
    final br = borderRadius ?? BorderRadius.circular(radius);
    return Container(
      margin: margin,
      clipBehavior: clipBehavior,
      decoration: decoration(
        context,
        radius: radius,
        borderRadius: br,
        borderColor: borderColor,
        showShadow: showShadow,
      ),
      padding: padding,
      child: child,
    );
  }
}
