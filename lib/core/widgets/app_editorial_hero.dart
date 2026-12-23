import 'package:flutter/material.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';

/// Palette shared by always-dark editorial hero cards.
///
/// Hero cards keep their dark gradient in both light and dark themes so they
/// read as premium anchor surfaces. Content on top of them should only use
/// these ink/accent colors rather than the ambient theme text colors.
class AppHeroColors {
  const AppHeroColors._();

  static const ink = Color(0xFFF5F5F5);
  static const inkSoft = Color(0xFFA8AAAD);
  static const green = Color(0xFF3DD07B);
  static const amber = Color(0xFFE8B830);
  static const red = Color(0xFFFF6B78);
  static const purple = Color(0xFF8B5CF6);
}

/// Soft radial accent glow placed behind the content of an [AppEditorialHero].
class AppHeroGlow {
  const AppHeroGlow({
    required this.color,
    this.alpha = 0.16,
    this.size = 168,
    this.top,
    this.right,
    this.bottom,
    this.left,
  });

  final Color color;
  final double alpha;
  final double size;
  final double? top;
  final double? right;
  final double? bottom;
  final double? left;
}

/// Always-dark editorial hero shell shared by Calendar, Analytics, Settings
/// and Budget.
class AppEditorialHero extends StatelessWidget {
  const AppEditorialHero({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 14),
    this.glows = defaultGlows,
    this.borderRadius = 26,
    this.onTap,
  });

  static const defaultGlows = [
    AppHeroGlow(
      color: AppHeroColors.purple,
      alpha: 0.18,
      size: 158,
      top: -54,
      right: -28,
    ),
    AppHeroGlow(
      color: AppHeroColors.green,
      alpha: 0.13,
      size: 176,
      bottom: -66,
      left: -42,
    ),
  ];

  final Widget child;
  final EdgeInsetsGeometry padding;
  final List<AppHeroGlow> glows;
  final double borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);

    final card = Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.26 : 0.12),
            blurRadius: isDark ? 26 : 20,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF0A0B0C), Color(0xFF1A1C1E)],
                  ),
                ),
              ),
            ),
            for (final glow in glows)
              Positioned(
                top: glow.top,
                right: glow.right,
                bottom: glow.bottom,
                left: glow.left,
                child: IgnorePointer(
                  child: Container(
                    width: glow.size,
                    height: glow.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          glow.color.withValues(alpha: glow.alpha),
                          glow.color.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );

    if (onTap == null) return card;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: card,
    );
  }
}

/// Small uppercase eyebrow with an optional status dot and trailing widget.
class AppHeroEyebrow extends StatelessWidget {
  const AppHeroEyebrow({
    super.key,
    required this.label,
    this.dotColor,
    this.trailing,
  });

  final String label;
  final Color? dotColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (dotColor != null) ...[
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppHeroColors.inkSoft,
              fontSize: AppFontSizes.overline,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ],
    );
  }
}

/// Label/value metric used inside an [AppEditorialHero].
class AppHeroMetric extends StatelessWidget {
  const AppHeroMetric({
    super.key,
    required this.label,
    required String this.value,
  }) : child = null;

  const AppHeroMetric.custom({
    super.key,
    required this.label,
    required Widget this.child,
  }) : value = null;

  final String label;
  final String? value;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            label,
            maxLines: 1,
            style: const TextStyle(
              color: AppHeroColors.inkSoft,
              fontSize: AppFontSizes.micro,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child:
              child ??
              Text(
                value!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppHeroColors.ink,
                  fontSize: AppFontSizes.body,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.1,
                ),
              ),
        ),
      ],
    );
  }
}

/// Vertical hairline used between [AppHeroMetric]s.
class AppHeroDivider extends StatelessWidget {
  const AppHeroDivider({super.key, this.height = 24, this.margin = 12});

  final double height;
  final double margin;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: height,
      margin: EdgeInsets.symmetric(horizontal: margin),
      color: Colors.white.withValues(alpha: 0.1),
    );
  }
}

/// Full-width hairline used to separate sections inside an [AppEditorialHero].
class AppHeroHairline extends StatelessWidget {
  const AppHeroHairline({super.key, this.verticalMargin = 12});

  final double verticalMargin;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: EdgeInsets.symmetric(vertical: verticalMargin),
      color: Colors.white.withValues(alpha: 0.08),
    );
  }
}

/// Progress bar tuned for dark hero surfaces.
class AppHeroProgressBar extends StatelessWidget {
  const AppHeroProgressBar({
    super.key,
    required this.value,
    required this.colors,
    this.height = 6,
  });

  final double value;
  final List<Color> colors;
  final double height;

  @override
  Widget build(BuildContext context) {
    final progress = value.clamp(0.0, 1.0).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: Colors.white.withValues(alpha: 0.1)),
            if (progress > 0)
              FractionallySizedBox(
                widthFactor: progress,
                alignment: Alignment.centerLeft,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: colors,
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Translucent status/delta pill for dark hero surfaces.
class AppHeroPill extends StatelessWidget {
  const AppHeroPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: AppFontSizes.overlinePlus,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact translucent action chip for dark hero headers (e.g. "EDIT").
class AppHeroActionChip extends StatelessWidget {
  const AppHeroActionChip({
    super.key,
    required this.label,
    required this.icon,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: AppHeroColors.ink),
          const SizedBox(width: 4),
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: AppHeroColors.ink,
              fontSize: AppFontSizes.micro,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: content,
      );
    }

    return Material(
      color: Colors.white.withValues(alpha: 0.08),
      shape: StadiumBorder(
        side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}
