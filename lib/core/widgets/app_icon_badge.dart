import 'package:flutter/material.dart';

enum AppIconBadgeStyle { softGradient, solid }

/// Centralized badge for non-category UI icons (settings rows, tiles, actions, etc.).
/// Keeps icon container look consistent across the app.
class AppIconBadge extends StatelessWidget {
  const AppIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 34,
    this.iconSize,
    this.borderRadius,
    this.style = AppIconBadgeStyle.softGradient,
    this.circular = false,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double? iconSize;
  final double? borderRadius;
  final AppIconBadgeStyle style;
  final bool circular;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? (size * 0.34);
    final resolvedIconSize = iconSize ?? (size * 0.5);

    final decoration = switch (style) {
      AppIconBadgeStyle.softGradient => BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withValues(alpha: 0.22),
              color.withValues(alpha: 0.07),
            ],
          ),
          shape: circular ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circular ? null : BorderRadius.circular(radius),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
      AppIconBadgeStyle.solid => BoxDecoration(
          color: color.withValues(alpha: 0.12),
          shape: circular ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circular ? null : BorderRadius.circular(radius),
        ),
    };

    return Container(
      width: size,
      height: size,
      decoration: decoration,
      alignment: Alignment.center,
      child: Icon(icon, size: resolvedIconSize, color: color),
    );
  }
}
