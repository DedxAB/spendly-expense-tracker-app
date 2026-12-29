import 'package:flutter/material.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';

/// Standard Spendly dialog shell.
///
/// Use this instead of raw [AlertDialog] so shape, surface tint, and
/// spacing stay consistent across the app.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    this.title,
    required this.content,
    this.actions,
    this.contentWidth = AppModalSizes.dialogContentWidth,
    this.insetPadding = const EdgeInsets.symmetric(
      horizontal: AppModalSizes.horizontalInset,
      vertical: AppModalSizes.verticalInset,
    ),
    this.scrollable = false,
  });

  final Widget? title;
  final Widget content;
  final List<Widget>? actions;
  final double? contentWidth;
  final EdgeInsets insetPadding;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dialogTheme = theme.dialogTheme;
    return AlertDialog(
      scrollable: scrollable,
      insetPadding: insetPadding,
      shape:
          dialogTheme.shape ??
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
      backgroundColor: dialogTheme.backgroundColor ?? theme.colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      titlePadding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      contentPadding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        0,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        0,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      title: title == null
          ? null
          : DefaultTextStyle.merge(
              style: theme.textTheme.titleLarge,
              child: title!,
            ),
      content: contentWidth == null
          ? content
          : SizedBox(width: contentWidth, child: content),
      actions: actions,
    );
  }
}
