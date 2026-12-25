import 'dart:ui' show BlurStyle, ImageFilter, MaskFilter;

import 'package:flutter/material.dart';

/// Frosted liquid-glass surface shared by floating chrome controls.
///
/// Renders a soft backdrop blur behind a translucent tinted fill, a glossy
/// top-left specular bloom, and a hairline glass edge. The tint adapts to the
/// active brightness so the glass matches its surroundings.
class AppGlassSurface extends StatelessWidget {
  const AppGlassSurface({
    super.key,
    required this.radius,
    required this.child,
    this.forceDark = false,
    this.forceLight = false,
    this.blurSigma = 7,
    this.rimWidth = 1.1,
    this.shadowBlur = 16,
    this.shadowOffset = const Offset(0, 6),
  });

  final double radius;
  final Widget child;

  /// Keep the darker glass tone even in light mode (for controls placed over
  /// an always-dark surface).
  final bool forceDark;

  /// Keep the light frosted-glass tone even in dark mode.
  final bool forceLight;
  final double blurSigma;
  final double rimWidth;
  final double shadowBlur;
  final Offset shadowOffset;

  @override
  Widget build(BuildContext context) {
    final dark =
        forceDark ||
        (!forceLight && Theme.of(context).brightness == Brightness.dark);
    final outerRadius = BorderRadius.circular(radius);
    final innerRadius = BorderRadius.circular(
      (radius - rimWidth).clamp(0.0, radius),
    );

    // Dark mode: subtle glass rim (toned down so chrome icons don't glare).
    // Light mode: frosted glass rim with a crisp white lit edge and a soft
    // cool refraction on the shadow side, like light passing through glass.
    final rimGradient = dark
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Colors.white.withValues(alpha: 0.38),
              Colors.white.withValues(alpha: 0.08),
              Colors.white.withValues(alpha: 0.22),
            ],
            stops: const [0, 0.52, 1],
          )
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Colors.white.withValues(alpha: 1.0),
              Colors.white.withValues(alpha: 0.82),
              const Color(0xFFE7EDF4).withValues(alpha: 0.55),
              Colors.white.withValues(alpha: 0.78),
              const Color(0xFFCED8E3).withValues(alpha: 0.72),
            ],
            stops: const [0.0, 0.2, 0.45, 0.72, 1.0],
          );

    // Inner bevel gives the glass thickness: bright top-left lip, faint cool
    // bottom-right refraction.
    final innerLight = dark
        ? null
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Colors.white.withValues(alpha: 0.95),
              Colors.white.withValues(alpha: 0.28),
              Colors.white.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.24, 0.55],
          );
    final innerDark = dark
        ? null
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              const Color(0xFF9AA8B7).withValues(alpha: 0.0),
              const Color(0xFF9AA8B7).withValues(alpha: 0.0),
              const Color(0xFF9AA8B7).withValues(alpha: 0.10),
            ],
            stops: const [0.0, 0.62, 1.0],
          );

    // Milky frosted fill: bright milky top-left, cooler translucent bottom-right.
    final fillColors = dark
        ? <Color>[
            const Color(0xFF3A4652).withValues(alpha: 0.46),
            const Color(0xFF0D1115).withValues(alpha: 0.62),
          ]
        : <Color>[
            Colors.white.withValues(alpha: 0.38),
            const Color(0xFFEFF4F9).withValues(alpha: 0.18),
            const Color(0xFFDCE6F0).withValues(alpha: 0.10),
          ];
    final fillStops = dark ? const [0.0, 1.0] : const [0.0, 0.55, 1.0];

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: outerRadius,
        boxShadow: dark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.40),
                  blurRadius: shadowBlur,
                  offset: shadowOffset,
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.20),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ]
            : [
                BoxShadow(
                  color: const Color(0xFF9AA8B8).withValues(alpha: 0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.70),
                  blurRadius: 0,
                  offset: const Offset(0, -0.5),
                ),
              ],
      ),
      child: CustomPaint(
        foregroundPainter: _GlassRimPainter(
          rim: rimGradient,
          innerLight: innerLight,
          innerDark: innerDark,
          rimWidth: rimWidth,
          radius: radius,
        ),
        child: Padding(
          padding: EdgeInsets.all(rimWidth),
          child: ClipRRect(
            borderRadius: innerRadius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: innerRadius,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: fillColors,
                    stops: fillStops,
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Top-left specular sheen: the main "frosted glass" highlight.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: innerRadius,
                        gradient: RadialGradient(
                          center: const Alignment(-0.62, -0.78),
                          radius: 0.95,
                          colors: [
                            Colors.white.withValues(alpha: dark ? 0.10 : 0.62),
                            Colors.white.withValues(alpha: dark ? 0.0 : 0.10),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 0.34, 0.72],
                        ),
                      ),
                    ),
                    // A faint bottom-right cool tint adds glass thickness in light mode.
                    if (!dark)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: innerRadius,
                          gradient: RadialGradient(
                            center: const Alignment(0.78, 0.85),
                            radius: 1.0,
                            colors: [
                              const Color(0xFFB8C7D8).withValues(alpha: 0.18),
                              const Color(0xFFB8C7D8).withValues(alpha: 0.0),
                            ],
                            stops: const [0.0, 0.70],
                          ),
                        ),
                      ),
                    child,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassRimPainter extends CustomPainter {
  const _GlassRimPainter({
    required this.rim,
    required this.innerLight,
    required this.innerDark,
    required this.rimWidth,
    required this.radius,
  });

  final Gradient rim;
  final Gradient? innerLight;
  final Gradient? innerDark;
  final double rimWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outer = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    canvas.save();
    canvas.clipRRect(outer);

    // Glossy bright bevel tucked inside the top-left edge.
    if (innerLight != null) {
      const inset = 0.8;
      const stroke = 1.8;
      final bevelRadius = (radius - rimWidth - inset).clamp(0.0, radius);
      final bevel = rect.deflate(rimWidth + inset);
      canvas.drawRRect(
        RRect.fromRectAndRadius(bevel, Radius.circular(bevelRadius)),
        Paint()
          ..shader = innerLight!.createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.0)
          ..isAntiAlias = true,
      );
    }

    // Soft cool shade hugging the bottom-right inner edge.
    if (innerDark != null) {
      const inset = 1.2;
      const stroke = 2.4;
      final bevelRadius = (radius - rimWidth - inset).clamp(0.0, radius);
      final bevel = rect.deflate(rimWidth + inset);
      canvas.drawRRect(
        RRect.fromRectAndRadius(bevel, Radius.circular(bevelRadius)),
        Paint()
          ..shader = innerDark!.createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6)
          ..isAntiAlias = true,
      );
    }

    canvas.restore();

    // Crisp hairline edge.
    final rimRRect = RRect.fromRectAndRadius(
      rect.deflate(rimWidth / 2),
      Radius.circular((radius - rimWidth / 2).clamp(0.0, radius)),
    );
    canvas.drawRRect(
      rimRRect,
      Paint()
        ..shader = rim.createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = rimWidth
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter oldDelegate) {
    return oldDelegate.rim != rim ||
        oldDelegate.innerLight != innerLight ||
        oldDelegate.innerDark != innerDark ||
        oldDelegate.rimWidth != rimWidth ||
        oldDelegate.radius != radius;
  }
}
