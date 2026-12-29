import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spendly/core/theme/app_design_tokens.dart';
import 'package:spendly/core/theme/app_icons.dart';
import 'package:spendly/core/widgets/app_avatar.dart';
import 'package:spendly/core/widgets/app_icon_button.dart';
import 'package:spendly/features/user/presentation/providers/user_profile_provider.dart';

enum AppHeaderMode { home, back, calendar, title }

class AppHeader extends ConsumerWidget implements PreferredSizeWidget {
  const AppHeader({
    super.key,
    this.mode = AppHeaderMode.title,
    this.title,
    this.onLeadingTap,
  });

  final AppHeaderMode mode;
  final String? title;
  final VoidCallback? onLeadingTap;

  @override
  Size get preferredSize => const Size.fromHeight(70);

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return 'Good morning';
    if (hour >= 12 && hour < 17) return 'Good afternoon';
    if (hour >= 17 && hour < 21) return 'Good evening';
    return 'Good night';
  }

  String? _currentPath(BuildContext context) {
    if (GoRouter.maybeOf(context) == null) return null;
    return GoRouterState.of(context).uri.path;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = _currentPath(context);
    final showSettings = path != '/settings';
    final showNotifications = path != '/notifications';
    final hasActions = showSettings || showNotifications;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBar(
      toolbarHeight: 70,
      automaticallyImplyLeading: false,
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleSpacing: AppSpacing.smPlus,
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: Container(
            decoration: BoxDecoration(
              color: context.background.withValues(alpha: isDark ? 0.58 : 0.72),
              border: Border(
                bottom: BorderSide(
                  color: context.border.withValues(alpha: isDark ? 0.28 : 0.45),
                ),
              ),
            ),
          ),
        ),
      ),
      title: _buildTitle(context, ref),
      actions: [
        if (showSettings)
          AppIconButton(
            icon: AppIcons.settings,
            tooltip: 'Settings',
            onTap: () => context.push('/settings'),
          ),
        if (showSettings && showNotifications) const SizedBox(width: 8),
        if (showNotifications)
          AppIconButton(
            icon: AppIcons.bell,
            tooltip: 'Notifications',
            onTap: () => context.push('/notifications'),
          ),
        if (hasActions) const SizedBox(width: AppSpacing.smPlus),
      ],
    );
  }

  Widget _buildTitle(BuildContext context, WidgetRef ref) {
    switch (mode) {
      case AppHeaderMode.home:
        return Row(
          children: [
            _buildAvatar(context, ref),
            const SizedBox(width: 10),
            Expanded(child: _buildGreeting(context, ref)),
          ],
        );
      case AppHeaderMode.back:
        return _buildLeadingRow(
          context,
          AppIconButton(
            icon: AppIcons.arrowBack,
            tooltip: 'Back',
            onTap: onLeadingTap ?? () => Navigator.of(context).maybePop(),
          ),
        );
      case AppHeaderMode.calendar:
        return _buildLeadingRow(
          context,
          AppIconButton(
            icon: AppIcons.calendar,
            tooltip: 'Calendar',
            onTap: onLeadingTap ?? () => context.push('/calendar'),
          ),
        );
      case AppHeaderMode.title:
        return _buildTitleText(context);
    }
  }

  Widget _buildLeadingRow(BuildContext context, Widget leading) {
    final text = title == null ? null : _buildTitleText(context);
    return Row(
      children: [
        leading,
        if (text != null) ...[
          const SizedBox(width: AppSpacing.smPlus),
          Expanded(child: text),
        ],
      ],
    );
  }

  Widget _buildTitleText(BuildContext context) {
    if (title == null) return const SizedBox.shrink();
    return Text(
      title!,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: context.textPrimary,
        fontSize: AppFontSizes.heading,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
    );
  }

  Widget _buildAvatar(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final imageUrl = (profile?.imageUrl?.trim().isNotEmpty ?? false)
        ? profile!.imageUrl!.trim()
        : null;

    return Semantics(
      button: true,
      label: 'Profile and settings',
      child: InkWell(
        onTap: () => context.push('/settings'),
        customBorder: const RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        child: AppAvatar(
          imageUrl: imageUrl,
          size: 48,
          borderColor: context.border,
        ),
      ),
    );
  }

  Widget _buildGreeting(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).valueOrNull;
    final name = profile?.name.trim() ?? 'User';
    final firstName = name.contains(' ') ? name.split(' ').first : name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Hi, $firstName',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: context.textPrimary,
            fontSize: AppFontSizes.headingLg,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          _greeting(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: context.textSecondary,
            fontSize: AppFontSizes.labelPlus,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
