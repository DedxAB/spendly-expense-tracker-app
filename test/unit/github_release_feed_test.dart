import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/features/app_update/app_update_constants.dart';
import 'package:spendly/features/app_update/data/github_release_feed.dart';

void main() {
  group('GithubReleaseFeed.latest', () {
    test('reads the newest entry from the Atom feed', () {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <entry>
    <title>Spendly v1.10.0</title>
    <link rel="alternate" type="text/html"
      href="https://github.com/DedxAB/spendly-expense-tracker-app/releases/tag/1.10.0"/>
  </entry>
  <entry>
    <title>Spendly v1.9.0</title>
    <link rel="alternate" type="text/html"
      href="https://github.com/DedxAB/spendly-expense-tracker-app/releases/tag/1.9.0"/>
  </entry>
</feed>
''';

      final release = GithubReleaseFeed.latest(xml);

      expect(release, isNotNull);
      expect(release!.version, '1.10.0');
      expect(
        release.url,
        'https://github.com/DedxAB/spendly-expense-tracker-app/releases/tag/1.10.0',
      );
    });

    test('falls back to the release link when the title has no version', () {
      const xml = '''
<feed>
  <entry>
    <title>Latest release</title>
    <link rel="alternate" href="https://github.com/DedxAB/spendly-expense-tracker-app/releases/tag/2.4.1"/>
  </entry>
</feed>
''';

      final release = GithubReleaseFeed.latest(xml);

      expect(release!.version, '2.4.1');
    });

    test('falls back to the releases page when the entry has no link', () {
      const xml = '''
<feed>
  <entry>
    <title>Spendly v1.10.0</title>
  </entry>
</feed>
''';

      final release = GithubReleaseFeed.latest(xml);

      expect(release!.version, '1.10.0');
      expect(release.url, AppUpdateConstants.releasesPageUrl);
    });

    test('returns null for an empty or malformed feed', () {
      expect(GithubReleaseFeed.latest('<feed></feed>'), isNull);
      expect(GithubReleaseFeed.latest('not xml'), isNull);
    });
  });
}
