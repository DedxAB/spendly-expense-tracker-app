import 'package:spendly/core/utils/app_version.dart';
import 'package:spendly/features/app_update/app_update_constants.dart';

class GithubRelease {
  const GithubRelease({required this.version, required this.url});

  final String version;
  final String url;
}

/// Minimal parser for GitHub's `releases.atom` feed.
///
/// The feed is public and ordered newest-first, so only the first `<entry>` is
/// needed. Keeping this pure makes the tag/version parsing testable without a
/// network call.
class GithubReleaseFeed {
  const GithubReleaseFeed._();

  static GithubRelease? latest(String xml) {
    final entry = RegExp(r'<entry>([\s\S]*?)</entry>').firstMatch(xml);
    if (entry == null) return null;

    final body = entry.group(1)!;
    final link = RegExp(r'<link[^>]*href="([^"]+)"').firstMatch(body)?.group(1);
    final title = RegExp(
      r'<title>([\s\S]*?)</title>',
    ).firstMatch(body)?.group(1);

    final version = AppVersion.extract(title) ?? AppVersion.extract(link);
    if (version == null) return null;

    return GithubRelease(
      version: version,
      url: link ?? AppUpdateConstants.releasesPageUrl,
    );
  }
}
