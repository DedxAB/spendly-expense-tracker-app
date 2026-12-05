import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:spendly/core/database/app_database.dart';
import 'package:spendly/core/database/database_providers.dart';
import 'package:spendly/features/app_update/app_update_constants.dart';
import 'package:spendly/features/app_update/data/github_release_feed.dart';
import 'package:spendly/features/app_update/domain/entities/app_update_info.dart';
import 'package:spendly/features/app_update/domain/repositories/app_update_repository.dart';

class AppUpdateRepositoryImpl implements AppUpdateRepository {
  AppUpdateRepositoryImpl(this._ref);

  final Ref _ref;

  static const _lastCheckedKey = 'update_last_checked_at';
  static const _latestVersionKey = 'update_latest_version';
  static const _releaseUrlKey = 'update_release_url';
  static const _skippedVersionKey = 'update_skipped_version';

  static const _checkInterval = Duration(hours: 24);
  static const _requestTimeout = Duration(seconds: 8);

  AppDatabase get _db => _ref.read(appDatabaseProvider);

  @override
  Future<AppUpdateInfo> check({bool force = false}) async {
    final now = DateTime.now();
    final currentVersion = await _currentVersion();
    if (currentVersion == null) {
      return const AppUpdateInfo(currentVersion: '0.0.0', failed: true);
    }

    final lastChecked = await _readDate(_lastCheckedKey);
    final cacheFresh =
        lastChecked != null &&
        !now.isBefore(lastChecked) &&
        now.difference(lastChecked) < _checkInterval;

    var failed = false;
    if (force || !cacheFresh) {
      try {
        final release = await _fetchLatestRelease();
        await _db.setAppFlag(_lastCheckedKey, now.toIso8601String());
        await _db.setAppFlag(_latestVersionKey, release.version);
        await _db.setAppFlag(_releaseUrlKey, release.url);
      } catch (_) {
        failed = true;
      }
    }

    return AppUpdateInfo(
      currentVersion: currentVersion,
      latestVersion: await _db.getAppFlag(_latestVersionKey),
      releaseUrl: await _db.getAppFlag(_releaseUrlKey),
      skippedVersion: await _db.getAppFlag(_skippedVersionKey),
      checkedAt: now,
      failed: failed,
    );
  }

  @override
  Future<void> skipVersion(String version) async {
    await _db.setAppFlag(_skippedVersionKey, version);
  }

  Future<String?> _currentVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version;
    } catch (_) {
      return null;
    }
  }

  Future<DateTime?> _readDate(String key) async {
    final raw = await _db.getAppFlag(key);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<GithubRelease> _fetchLatestRelease() async {
    final response = await http
        .get(
          Uri.parse(AppUpdateConstants.releasesAtomUrl),
          headers: const {'Accept': 'application/atom+xml'},
        )
        .timeout(_requestTimeout);

    if (response.statusCode != 200) {
      throw const _UpdateCheckException('Unexpected response');
    }

    final release = GithubReleaseFeed.latest(response.body);
    if (release == null) {
      throw const _UpdateCheckException('No version found in release feed');
    }
    return release;
  }
}

class _UpdateCheckException implements Exception {
  const _UpdateCheckException(this.message);

  final String message;

  @override
  String toString() => 'Update check failed: $message';
}
