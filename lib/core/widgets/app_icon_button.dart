import 'package:flutter/material.dart';
import 'package:spendly/core/widgets/app_glass_surface.dart';

/// Shared circular glass icon button used in app chrome (headers, toolbars,
/// sheets, etc.).
///
/// Matches the floating nav's glass add button: a soft radial sheen, shining
/// rim, and translucent blurred interior. The glass tone and icon adapt to
/// the active theme so the control feels native in both light and dark mode.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.size = 44,
    this.iconSize = 19,
    this.iconColor,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  final double iconSize;
  final Color? iconColor;

  static const _darkThemeIcon = Color(0xFFF7F7F8);
  static const _lightThemeIcon = Color(0xFF1E2329);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onTap != null;
    final button = SizedBox(
      width: size,
      height: size,
      child: AppGlassSurface(
        radius: size / 2,
        shadowBlur: 14,
        shadowOffset: const Offset(0, 5),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Center(
              child: Icon(
                icon,
                size: iconSize,
                color:
                    (iconColor ?? (isDark ? _darkThemeIcon : _lightThemeIcon))
                        .withValues(alpha: enabled ? 0.96 : 0.34),
              ),
            ),
          ),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
