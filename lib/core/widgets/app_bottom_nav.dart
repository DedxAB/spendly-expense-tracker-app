import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_typography.dart';
import 'package:spendly/core/widgets/app_glass_fab.dart';

class AppBottomNavItem {
  const AppBottomNavItem({
    required this.icon,
    required this.label,
    this.activeColor,
  });

  final IconData icon;
  final String label;
  final Color? activeColor;
}

/// Floating glass bottom navigation bar shared across the app shell.
///
/// Supports tap and horizontal drag/scrub: the active pill slides with spring
/// physics on tap, and can be scrubbed continuously under the finger.
class AppBottomNav extends StatefulWidget {
  const AppBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.onAdd,
    this.onAddLongPress,
    this.addTooltip = 'Add transaction',
  });

  final List<AppBottomNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// Primary add action rendered as the circular button beside the pill.
  final VoidCallback? onAdd;

  /// Optional long-press action for the add button.
  final VoidCallback? onAddLongPress;

  /// Accessibility label for the add button.
  final String addTooltip;

  static const double barHeight = 58;
  static const double _addSize = 52;
  static const double _horizontalInset = 12;
  static const double _bottomGap = 10;

  /// Bottom padding a scrollable shell page needs so its last item can clear
  /// the floating bar, including the system gesture inset.
  static double contentBottomPadding(BuildContext context) =>
      MediaQuery.viewPaddingOf(context).bottom + barHeight + 36;

  @override
  State<AppBottomNav> createState() => _AppBottomNavState();
}

