import 'package:flutter/material.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';

/// Shared square icon button used in app chrome (headers, toolbars, etc.).
///
/// Matches the squircle motif used by [AppAvatar] so header controls and the
/// profile avatar share the same corner language.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = 44,
    this.iconSize = 19,
    this.iconColor,
    this.backgroundColor,
    this.borderColor,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  final double iconSize;
  final Color? iconColor;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(size * 0.34);
    final enabled = onTap != null;
    final button = Material(
      color: backgroundColor ?? context.surface,
      shape: RoundedSuperellipseBorder(
        borderRadius: radius,
        side: BorderSide(
          color:
              borderColor ??
              context.border.withValues(alpha: isDark ? 0.9 : 0.8),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: RoundedSuperellipseBorder(borderRadius: radius),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            size: iconSize,
            color: (iconColor ?? context.textPrimary).withValues(
              alpha: enabled ? 1 : 0.3,
            ),
          ),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
