import 'package:spendly/core/utils/app_version.dart';

/// Result of checking GitHub Releases for a newer Spendly build.
class AppUpdateInfo {
  const AppUpdateInfo({
    required this.currentVersion,
    this.latestVersion,
    this.releaseUrl,
    this.skippedVersion,
    this.checkedAt,
    this.failed = false,
  });

  /// The version installed on this device.
  final String currentVersion;

  /// The newest version found on the release feed, if any.
  final String? latestVersion;

  /// Human-readable release page for downloading the new APK.
  final String? releaseUrl;

  /// A version the user explicitly dismissed, so we stop prompting for it.
  final String? skippedVersion;

  /// When the check last completed.
  final DateTime? checkedAt;

  /// True when the network/feed check failed. Cached data may still be used.
  final bool failed;

  /// Whether a newer version than [currentVersion] exists.
  bool get hasUpdate =>
      latestVersion != null &&
      AppVersion.isNewer(latestVersion!, currentVersion);

  /// Whether the user already dismissed this exact release.
  bool get isSkipped => hasUpdate && latestVersion == skippedVersion;

  /// Whether the banner / prompt should be shown.
  bool get shouldPrompt => hasUpdate && !isSkipped;

  AppUpdateInfo copyWith({
    String? currentVersion,
    String? latestVersion,
    String? releaseUrl,
    String? skippedVersion,
    DateTime? checkedAt,
    bool? failed,
  }) {
    return AppUpdateInfo(
      currentVersion: currentVersion ?? this.currentVersion,
      latestVersion: latestVersion ?? this.latestVersion,
      releaseUrl: releaseUrl ?? this.releaseUrl,
      skippedVersion: skippedVersion ?? this.skippedVersion,
      checkedAt: checkedAt ?? this.checkedAt,
      failed: failed ?? this.failed,
    );
  }
}
