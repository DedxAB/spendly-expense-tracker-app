import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/features/app_update/presentation/app_update_actions.dart';
import 'package:spendly/features/app_update/presentation/providers/app_update_provider.dart';

/// Quiet, dismissible in-app strip shown when GitHub has a newer release.
class UpdateAvailableBanner extends ConsumerWidget {
  const UpdateAvailableBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(appUpdateProvider).valueOrNull;
    if (info == null || !info.shouldPrompt) {
      return const SizedBox.shrink();
    }

    final latest = info.latestVersion!;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.smPlus),
      child: Material(
        color: context.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          side: BorderSide(color: context.border),
        ),
        child: InkWell(
          onTap: () => openUpdateRelease(context, ref, info.releaseUrl),
          borderRadius: BorderRadius.circular(AppRadii.lg),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
            child: Row(
              children: [
                Icon(
                  AppIcons.download,
                  size: 16,
                  color: context.homeAccentGreen,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Spendly $latest is available',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: AppFontSizes.label,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  'Update',
                  style: TextStyle(
                    color: context.textPrimary,
                    fontSize: AppFontSizes.label,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Icon(
                  AppIcons.chevronRight,
                  size: 14,
                  color: context.textSecondary,
                ),
                const SizedBox(width: 2),
                IconButton(
                  tooltip: 'Dismiss update',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  onPressed: () =>
                      ref.read(appUpdateProvider.notifier).skipLatest(),
                  icon: Icon(
                    AppIcons.close,
                    size: 15,
                    color: context.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
