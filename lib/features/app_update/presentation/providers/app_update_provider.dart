import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:spendly/features/app_update/data/repositories/app_update_repository_impl.dart';
import 'package:spendly/features/app_update/domain/entities/app_update_info.dart';
import 'package:spendly/features/app_update/domain/repositories/app_update_repository.dart';

/// Cached app package metadata, shared by the version footer.
final packageInfoProvider = FutureProvider<PackageInfo>((ref) {
  return PackageInfo.fromPlatform();
});

final appUpdateRepositoryProvider = Provider<AppUpdateRepository>((ref) {
  return AppUpdateRepositoryImpl(ref);
});

final appUpdateProvider =
    AsyncNotifierProvider<AppUpdateController, AppUpdateInfo>(
      AppUpdateController.new,
    );

class AppUpdateController extends AsyncNotifier<AppUpdateInfo> {
  @override
  Future<AppUpdateInfo> build() {
    return ref.read(appUpdateRepositoryProvider).check();
  }

  /// Re-checks immediately, bypassing the daily cache. Returns the result so
  /// the caller can show a one-off confirmation.
  Future<AppUpdateInfo?> checkNow() async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => ref.read(appUpdateRepositoryProvider).check(force: true),
    );
    state = result;
    return result.valueOrNull;
  }

  /// Dismisses the currently available release so it stops prompting.
  Future<void> skipLatest() async {
    final current = state.valueOrNull;
    final latest = current?.latestVersion;
    if (current == null || latest == null) return;

    await ref.read(appUpdateRepositoryProvider).skipVersion(latest);
    state = AsyncData(current.copyWith(skippedVersion: latest));
  }
}
