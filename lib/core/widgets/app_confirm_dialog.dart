import 'package:flutter/material.dart';
import 'package:spendly/core/widgets/app_dialog.dart';
import 'package:spendly/core/widgets/dialog_actions_row.dart';

Future<bool> showAppDeleteConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmText = 'Delete',
}) async {
  final result = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (dialogContext) {
      final rootNav = Navigator.of(dialogContext, rootNavigator: true);
      final messageStyle = Theme.of(
        dialogContext,
      ).textTheme.bodyMedium?.copyWith(height: 1.45);
      return AppDialog(
        title: Text(title),
        content: Text(message, style: messageStyle),
        actions: [
          DialogActionsRow(
            cancelText: 'Cancel',
            confirmText: confirmText,
            confirmColor: const Color(0xFFD94545),
            onCancel: () => rootNav.pop(false),
            onConfirm: () => rootNav.pop(true),
          ),
        ],
      );
    },
  );
  return result == true;
}
