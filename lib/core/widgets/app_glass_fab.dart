import 'package:flutter/material.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/widgets/app_glass_surface.dart';

/// Circular frosted-glass FAB used for primary "add" actions.
///
/// Keeps the same light glass treatment in both themes so it matches the home
/// nav add button.
class AppGlassFab extends StatefulWidget {
  const AppGlassFab({
    super.key,
    required this.onPressed,
    this.onLongPress,
    this.tooltip,
    this.icon = AppIcons.plus,
    this.size = 56,
    this.iconSize = 28,
  });

  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final String? tooltip;
  final IconData icon;
  final double size;
  final double iconSize;

  @override
  State<AppGlassFab> createState() => _AppGlassFabState();
}

class _AppGlassFabState extends State<AppGlassFab> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final button = Semantics(
      button: true,
      enabled: enabled,
      label: widget.tooltip,
      child: GestureDetector(
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        onTap: widget.onPressed,
        onLongPress: enabled ? widget.onLongPress : null,
        child: AnimatedScale(
          scale: _pressed ? 0.94 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: AppGlassSurface(
              radius: widget.size / 2,
              forceLight: true,
              shadowBlur: 22,
              shadowOffset: const Offset(0, 10),
              child: Center(
                child: Icon(
                  widget.icon,
                  size: widget.iconSize,
                  color: const Color(
                    0xFF1E2329,
                  ).withValues(alpha: enabled ? 0.96 : 0.38),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip == null) return button;
    return Tooltip(message: widget.tooltip!, child: button);
  }
}
