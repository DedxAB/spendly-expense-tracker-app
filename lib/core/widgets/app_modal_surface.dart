import 'package:flutter/material.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';

class AppModalSurface extends StatelessWidget {
  const AppModalSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? Colors.black : Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.lg),
        ),
        border: Border(
          top: BorderSide(
            color: isDark
                ? const Color(0xFF2A2A2A)
                : Theme.of(context).dividerColor,
          ),
        ),
      ),
      child: child,
    );
  }
}
