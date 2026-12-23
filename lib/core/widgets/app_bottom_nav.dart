import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_typography.dart';
import 'package:spendly/core/widgets/app_glass_fab.dart';

/// Destination shown in the [AppBottomNav] bar.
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
/// A rounded dark-glass pill holds the destinations, and an optional circular
/// add button sits beside it. The glass uses a soft blur over the content
/// behind it, a translucent gradient fill, and a hairline highlight rim.
class AppBottomNav extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasAdd = onAdd != null;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: _bottomGap),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _horizontalInset),
        child: Row(
          children: [
            Expanded(
              child: _GlassBar(
                isDark: isDark,
                child: Row(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Expanded(
                        child: _NavTile(
                          item: items[i],
                          selected: i == currentIndex,
                          onTap: () {
                            if (i == currentIndex) return;
                            HapticFeedback.selectionClick();
                            onTap(i);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (hasAdd) ...[
              const SizedBox(width: 10),
              AppGlassFab(
                size: _addSize,
                iconSize: 26,
                tooltip: addTooltip,
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onAdd!();
                },
                onLongPress: onAddLongPress == null
                    ? null
                    : () {
                        HapticFeedback.mediumImpact();
                        onAddLongPress!();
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
  const _NavTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final AppBottomNavItem item;
  final bool selected;
  final VoidCallback onTap;

  static const _ink = Color(0xFFF5F5F5);

  @override
  Widget build(BuildContext context) {
    final active = selected;
    final activeColor = item.activeColor ?? _ink;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: active
                  ? [
                      Colors.white.withValues(alpha: 0.17),
                      Colors.white.withValues(alpha: 0.07),
                    ]
                  : const [Colors.transparent, Colors.transparent],
            ),
            border: Border.all(
              color: active
                  ? Colors.white.withValues(alpha: 0.16)
                  : Colors.transparent,
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : const [],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: active ? 1.0 : 0.96,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                child: Icon(
                  item.icon,
                  size: 19,
                  color: active ? activeColor : _ink.withValues(alpha: 0.55),
                ),
              ),
              const SizedBox(height: 2),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                style: TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: AppFontSizes.overline,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  letterSpacing: 0.1,
                  color: active ? _ink : _ink.withValues(alpha: 0.58),
                ),
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
