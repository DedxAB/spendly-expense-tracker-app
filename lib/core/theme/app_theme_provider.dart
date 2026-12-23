import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendly/core/constants/app_enums.dart';
import 'package:spendly/features/settings/presentation/providers/settings_provider.dart';

/// Raw appearance choice from settings, including the optional monochrome mode.
final appThemeModeProvider = Provider<AppThemeMode>((ref) {
  final settings = ref.watch(settingsStreamProvider).valueOrNull;
  return settings?.themeMode ?? AppThemeMode.system;
});

final isMonoThemeProvider = Provider<bool>(
  (ref) => ref.watch(appThemeModeProvider) == AppThemeMode.mono,
);

final themeModeProvider = Provider<ThemeMode>((ref) {
  final mode = ref.watch(appThemeModeProvider);
  switch (mode) {
    case AppThemeMode.light:
      return ThemeMode.light;
    case AppThemeMode.dark:
    case AppThemeMode.mono:
      return ThemeMode.dark;
    case AppThemeMode.system:
      return ThemeMode.system;
  }
});
