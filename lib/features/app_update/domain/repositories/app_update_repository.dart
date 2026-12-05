import 'package:spendly/features/app_update/domain/entities/app_update_info.dart';

abstract class AppUpdateRepository {
  /// Checks GitHub Releases for a newer build.
  ///
  /// The result is cached for a day unless [force] is true. Network failures
  /// never throw; they return the last cached result with `failed = true`.
  Future<AppUpdateInfo> check({bool force = false});

  /// Remembers a version the user dismissed so it stops prompting.
  Future<void> skipVersion(String version);
}
