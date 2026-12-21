import 'package:flutter/material.dart';
import 'package:spendly/core/theme/app_icons.dart';

/// Shared squircle profile avatar used across the app (home header, settings
/// hero, etc.).
///
/// Uses a superellipse ("squircle") shape for continuous-curvature corners
/// and a branded violet-to-indigo gradient fallback with a soft top-left
/// sheen so every surface renders the same identity.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    this.imageUrl,
    this.size = 48,
    this.borderColor,
    this.borderWidth = 1,
    this.shadow = false,
  });

  final String? imageUrl;
  final double size;
  final Color? borderColor;
  final double borderWidth;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();
    final hasImage = url != null && url.isNotEmpty;
    final radius = Radius.circular(size * 0.33);
    final borderRadius = BorderRadius.all(radius);
    final shape = RoundedSuperellipseBorder(borderRadius: borderRadius);

    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        shape: shape,
        shadows: shadow
            ? const [
                BoxShadow(
                  color: Color(0x4D000000),
                  blurRadius: 14,
                  offset: Offset(0, 5),
                ),
              ]
            : null,
      ),
      foregroundDecoration: borderColor == null
          ? null
          : ShapeDecoration(
              shape: RoundedSuperellipseBorder(
                borderRadius: borderRadius,
                side: BorderSide(color: borderColor!, width: borderWidth),
              ),
            ),
      clipBehavior: Clip.antiAlias,
      child: hasImage
          ? Image.network(
              url,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => _AvatarFallback(size: size),
            )
          : _AvatarFallback(size: size),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFA78BFA), Color(0xFF6D5DF6), Color(0xFF4F46E5)],
          stops: [0.0, 0.55, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.6, -0.7),
                radius: 1.1,
                colors: [
                  Colors.white.withValues(alpha: 0.28),
                  Colors.white.withValues(alpha: 0),
                ],
              ),
            ),
          ),
          Center(
            child: Icon(
              AppIcons.user,
              size: size * 0.45,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
