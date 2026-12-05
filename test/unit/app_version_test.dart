import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/utils/app_version.dart';
import 'package:spendly/features/app_update/domain/entities/app_update_info.dart';

void main() {
  group('AppVersion.extract', () {
    test('reads versions from release titles and links', () {
      expect(AppVersion.extract('Spendly v1.9.0'), '1.9.0');
      expect(
        AppVersion.extract(
          'https://github.com/DedxAB/spendly-expense-tracker-app/releases/tag/1.10.0',
        ),
        '1.10.0',
      );
      expect(AppVersion.extract('v2'), '2');
      expect(AppVersion.extract('no version here'), isNull);
      expect(AppVersion.extract(null), isNull);
    });
  });

  group('AppVersion.compare', () {
    test('compares numeric segments, not strings', () {
      expect(AppVersion.compare('1.10.0', '1.9.0'), greaterThan(0));
      expect(AppVersion.compare('1.9.0', '1.10.0'), lessThan(0));
      expect(AppVersion.compare('1.9.0', '1.9.0'), 0);
      expect(AppVersion.compare('2.0.0', '1.99.99'), greaterThan(0));
    });

    test('ignores prefixes, build metadata, and missing segments', () {
      expect(AppVersion.compare('v1.9.0', '1.9.0'), 0);
      expect(AppVersion.compare('1.9', '1.9.0'), 0);
      expect(AppVersion.compare('1.9.0+13', '1.9.0+12'), 0);
    });
  });

  group('AppVersion.isNewer', () {
    test('only true when the candidate is newer', () {
      expect(AppVersion.isNewer('1.10.0', '1.9.0'), isTrue);
      expect(AppVersion.isNewer('1.9.0', '1.9.0'), isFalse);
      expect(AppVersion.isNewer('1.8.9', '1.9.0'), isFalse);
    });
  });

  group('AppUpdateInfo', () {
    test('prompts for a newer release', () {
      const info = AppUpdateInfo(
        currentVersion: '1.9.0',
        latestVersion: '1.10.0',
        releaseUrl: 'https://example.com/releases/tag/1.10.0',
      );

      expect(info.hasUpdate, isTrue);
      expect(info.isSkipped, isFalse);
      expect(info.shouldPrompt, isTrue);
    });

    test('does not prompt for a skipped release', () {
      const info = AppUpdateInfo(
        currentVersion: '1.9.0',
        latestVersion: '1.10.0',
        skippedVersion: '1.10.0',
      );

      expect(info.hasUpdate, isTrue);
      expect(info.isSkipped, isTrue);
      expect(info.shouldPrompt, isFalse);
    });

    test('does not prompt when up to date or the check failed', () {
      const upToDate = AppUpdateInfo(
        currentVersion: '1.10.0',
        latestVersion: '1.9.0',
      );
      const failed = AppUpdateInfo(currentVersion: '1.9.0', failed: true);

      expect(upToDate.shouldPrompt, isFalse);
      expect(failed.shouldPrompt, isFalse);
    });
  });
}