class _AppBottomNavState extends State<AppBottomNav>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late double _target;
  bool _dragging = false;
  int _lastHapticSlot = 0;

  static const _spring = SpringDescription(
    mass: 1.0,
    stiffness: 420,
    damping: 32,
  );

  @override
  void initState() {
    super.initState();
    _target = widget.currentIndex.toDouble();
    _lastHapticSlot = widget.currentIndex;
    _controller = AnimationController.unbounded(vsync: this, value: _target);
  }

  @override
  void didUpdateWidget(covariant AppBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_dragging) return;
    if (widget.currentIndex != oldWidget.currentIndex) {
      _animateTo(widget.currentIndex.toDouble());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _maxIndex => (widget.items.length - 1).toDouble();

  void _animateTo(double target, {double velocity = 0}) {
    final clamped = target.clamp(0.0, _maxIndex);
    _target = clamped;
    final simulation = SpringSimulation(
      _spring,
      _controller.value,
      clamped,
      velocity,
      snapToEnd: true,
      tolerance: const Tolerance(distance: 0.01, velocity: 0.01),
    );
    _controller.animateWith(simulation);
  }

  double _dxToPosition(double dx, double itemWidth) {
    final raw = dx / itemWidth - 0.5;
    if (raw < 0) {
      // Rubber-band resistance on the left edge.
      return raw * 0.28;
    }
    if (raw > _maxIndex) {
      final over = raw - _maxIndex;
      return _maxIndex + over * 0.28;
    }
    return raw;
  }

  int _nearestSlot(double position) =>
      position.round().clamp(0, _maxIndex.toInt());

  void _handleTap(double dx, double itemWidth) {
    final index = (dx / itemWidth).floor().clamp(0, widget.items.length - 1);
    if (index == widget.currentIndex) return;
    HapticFeedback.selectionClick();
    _lastHapticSlot = index;
    _animateTo(index.toDouble());
    widget.onTap(index);
  }

  void _handleDragStart(double dx, double itemWidth) {
    _dragging = true;
    _controller.stop();
    _lastHapticSlot = widget.currentIndex;
    final pos = _dxToPosition(dx, itemWidth);
    _controller.value = pos;
    _maybeHaptic(pos);
  }

  void _handleDragUpdate(double dx, double itemWidth) {
    if (!_dragging) return;
    final pos = _dxToPosition(dx, itemWidth);
    _controller.value = pos;
    _maybeHaptic(pos);
  }

  void _handleDragEnd(DragEndDetails details, double itemWidth) {
    if (!_dragging) return;
    _dragging = false;
    final velocitySlotsPerSecond =
        details.velocity.pixelsPerSecond.dx / itemWidth;
    final current = _controller.value;
    int target = _nearestSlot(current);

    // Fling: if velocity is strong enough, bias toward that direction.
    if (velocitySlotsPerSecond.abs() > 2.2) {
      target = (current + (velocitySlotsPerSecond > 0 ? 0.55 : -0.55))
          .round()
          .clamp(0, _maxIndex.toInt());
    } else {
      // Nudge by velocity for a more natural feel.
      final projected = current + velocitySlotsPerSecond * 0.12;
      target = _nearestSlot(projected);
    }

    if (target != _lastHapticSlot) {
      HapticFeedback.selectionClick();
      _lastHapticSlot = target;
    }

    _animateTo(target.toDouble(), velocity: velocitySlotsPerSecond);
    if (target != widget.currentIndex) {
      widget.onTap(target);
    }
  }

  void _handleDragCancel() {
    if (!_dragging) return;
    _dragging = false;
    _animateTo(widget.currentIndex.toDouble());
  }

  void _maybeHaptic(double position) {
    final slot = _nearestSlot(position.clamp(0.0, _maxIndex));
    if (slot != _lastHapticSlot) {
      _lastHapticSlot = slot;
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasAdd = widget.onAdd != null;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: AppBottomNav._bottomGap),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppBottomNav._horizontalInset,
        ),
        child: Row(
          children: [
            Expanded(
              child: _GlassBar(
                isDark: isDark,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final count = widget.items.length;
                    final itemWidth = constraints.maxWidth / count;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (details) =>
                          _handleTap(details.localPosition.dx, itemWidth),
                      onHorizontalDragStart: (details) =>
                          _handleDragStart(details.localPosition.dx, itemWidth),
                      onHorizontalDragUpdate: (details) => _handleDragUpdate(
                        details.localPosition.dx,
                        itemWidth,
                      ),
                      onHorizontalDragEnd: (details) =>
                          _handleDragEnd(details, itemWidth),
                      onHorizontalDragCancel: _handleDragCancel,
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          final pos = _controller.value;
                          final clampedPos = pos.clamp(0.0, _maxIndex);
                          final left = clampedPos * itemWidth;
                          final overdrag = (pos - clampedPos).abs().clamp(
                            0.0,
                            1.0,
                          );
                          final scale = _dragging
                              ? (1.0 + (0.05 * (1 - overdrag)))
                              : 1.0;

                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                left: left,
                                top: 0,
                                bottom: 0,
                                width: itemWidth,
                                child: Transform.scale(
                                  scale: scale,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.pill,
                                      ),
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.white.withValues(alpha: 0.17),
                                          Colors.white.withValues(alpha: 0.07),
                                        ],
                                      ),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.16,
                                        ),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.22,
                                          ),
                                          blurRadius: 10,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  for (var i = 0; i < count; i++)
                                    Expanded(
                                      child: _NavTile(
                                        item: widget.items[i],
                                        // Selection proximity: 1.0 at active slot, 0.0 far.
                                        selectness: (1.0 - (pos - i).abs())
                                            .clamp(0.0, 1.0),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
            if (hasAdd) ...[
              const SizedBox(width: 10),
              AppGlassFab(
                size: AppBottomNav._addSize,
                iconSize: 26,
                tooltip: widget.addTooltip,
                onPressed: () {
                  HapticFeedback.selectionClick();
                  widget.onAdd!();
                },
                onLongPress: widget.onAddLongPress == null
                    ? null
                    : () {
                        HapticFeedback.mediumImpact();
                        widget.onAddLongPress!();
                      },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GlassBar extends StatelessWidget {
  const _GlassBar({required this.isDark, required this.child});

  final bool isDark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppBottomNav.barHeight / 2);
    final topColor = isDark
        ? const Color(0xFF23262A).withValues(alpha: 0.64)
        : const Color(0xFF1E2125).withValues(alpha: 0.80);
    final bottomColor = isDark
        ? const Color(0xFF0B0C0E).withValues(alpha: 0.74)
        : const Color(0xFF0B0C0E).withValues(alpha: 0.88);

    return Container(
      height: AppBottomNav.barHeight,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.18),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [topColor, bottomColor],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.16),
              ),
            ),
            child: Padding(padding: const EdgeInsets.all(3), child: child),
          ),
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({required this.item, required this.selectness});

  final AppBottomNavItem item;
  final double selectness; // 0.0..1.0

  static const _ink = Color(0xFFF5F5F5);

  @override
  Widget build(BuildContext context) {
    final activeColor = item.activeColor ?? _ink;
    final t = selectness.clamp(0.0, 1.0);
    final iconColor = Color.lerp(_ink.withValues(alpha: 0.55), activeColor, t)!;
    final labelColor = Color.lerp(_ink.withValues(alpha: 0.58), _ink, t)!;
    final fontWeight = t > 0.5 ? FontWeight.w700 : FontWeight.w500;
    final scale = 0.94 + (0.06 * t);

    return Semantics(
      button: true,
      selected: t > 0.5,
      label: item.label,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.scale(
              scale: scale,
              child: Icon(item.icon, size: 19, color: iconColor),
            ),
            const SizedBox(height: 2),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTypography.bodyFamily,
                fontSize: AppFontSizes.overline,
                fontWeight: fontWeight,
                letterSpacing: 0.1,
                color: labelColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
