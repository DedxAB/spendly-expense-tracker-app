import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendly/core/theme/app_button_styles.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_typography.dart';
import 'package:spendly/core/widgets/app_toast.dart';
import 'package:spendly/core/widgets/app_dialog.dart';
import 'package:spendly/core/widgets/dialog_actions_row.dart';
import 'package:spendly/features/app_update/app_update_constants.dart';
import 'package:spendly/features/cloud_sync/presentation/providers/cloud_sync_provider.dart';
import 'package:url_launcher/url_launcher.dart';

bool _isOpeningUpdate = false;

/// Backs up to Google Drive when connected, then opens the GitHub release page.
///
/// A normal APK update keeps local data, so the backup is a best-effort safety
/// net rather than a requirement. If it fails the user can retry, continue, or
/// cancel.
Future<void> openUpdateRelease(
  BuildContext context,
  WidgetRef ref,
  String? url,
) async {
  if (_isOpeningUpdate) return;
  _isOpeningUpdate = true;
  try {
    final cloud = ref.read(cloudSyncControllerProvider).valueOrNull;
    if (cloud?.isConnected == true) {
      final shouldContinue = await _backupBeforeUpdate(context, ref);
      if (!shouldContinue || !context.mounted) return;
    }

    final uri = Uri.tryParse(url ?? AppUpdateConstants.releasesPageUrl);
    if (uri == null) return;

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      showAppToast(
        context,
        'Could not open the update page',
        style: AppToastStyle.error,
      );
    }
  } finally {
    _isOpeningUpdate = false;
  }
}

Future<bool> _backupBeforeUpdate(BuildContext context, WidgetRef ref) async {
  final controller = ref.read(cloudSyncControllerProvider.notifier);
  while (true) {
    if (!context.mounted) return false;
    final progress = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _UpdateBackupDialog(),
    );

    var failed = false;
    try {
      await controller.backupNow();
    } catch (_) {
      failed = true;
    }

    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
    await progress;

    if (!failed) return true;
    if (!context.mounted) return false;

    final decision = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: const Text('Backup failed'),
        content: const Text(
          'Could not back up before updating. A normal update keeps your '
          'local data, but you can retry first.',
        ),
        actions: [
          DialogActionsRow(
            cancelText: 'Cancel',
            confirmText: 'Retry',
            onCancel: () => Navigator.pop(dialogContext, 0),
            onConfirm: () => Navigator.pop(dialogContext, 1),
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(dialogContext, 2),
              style: AppButtonStyles.danger(context).copyWith(
                minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
                padding: const WidgetStatePropertyAll(EdgeInsets.zero),
                textStyle: const WidgetStatePropertyAll(
                  TextStyle(
                    fontFamily: AppTypography.bodyFamily,
                    fontSize: AppFontSizes.body,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              child: const Text('Update anyway'),
            ),
          ),
        ],
      ),
    );
    if (decision == 1) continue;
    return decision == 2;
  }
}

class _UpdateBackupDialog extends StatelessWidget {
  const _UpdateBackupDialog();

  @override
  Widget build(BuildContext context) {
    return const PopScope(
      canPop: false,
      child: AppDialog(
        contentWidth: null,
        content: Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 16),
            Expanded(child: Text('Backing up before update...')),
          ],
        ),
      ),
    );
  }
}
