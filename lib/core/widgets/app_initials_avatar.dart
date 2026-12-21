import 'package:flutter/material.dart';

/// Centralized initials avatar for people/entities (e.g. lend persons).
/// Uses the same soft badge styling language as app icon badges.
class AppInitialsAvatar extends StatelessWidget {
  const AppInitialsAvatar({
    super.key,
    required this.name,
    this.size = 44,
    this.color,
  });

  final String name;
  final double size;
  final Color? color;

  static const List<Color> _palette = [
    Color(0xFF8B5CF6),
    Color(0xFF38D97A),
    Color(0xFFF5B83D),
    Color(0xFFFF5C6C),
    Color(0xFFF59E0B),
    Color(0xFF3D8BC4),
  ];

  static String initialsFor(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      final word = parts.first;
      return word.length >= 2
          ? word.substring(0, 2).toUpperCase()
          : word.toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static Color colorFor(String name) {
    var hash = 0;
    for (final unit in name.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return _palette[hash % _palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final accent = color ?? colorFor(name);
    final radius = size * 0.34;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.22),
            accent.withValues(alpha: 0.07),
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Text(
        initialsFor(name),
        style: TextStyle(
          color: accent,
          fontSize: (size * 0.32).clamp(10.0, 14.0),
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
