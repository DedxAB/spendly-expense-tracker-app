import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import 'package:spendly/core/constants/app_enums.dart';
import 'package:spendly/core/theme/app_button_styles.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/theme/app_typography.dart';
import 'package:spendly/core/widgets/app_avatar.dart';
import 'package:spendly/core/widgets/app_toast.dart';
import 'package:spendly/core/widgets/app_confirm_dialog.dart';
import 'package:spendly/core/widgets/app_modal_surface.dart';
import 'package:spendly/core/widgets/dialog_actions_row.dart';
import 'package:spendly/core/widgets/app_header.dart';
import 'package:spendly/features/activity/data/repositories/activity_repository_impl.dart';
import 'package:spendly/features/app_update/presentation/app_update_actions.dart';
import 'package:spendly/features/app_update/presentation/providers/app_update_provider.dart';
import 'package:spendly/features/cloud_sync/domain/entities/drive_backup_info.dart';
import 'package:spendly/features/cloud_sync/presentation/providers/cloud_sync_provider.dart';
import 'package:spendly/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:spendly/features/settings/presentation/providers/settings_provider.dart';
import 'package:spendly/features/transactions/domain/entities/transaction_entity.dart';
import 'package:spendly/features/transactions/presentation/providers/transactions_provider.dart';
import 'package:spendly/features/user/data/repositories/user_profile_repository_impl.dart';
import 'package:spendly/features/user/presentation/providers/user_profile_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _performGuardedLogout(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final cloudController = ref.read(cloudSyncControllerProvider.notifier);
    final cloud = ref.read(cloudSyncControllerProvider).valueOrNull;

    var shouldContinue = true;
    var backupDone = false;

    if (cloud?.isConnected == true) {
      while (!backupDone && shouldContinue) {
        try {
          await cloudController.backupNow();
          backupDone = true;
        } catch (_) {
          if (!context.mounted) return;
          final decision = await showDialog<int>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('Backup failed'),
              content: const SizedBox(
                width: AppModalSizes.dialogContentWidth,
                child: Text(
                  'Could not create latest backup before logout. What do you want to do?',
                ),
              ),
              actions: [
                DialogActionsRow(
                  cancelText: 'Cancel',
                  confirmText: 'Retry backup',
                  onCancel: () => Navigator.pop(dialogContext, 0),
                  onConfirm: () => Navigator.pop(dialogContext, 1),
                ),
                const SizedBox(height: AppSpacing.xs),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(dialogContext, 2),
                    child: const Text('Logout anyway'),
                  ),
                ),
              ],
            ),
          );
          if (decision == 1) {
            continue;
          }
          if (decision == 2) {
            shouldContinue = true;
            break;
          }
          shouldContinue = false;
        }
      }
    }

    if (!shouldContinue) return;

    try {
      final latestCloud = ref.read(cloudSyncControllerProvider).valueOrNull;
      if (latestCloud?.isConnected == true) {
        await cloudController.disconnectAccount();
      }
      await ref.read(settingsRepositoryProvider).clearAllData();
      if (!context.mounted) return;
      showAppToast(
        context,
        'Logged out. Local data cleared. Google backup preserved.',
      );
      context.go('/onboarding/profile');
    } catch (_) {
      if (!context.mounted) return;
      showAppToast(context, 'Logout failed. Please try again.');
    }
  }

  Future<bool> _restoreFromDrive(BuildContext context, WidgetRef ref) async {
    final cloudController = ref.read(cloudSyncControllerProvider.notifier);
    final cloud = ref.read(cloudSyncControllerProvider).valueOrNull;

    DriveBackupInfo? backupInfo;
    try {
      backupInfo = await cloudController.getBackupInfo();
    } catch (_) {
      if (!context.mounted) return false;
      showAppToast(context, 'Could not fetch backup info. Please try again.');
      return false;
    }

    if (backupInfo == null) {
      if (!context.mounted) return false;
      showAppToast(context, 'No backup found in Google Drive.');
      return false;
    }

    final lastLocalBackup = cloud?.lastBackupAt;
    final backupDate = backupInfo.exportedAt;
    final localDeviceId = await cloudController.getDeviceId();
    final isDifferentDevice = localDeviceId != null &&
        backupInfo.sourceDeviceId != null &&
        backupInfo.sourceDeviceId != localDeviceId;

    if (!context.mounted) return false;

    final shouldRestore = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (dialogContext) {
        final rootNav = Navigator.of(dialogContext, rootNavigator: true);
        final theme = Theme.of(dialogContext);
        final surfaceColor = theme.colorScheme.surface;
        final infoColor = const Color(0xFF5B7FBF);

        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          backgroundColor: surfaceColor,
          surfaceTintColor: Colors.transparent,
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          title: const Text('Restore from Google Drive?'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                _RestoreInfoRow(
                  label: 'Backup created on',
                  value: DateFormat('dd MMM yyyy, hh:mm a').format(backupDate),
                  icon: Icons.cloud_download_outlined,
                ),
                const SizedBox(height: 8),
                _RestoreInfoRow(
                  label: 'Your last backup',
                  value: lastLocalBackup != null
                      ? DateFormat('dd MMM yyyy, hh:mm a')
                          .format(lastLocalBackup)
                      : 'Never',
                  icon: Icons.history,
                ),
                if (isDifferentDevice) ...[
                  const SizedBox(height: 8),
                  _RestoreInfoRow(
                    label: 'Source device',
                    value: 'Different device',
                    icon: Icons.devices_other,
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2F6F46).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF2F6F46).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.shield_outlined,
                          color: const Color(0xFF2F6F46), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'A local snapshot of your current data is saved '
                          'before restoring. Your Drive backup will not be '
                          'overwritten.',
                          style: TextStyle(
                            color: const Color(0xFF2F6F46),
                            fontSize: AppFontSizes.body,
                            fontWeight: FontWeight.w500,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: infoColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: infoColor.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline,
                          color: infoColor, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Current local data will be replaced with '
                          'the Drive backup contents.',
                          style: TextStyle(
                            color: infoColor,
                            fontSize: AppFontSizes.body,
                            fontWeight: FontWeight.w500,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            DialogActionsRow(
              cancelText: 'Cancel',
              confirmText: 'Restore',
              onCancel: () => rootNav.pop(false),
              onConfirm: () => rootNav.pop(true),
            ),
          ],
        );
      },
    );

    if (shouldRestore != true) return false;

    try {
      await cloudController.restoreFromDrive();
      await cloudController.refresh();
      if (!context.mounted) return true;
      showAppToast(context, 'Restore completed successfully.',
          style: AppToastStyle.success);
      return true;
    } catch (_) {
      if (!context.mounted) return false;
      showAppToast(context, 'Restore failed. Please try again.',
          style: AppToastStyle.error);
      return false;
    }
  }

  Future<void> _runCloudAction(
    BuildContext context,
    Future<void> Function() action, {
    required String successMessage,
    required String failureMessage,
  }) async {
    try {
      await action();
      if (!context.mounted) return;
      showAppToast(context, successMessage, style: AppToastStyle.success);
    } catch (_) {
      if (!context.mounted) return;
      showAppToast(context, failureMessage, style: AppToastStyle.error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final settings = ref.watch(settingsStreamProvider).valueOrNull;
    final transactions = ref.watch(allTransactionsProvider);
    final cloudSync = ref.watch(cloudSyncControllerProvider).valueOrNull;

    final themeMode = settings?.themeMode ?? AppThemeMode.system;
    final budgetAlerts = settings?.budgetAlertsEnabled ?? true;
    final dailyReminder = settings?.dailyReminderEnabled ?? false;
    final privacyLock = settings?.privacyLockEnabled ?? false;
    final preventScreenshots = settings?.preventScreenshotsEnabled ?? false;

    final name = (profile?.name.trim().isNotEmpty ?? false)
        ? profile!.name.trim()
        : 'Your name';
    final email = (profile?.email?.trim().isNotEmpty ?? false)
        ? profile!.email!.trim()
        : null;
    final imageUrl = (profile?.imageUrl?.trim().isNotEmpty ?? false)
        ? profile!.imageUrl!.trim()
        : null;
    final items = transactions.valueOrNull;
    final firstDate = _firstTransactionDate(items);

    final cloudConnected = cloudSync?.isConnected ?? false;
    final cloudBusy = cloudSync?.isProcessing ?? true;

    return Scaffold(
      backgroundColor: context.background,
      appBar: AppHeader(
        mode: AppHeaderMode.back,
        title: 'Settings',
        onLeadingTap: () => Navigator.of(context).maybePop(),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          14,
          AppSpacing.xs,
          14,
          AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          _ProfileHero(
            name: name,
            email: email,
            imageUrl: imageUrl,
            transactionCount: items?.length,
            trackingSince: firstDate,
            lastBackupAt: cloudSync?.lastBackupAt,
            onTap: () => _editAccount(context, ref),
          ),
          const SizedBox(height: 22),
          const _SectionHeader('PREFERENCES'),
          const SizedBox(height: AppSpacing.xs),
          _SettingsCard(
            children: [
              _SettingsRow(
                icon: AppIcons.notifications,
                title: 'Notifications',
                subtitle: _notificationSummary(budgetAlerts, dailyReminder),
                onTap: () => context.push('/notifications'),
              ),
              _SettingsRow(
                icon: AppIcons.monitor,
                title: 'Appearance',
                subtitle: 'Light, dark or system',
                color: const Color(0xFF6B7FD4),
                trailing: _ThemeSwitcher(
                  mode: themeMode,
                  onChanged: (mode) {
                    ref.read(settingsRepositoryProvider).setThemeMode(mode);
                  },
                ),
              ),
              _ToggleRow(
                icon: AppIcons.budget,
                title: 'Budget alerts',
                subtitle: 'Warn me when a category runs hot',
                value: budgetAlerts,
                onChanged: (value) async {
                  await ref
                      .read(settingsRepositoryProvider)
                      .setNotificationPreferences(
                        budgetAlertsEnabled: value,
                        dailyReminderEnabled: dailyReminder,
                      );
                },
              ),
              _ToggleRow(
                icon: AppIcons.calendar,
                title: 'Daily reminder',
                subtitle: 'A gentle nudge to log the day',
                color: const Color(0xFF5A9FDB),
                value: dailyReminder,
                onChanged: (value) async {
                  await ref
                      .read(settingsRepositoryProvider)
                      .setNotificationPreferences(
                        budgetAlertsEnabled: budgetAlerts,
                        dailyReminderEnabled: value,
                      );
                },
              ),
            ],
          ),
          const SizedBox(height: 22),
          const _SectionHeader('EXPLORE'),
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ShortcutTile(
                  icon: AppIcons.categories,
                  label: 'Categories',
                  color: const Color(0xFF5A91E6),
                  onTap: () => context.push('/categories'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ShortcutTile(
                  icon: AppIcons.money,
                  label: 'Lend & Borrow',
                  color: const Color(0xFF3DD07B),
                  onTap: () => context.push('/lend'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ShortcutTile(
                  icon: AppIcons.repeat,
                  label: 'Recurring',
                  color: const Color(0xFF6B7FD4),
                  onTap: () => context.push('/recurring'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ShortcutTile(
                  icon: AppIcons.history,
                  label: 'Activity',
                  color: const Color(0xFFE8B830),
                  onTap: () => context.push('/activity'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const _SectionHeader('YOUR DATA'),
          const SizedBox(height: AppSpacing.xs),
          _CloudSyncCard(
            connected: cloudConnected,
            email: cloudSync?.connectedEmail,
            lastBackupAt: cloudSync?.lastBackupAt,
            automatic: cloudSync?.automaticDailyBackup ?? false,
            busy: cloudBusy,
            onAutomaticChanged: (value) {
              ref
                  .read(cloudSyncControllerProvider.notifier)
                  .setAutomaticDailyBackup(value);
            },
            onConnect: () {
              _runCloudAction(
                context,
                () => ref
                    .read(cloudSyncControllerProvider.notifier)
                    .connectAccount(),
                successMessage: 'Google account connected.',
                failureMessage: 'Connect failed. Please try again.',
              );
            },
            onDisconnect: () {
              _runCloudAction(
                context,
                () => ref
                    .read(cloudSyncControllerProvider.notifier)
                    .disconnectAccount(),
                successMessage: 'Google account disconnected.',
                failureMessage: 'Disconnect failed. Please try again.',
              );
            },
            onBackupNow: () {
              _runCloudAction(
                context,
                () => ref.read(cloudSyncControllerProvider.notifier).backupNow(),
                successMessage: 'Backup completed successfully.',
                failureMessage: 'Backup failed. Please try again.',
              );
            },
            onRestore: () => _restoreFromDrive(context, ref),
          ),
          const SizedBox(height: 10),
          _SettingsCard(
            children: [
              _SettingsRow(
                icon: AppIcons.download,
                title: 'Export JSON',
                subtitle: 'Save a portable backup file',
                onTap: () => _openExport(context, ref),
              ),
              _SettingsRow(
                icon: AppIcons.upload,
                title: 'Import data',
                subtitle: 'Restore from a Spendly backup',
                onTap: () => _openImport(context, ref),
              ),
              _SettingsRow(
                icon: AppIcons.trash,
                title: 'Erase all data',
                subtitle: 'Start over with a clean slate',
                danger: true,
                onTap: () => _eraseAllData(context, ref),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const _SectionHeader('PRIVACY & SECURITY'),
          const SizedBox(height: AppSpacing.xs),
          _SettingsCard(
            children: [
              _ToggleRow(
                icon: AppIcons.shield,
                title: 'Privacy Shield',
                subtitle: 'Require biometrics or PIN to open Spendly',
                value: privacyLock,
                onChanged: (value) => _setPrivacyLock(context, ref, value),
              ),
              _ToggleRow(
                icon: AppIcons.cameraOff,
                title: 'Prevent screenshots',
                subtitle: 'Block screenshots and screen recording',
                value: preventScreenshots,
                onChanged: (value) =>
                    _setPreventScreenshots(context, ref, value),
              ),
            ],
          ),
          const SizedBox(height: 26),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: () => _performGuardedLogout(context, ref),
              icon: const Icon(AppIcons.logout, size: 16),
              label: const Text('Logout'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                backgroundColor: AppColors.danger.withValues(alpha: 0.05),
                side: BorderSide(
                  color: AppColors.danger.withValues(alpha: 0.32),
                ),
                textStyle: const TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: AppFontSizes.body,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const _VersionFooter(),
        ],
      ),
    );
  }

  static DateTime? _firstTransactionDate(
    List<TransactionEntity>? transactions,
  ) {
    if (transactions == null || transactions.isEmpty) return null;

    DateTime? earliest;
    for (final tx in transactions) {
      final date = tx.date;
      if (earliest == null || date.isBefore(earliest)) {
        earliest = date;
      }
    }
    return earliest;
  }

  Future<void> _setPrivacyLock(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
  ) async {
    try {
      final auth = LocalAuthentication();
      final isSupported = await auth.isDeviceSupported();
      if (!context.mounted) return;
      if (!isSupported) {
        showAppToast(context, 'Device lock is not available on this device.');
        return;
      }

      final didAuthenticate = await auth.authenticate(
        localizedReason: enabled
            ? 'Verify it is you to enable Privacy Shield.'
            : 'Verify it is you to disable Privacy Shield.',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      if (!context.mounted || !didAuthenticate) {
        return;
      }

      await ref.read(settingsRepositoryProvider).setPrivacyLockEnabled(enabled);
      if (!context.mounted) return;
      showAppToast(
        context,
        enabled ? 'Privacy Shield enabled.' : 'Privacy Shield disabled.',
      );
    } on LocalAuthException {
      if (!context.mounted) return;
      showAppToast(
        context,
        'Could not verify biometrics. Check device settings.',
      );
    } catch (_) {
      if (!context.mounted) return;
      showAppToast(context, 'Privacy Shield update failed.');
    }
  }

  Future<void> _setPreventScreenshots(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
  ) async {
    try {
      await ref
          .read(settingsRepositoryProvider)
          .setPreventScreenshotsEnabled(enabled);
      if (!context.mounted) return;
      showAppToast(
        context,
        enabled
            ? 'Screenshots blocked for this app.'
            : 'Screenshots allowed again.',
      );
    } catch (_) {
      if (!context.mounted) return;
      showAppToast(context, 'Screenshot setting update failed.');
    }
  }

  Future<void> _editAccount(BuildContext context, WidgetRef ref) async {
    final profile = ref.read(userProfileProvider).valueOrNull;
    final name = TextEditingController(text: profile?.name ?? '');
    final image = TextEditingController(text: profile?.imageUrl ?? '');
    final email = TextEditingController(text: profile?.email ?? '');
    final phone = TextEditingController(text: profile?.phone ?? '');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (_) => AppModalSurface(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.xs,
            AppSpacing.sm,
            MediaQuery.of(context).viewInsets.bottom + AppSpacing.sm,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 64,
                    height: 4,
                    color: context.border,
                  ),
                ),
                const SizedBox(height: AppSpacing.smPlus),
                Row(
                  children: [
                    Expanded(
                      child: Text('Account', style: Theme.of(context).textTheme.titleMedium),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(AppIcons.close, color: context.textPrimary, size: 28),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                  Text(
                    'Update your primary profile details.',
                    style: TextStyle(color: context.textSecondary, fontSize: AppFontSizes.label),
                  ),
                const SizedBox(height: AppSpacing.smPlus),
                _SheetLabeledField(
                  label: 'Name',
                  hintText: 'Enter your display name',
                  controller: name,
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: AppSpacing.sm),
                _SheetLabeledField(
                  label: 'Profile Photo URL',
                  hintText: 'https://...',
                  controller: image,
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: AppSpacing.sm),
                _SheetLabeledField(
                  label: 'Email',
                  hintText: 'name@example.com',
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: AppSpacing.sm),
                _SheetLabeledField(
                  label: 'Phone',
                  hintText: '+91...',
                  controller: phone,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: AppSpacing.md),
                DialogActionsRow(
                  cancelText: 'Cancel',
                  confirmText: 'Save',
                  onCancel: () => Navigator.pop(context),
                  onConfirm: () async {
                    await ref
                        .read(userProfileRepositoryProvider)
                        .updateProfile(
                          name: name.text.trim(),
                          imageUrl: image.text.trim(),
                          email: email.text.trim(),
                          phone: phone.text.trim(),
                        );
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openExport(BuildContext context, WidgetRef ref) async {
    final payload = await ref.read(settingsRepositoryProvider).exportJson();
    await ref
        .read(activityRepositoryProvider)
        .recordEvent(
          kind: 'privacy',
          title: 'Exported JSON',
          description: 'A local JSON backup was generated.',
        );
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Export JSON'),
        content: SizedBox(
          width: AppModalSizes.dialogContentWidth,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 300),
            child: SingleChildScrollView(child: SelectableText(payload)),
          ),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  style: AppButtonStyles.danger(context).copyWith(
                    minimumSize: WidgetStatePropertyAll(const Size(0, 48)),
                    padding: WidgetStatePropertyAll(EdgeInsets.zero),
                  ),
                  child: const Text('Close'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: () async {
                    if (!dialogContext.mounted) return;
                    Navigator.pop(dialogContext);
                    final tempDir = await getTemporaryDirectory();
                    final timestamp = DateTime.now();
                    final fileName =
                        'spendly_backup_'
                        '${timestamp.year}-'
                        '${timestamp.month.toString().padLeft(2, '0')}-'
                        '${timestamp.day.toString().padLeft(2, '0')}.json';
                    final tempFile = File('${tempDir.path}/$fileName');
                    await tempFile.writeAsString(payload, flush: true);
                    await SharePlus.instance.share(
                      ShareParams(
                        files: [XFile(tempFile.path, mimeType: 'application/json')],
                        subject: 'Spendly Backup',
                        text: 'Spendly data backup - $fileName',
                      ),
                    );
                  },
                  style: AppButtonStyles.primary(context).copyWith(
                    minimumSize: WidgetStatePropertyAll(const Size(0, 48)),
                    padding: WidgetStatePropertyAll(EdgeInsets.zero),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.save_alt, size: 18),
                      SizedBox(width: 4),
                      Text('Save'),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: payload));
                    Navigator.pop(dialogContext);
                    showAppToast(context, 'JSON copied to clipboard');
                  },
                  style: AppButtonStyles.primary(context).copyWith(
                    minimumSize: WidgetStatePropertyAll(const Size(0, 48)),
                    padding: WidgetStatePropertyAll(EdgeInsets.zero),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.copy, size: 18),
                      SizedBox(width: 4),
                      Text('Copy'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openImport(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Import JSON'),
        content: SizedBox(
          width: AppModalSizes.dialogContentWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.folder_open, size: 18),
                  onPressed: () async {
                    final result = await FilePicker.pickFiles(
                      type: FileType.custom,
                      allowedExtensions: ['json'],
                      withData: true,
                    );
                    if (result == null || result.files.isEmpty) return;
                    final bytes = result.files.first.bytes;
                    if (bytes == null) return;
                    controller.text = utf8.decode(bytes);
                    if (!dialogContext.mounted) return;
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  label: const Text('Choose JSON file'),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'or paste below',
                  style: TextStyle(fontSize: AppFontSizes.label),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 300),
                child: TextField(
                  controller: controller,
                  maxLines: null,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: const InputDecoration(
                    hintText: 'Paste your exported JSON here',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                    contentPadding: EdgeInsets.all(12),
                  ),
                  style: const TextStyle(fontSize: AppFontSizes.body, fontFamily: 'monospace'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          DialogActionsRow(
            cancelText: 'Cancel',
            confirmText: 'Import',
            onCancel: () => Navigator.pop(dialogContext),
            onConfirm: () async {
              final raw = controller.text.trim();
              if (raw.isEmpty) return;
              try {
                await ref.read(settingsRepositoryProvider).importJson(raw);
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                showAppToast(context, 'Import completed',
                    style: AppToastStyle.success);
              } catch (e) {
                if (!dialogContext.mounted) return;
                showAppToast(context, 'Import failed: $e',
                    style: AppToastStyle.error);
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _eraseAllData(BuildContext context, WidgetRef ref) async {
    final cloud = ref.read(cloudSyncControllerProvider).valueOrNull;
    final shouldErase = await showAppDeleteConfirmDialog(
      context,
      title: 'Erase all data?',
      message: cloud?.isConnected == true
          ? 'This will permanently remove local transactions, categories, recurring rules, lend/borrow records, and profile details. Google will be disconnected from this app, but your existing Drive backup will not be deleted.'
          : 'This will permanently remove all transactions, categories, recurring rules, and lend/borrow records.',
      confirmText: 'Erase',
    );
    if (!shouldErase) return;
    try {
      if (cloud?.isConnected == true) {
        await ref
            .read(cloudSyncControllerProvider.notifier)
            .disconnectAccount();
      }
      await ref.read(settingsRepositoryProvider).clearAllData();
      if (!context.mounted) return;
      showAppToast(
        context,
        cloud?.isConnected == true
            ? 'All data erased. Google account disconnected.'
            : 'All data erased.',
      );
      context.go('/onboarding/profile');
    } catch (_) {
      if (!context.mounted) return;
      showAppToast(context, 'Erase failed. Please try again.',
          style: AppToastStyle.error);
    }
  }
}

String _notificationSummary(bool budgetAlerts, bool dailyReminder) {
  if (budgetAlerts && dailyReminder) return 'Alerts + daily reminder on';
  if (budgetAlerts) return 'Budget alerts only';
  if (dailyReminder) return 'Daily reminder only';
  return 'All alerts muted';
}

String _backupLabel(DateTime? date) {
  if (date == null) return 'Never';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final that = DateTime(date.year, date.month, date.day);
  final days = today.difference(that).inDays;
  if (days <= 0) return 'Today';
  if (days == 1) return 'Yesterday';
  if (days < 7) return DateFormat('EEE').format(date);
  return DateFormat('d MMM').format(date);
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.name,
    required this.email,
    required this.imageUrl,
    required this.transactionCount,
    required this.trackingSince,
    required this.lastBackupAt,
    required this.onTap,
  });

  final String name;
  final String? email;
  final String? imageUrl;
  final int? transactionCount;
  final DateTime? trackingSince;
  final DateTime? lastBackupAt;
  final VoidCallback onTap;

  static const _ink = Color(0xFFF5F5F5);
  static const _inkSoft = Color(0xFFA8AAAD);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final countLabel = transactionCount == null
        ? '—'
        : NumberFormat.compact().format(transactionCount);
    final sinceLabel = trackingSince == null
        ? '—'
        : DateFormat('MMM yyyy').format(trackingSince!);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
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
          borderRadius: BorderRadius.circular(26),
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
              Positioned(
                top: -54,
                right: -28,
                child: IgnorePointer(
                  child: Container(
                    width: 158,
                    height: 158,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.homeAccentGreen.withValues(alpha: 0.17),
                          AppColors.homeAccentGreen.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -66,
                left: -42,
                child: IgnorePointer(
                  child: Container(
                    width: 176,
                    height: 176,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.homeAccentPurple.withValues(alpha: 0.15),
                          AppColors.homeAccentPurple.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AppAvatar(
                          imageUrl: imageUrl,
                          size: 58,
                          borderColor: Colors.white.withValues(alpha: 0.16),
                          shadow: true,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _ink,
                                  fontSize: 18.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.3,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                email ?? 'Personal account',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _inkSoft,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const _EditChip(),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _HeroMetric(
                            label: 'ENTRIES',
                            value: countLabel,
                          ),
                        ),
                        const _HeroDivider(),
                        Expanded(
                          child: _HeroMetric(
                            label: 'SINCE',
                            value: sinceLabel,
                          ),
                        ),
                        const _HeroDivider(),
                        Expanded(
                          child: _HeroMetric(
                            label: 'BACKUP',
                            value: _backupLabel(lastBackupAt),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditChip extends StatelessWidget {
  const _EditChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppIcons.edit, size: 11, color: _ProfileHero._ink),
          SizedBox(width: 4),
          Text(
            'EDIT',
            style: TextStyle(
              color: _ProfileHero._ink,
              fontSize: 8,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: _ProfileHero._inkSoft,
            fontSize: 8,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: _ProfileHero._ink,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
          ),
        ),
      ],
    );
  }
}

class _HeroDivider extends StatelessWidget {
  const _HeroDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 24,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      color: Colors.white.withValues(alpha: 0.1),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            color: context.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.3,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            height: 1,
            color: context.border.withValues(alpha: 0.45),
          ),
        ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: context.surface,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: context.border.withValues(alpha: isDark ? 0.8 : 0.65),
            ),
          ),
          child: Column(
            children: [
              for (var index = 0; index < children.length; index++) ...[
                children[index],
                if (index < children.length - 1)
                  Padding(
                    padding: const EdgeInsets.only(left: 58, right: 12),
                    child: Container(
                      height: 1,
                      color: context.border.withValues(alpha: 0.5),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({
    required this.icon,
    required this.color,
    this.size = 34,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.22),
            color.withValues(alpha: 0.07),
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.34),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Icon(icon, size: size * 0.5, color: color),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    this.onTap,
    this.subtitle,
    this.color,
    this.trailing,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Color? color;
  final Widget? trailing;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final accent = danger
        ? AppColors.danger
        : color ??
              AppIcons.getColorForIcon(
                icon,
                label: title,
                brightness: brightness,
              );

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(
          children: [
            _IconBadge(icon: icon, color: accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: danger ? AppColors.danger : context.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.05,
                    ),
                  ),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.textSecondary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ] else
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Icon(
                  AppIcons.chevronRight,
                  size: 16,
                  color: context.textSecondary.withValues(alpha: 0.55),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.color,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return _SettingsRow(
      icon: icon,
      title: title,
      subtitle: subtitle,
      color: color,
      onTap: () => onChanged(!value),
      trailing: Transform.scale(
        scale: 0.85,
        child: Switch(
          value: value,
          onChanged: onChanged,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
    );
  }
}

class _ThemeSwitcher extends StatelessWidget {
  const _ThemeSwitcher({required this.mode, required this.onChanged});

  final AppThemeMode mode;
  final ValueChanged<AppThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: context.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: context.border.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ThemeSegment(
            icon: AppIcons.monitor,
            label: 'System',
            selected: mode == AppThemeMode.system,
            onTap: () => onChanged(AppThemeMode.system),
          ),
          _ThemeSegment(
            icon: AppIcons.sun,
            label: 'Light',
            selected: mode == AppThemeMode.light,
            onTap: () => onChanged(AppThemeMode.light),
          ),
          _ThemeSegment(
            icon: AppIcons.moon,
            label: 'Dark',
            selected: mode == AppThemeMode.dark,
            onTap: () => onChanged(AppThemeMode.dark),
          ),
        ],
      ),
    );
  }
}

class _ThemeSegment extends StatelessWidget {
  const _ThemeSegment({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$label theme',
      child: Material(
        color: selected ? context.textPrimary : Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: SizedBox(
            width: 30,
            height: 24,
            child: Icon(
              icon,
              size: 13,
              color: selected ? context.background : context.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withValues(alpha: 0.16),
              color.withValues(alpha: 0.04),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 96,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: color.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Icon(icon, size: 16, color: color),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                      letterSpacing: -0.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CloudSyncCard extends StatelessWidget {
  const _CloudSyncCard({
    required this.connected,
    required this.email,
    required this.lastBackupAt,
    required this.automatic,
    required this.busy,
    required this.onAutomaticChanged,
    required this.onConnect,
    required this.onDisconnect,
    required this.onBackupNow,
    required this.onRestore,
  });

  final bool connected;
  final String? email;
  final DateTime? lastBackupAt;
  final bool automatic;
  final bool busy;
  final ValueChanged<bool> onAutomaticChanged;
  final VoidCallback onConnect;
  final VoidCallback onDisconnect;
  final VoidCallback onBackupNow;
  final VoidCallback onRestore;

  static const _accent = Color(0xFF5A9FDB);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backupColor = lastBackupAt == null
        ? context.textSecondary
        : AppColors.homeAccentGreen;
    final backupLabel = lastBackupAt == null
        ? 'No backup yet'
        : 'Last backup · ${DateFormat('d MMM, h:mm a').format(lastBackupAt!)}';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: context.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: context.border.withValues(alpha: isDark ? 0.8 : 0.65),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _IconBadge(icon: AppIcons.cloud, color: _accent, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Google Drive',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: context.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.05,
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        _StatusPill(connected: connected, busy: busy),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      connected
                          ? (email?.trim().isNotEmpty == true
                                ? email!.trim()
                                : 'Connected')
                          : 'Keep a copy of your data in the cloud',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.textSecondary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: backupColor.withValues(
                    alpha: lastBackupAt == null ? 0.5 : 1,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  backupLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          if (connected) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Automatic daily backup',
                        style: TextStyle(
                          color: context.textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'Runs quietly in the background',
                        style: TextStyle(
                          color: context.textSecondary,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Transform.scale(
                  scale: 0.82,
                  child: Switch(
                    value: automatic,
                    onChanged: busy ? null : onAutomaticChanged,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!connected)
                FilledButton.icon(
                  onPressed: busy ? null : onConnect,
                  style: _primaryButton(context),
                  icon: const Icon(AppIcons.cloud, size: 14),
                  label: const Text('Connect'),
                )
              else ...[
                FilledButton(
                  onPressed: busy ? null : onBackupNow,
                  style: _primaryButton(context),
                  child: const Text('Backup now'),
                ),
                OutlinedButton(
                  onPressed: busy ? null : onRestore,
                  style: _outlineButton(context),
                  child: const Text('Restore'),
                ),
                TextButton(
                  onPressed: busy ? null : onDisconnect,
                  style: TextButton.styleFrom(
                    foregroundColor: context.textSecondary,
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    textStyle: const TextStyle(
                      fontFamily: AppTypography.bodyFamily,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Disconnect'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  static ButtonStyle _primaryButton(BuildContext context) {
    return FilledButton.styleFrom(
      backgroundColor: context.textPrimary,
      foregroundColor: context.background,
      disabledBackgroundColor: context.textPrimary.withValues(alpha: 0.2),
      disabledForegroundColor: context.background.withValues(alpha: 0.6),
      minimumSize: const Size(0, 34),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      textStyle: const TextStyle(
        fontFamily: AppTypography.bodyFamily,
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
      ),
      shape: const StadiumBorder(),
    );
  }

  static ButtonStyle _outlineButton(BuildContext context) {
    return OutlinedButton.styleFrom(
      foregroundColor: context.textPrimary,
      disabledForegroundColor: context.textSecondary,
      side: BorderSide(color: context.border.withValues(alpha: 0.9)),
      minimumSize: const Size(0, 34),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      textStyle: const TextStyle(
        fontFamily: AppTypography.bodyFamily,
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
      ),
      shape: const StadiumBorder(),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.connected, required this.busy});

  final bool connected;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final color = busy
        ? const Color(0xFF5A9FDB)
        : connected
        ? AppColors.homeAccentGreen
        : context.textSecondary;
    final label = busy
        ? 'SYNCING'
        : connected
        ? 'ACTIVE'
        : 'OFFLINE';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 7.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
            ),
          ),
        ],
      ),
    );
  }
}

class _VersionFooter extends ConsumerWidget {
  const _VersionFooter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final package = ref.watch(packageInfoProvider).valueOrNull;
    if (package == null) return const SizedBox.shrink();

    final update = ref.watch(appUpdateProvider);
    final info = update.valueOrNull;
    final hasUpdate = info?.hasUpdate == true;

    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 2,
        children: [
          Text(
            'Version ${package.version}',
            style: TextStyle(
              color: context.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const _FooterDot(),
          _FooterLink(
            label: 'Privacy Policy',
            onTap: () => launchUrl(
              Uri.parse('https://dedxab.vercel.app/spendly/privacy-policy'),
              mode: LaunchMode.inAppBrowserView,
            ),
          ),
          const _FooterDot(),
          _FooterLink(
            label: update.isLoading
                ? 'Checking…'
                : hasUpdate
                ? 'Update to ${info!.latestVersion}'
                : 'Check for updates',
            color: hasUpdate ? context.homeAccentGreen : null,
            onTap: update.isLoading
                ? null
                : hasUpdate
                ? () => openUpdateRelease(context, ref, info!.releaseUrl)
                : () => _checkForUpdates(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _checkForUpdates(BuildContext context, WidgetRef ref) async {
    final result = await ref.read(appUpdateProvider.notifier).checkNow();
    if (!context.mounted) return;

    if (result == null || result.failed) {
      showAppToast(
        context,
        'Could not check for updates',
        style: AppToastStyle.error,
      );
      return;
    }
    if (result.hasUpdate) {
      showAppToast(context, 'Spendly ${result.latestVersion} is available');
      return;
    }
    showAppToast(context, 'You are on the latest version');
  }
}

class _FooterDot extends StatelessWidget {
  const _FooterDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 2.5,
      height: 2.5,
      decoration: BoxDecoration(
        color: context.textSecondary.withValues(alpha: 0.4),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({required this.label, required this.onTap, this.color});

  final String label;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: color ?? context.textPrimary,
        disabledForegroundColor: context.textSecondary,
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: const TextStyle(
          fontFamily: AppTypography.bodyFamily,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: Text(label),
    );
  }
}


class _SheetLabeledField extends StatelessWidget {
  const _SheetLabeledField({
    required this.label,
    required this.controller,
    this.hintText,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
  });

  final String label;
  final String? hintText;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: context.textSecondary,
            fontSize: AppFontSizes.label,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          decoration: InputDecoration(hintText: hintText),
        ),
      ],
    );
  }
}

class _RestoreInfoRow extends StatelessWidget {
  const _RestoreInfoRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: context.textSecondary),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: context.textSecondary,
                fontSize: AppFontSizes.small,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                color: context.textPrimary,
                fontSize: AppFontSizes.bodyLarge,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

