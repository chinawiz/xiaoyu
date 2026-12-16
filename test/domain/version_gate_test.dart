import 'package:flutter_test/flutter_test.dart';
import 'package:xiaoyu/domain/version_gate.dart';

void main() {
  group('compareVersions', () {
    test('equal versions compare as zero', () {
      expect(compareVersions('1.2.3', '1.2.3'), 0);
    });

    test('a missing tail counts as zeros', () {
      expect(compareVersions('1.2', '1.2.0'), 0);
      expect(compareVersions('1.0.0.0', '1'), 0);
    });

    test('segments compare by number, not by text', () {
      expect(compareVersions('1.10.0', '1.9.9'), isPositive);
      expect(compareVersions('1.9.9', '1.10.0'), isNegative);
      expect(compareVersions('2.0', '1.99.99'), isPositive);
    });

    test('leading zeros do not change a segment', () {
      expect(compareVersions('01.02.03', '1.2.3'), 0);
    });

    test('the first differing segment decides', () {
      expect(compareVersions('1.2.4', '1.2.3'), isPositive);
      expect(compareVersions('0.1.0', '0.2.0'), isNegative);
    });

    for (final bad in [
      '',
      'beta',
      '1..2',
      '.5',
      '1.2.',
      '1.2.x',
      '1.2-beta',
      'v1.2.3',
      '-1.0',
      '1.2.3 ',
      '999999999999999999999999',
    ]) {
      test('a version nobody can read throws: "$bad"', () {
        expect(() => compareVersions(bad, '1.0.0'), throwsFormatException);
        expect(() => compareVersions('1.0.0', bad), throwsFormatException);
      });
    }
  });

  group('tryParseVersion', () {
    test('a segment no integer of this build can hold is not readable', () {
      expect(tryParseVersion('999999999999999999999999'), isNull);
      expect(tryParseVersion('1.999999999999999999999999'), isNull);
      expect(tryParseVersion('999999999999999999999999.0.1'), isNull);
    });
  });

  group('updateVerdict', () {
    test('a build at or above both thresholds is left alone', () {
      expect(
        updateVerdict(
          current: '0.1.0',
          minVersion: '0.1.0',
          forceUpdateVersion: '0.1.0',
        ),
        UpdateVerdict.none,
      );
      expect(
        updateVerdict(
          current: '0.2.0',
          minVersion: '0.1.0',
          forceUpdateVersion: '0.1.0',
        ),
        UpdateVerdict.none,
      );
    });

    test('below the minimum but not the forced version is a suggestion', () {
      expect(
        updateVerdict(
          current: '0.1.0',
          minVersion: '0.2.0',
          forceUpdateVersion: '0.0.0',
        ),
        UpdateVerdict.suggested,
      );
    });

    test('below the forced version is forced, even when below both', () {
      expect(
        updateVerdict(
          current: '0.1.0',
          minVersion: '0.2.0',
          forceUpdateVersion: '0.1.5',
        ),
        UpdateVerdict.forced,
      );
    });

    test('a threshold of 0.0.0 restricts nobody', () {
      expect(
        updateVerdict(
          current: '0.0.1',
          minVersion: '0.0.0',
          forceUpdateVersion: '0.0.0',
        ),
        UpdateVerdict.none,
      );
    });

    test('a build whose version cannot be read is never gated', () {
      for (final unreadable in ['', 'beta', '1.x']) {
        expect(
          updateVerdict(
            current: unreadable,
            minVersion: '9.0.0',
            forceUpdateVersion: '9.9.9',
          ),
          UpdateVerdict.none,
          reason: '"$unreadable" cannot be placed against a threshold',
        );
      }
    });

    test('a threshold the service sent unreadable restricts nobody', () {
      expect(
        updateVerdict(
          current: '0.1.0',
          minVersion: '',
          forceUpdateVersion: 'soon',
        ),
        UpdateVerdict.none,
      );
    });

    test('one readable threshold still acts on its own', () {
      expect(
        updateVerdict(
          current: '0.1.0',
          minVersion: 'not.a.version',
          forceUpdateVersion: '0.2.0',
        ),
        UpdateVerdict.forced,
      );
      expect(
        updateVerdict(
          current: '0.1.0',
          minVersion: '0.2.0',
          forceUpdateVersion: '',
        ),
        UpdateVerdict.suggested,
      );
    });

    test('a threshold beyond any integer of this build restricts nobody', () {
      expect(
        updateVerdict(
          current: '0.1.0',
          minVersion: '999999999999999999999999',
          forceUpdateVersion: '0.0.0',
        ),
        UpdateVerdict.none,
      );
      expect(
        updateVerdict(
          current: '0.1.0',
          minVersion: '0.0.0',
          forceUpdateVersion: '999999999999999999999999',
        ),
        UpdateVerdict.none,
      );
    });

    test('a build whose own version overflows is never gated', () {
      expect(
        updateVerdict(
          current: '999999999999999999999999.0',
          minVersion: '9.0.0',
          forceUpdateVersion: '9.9.9',
        ),
        UpdateVerdict.none,
      );
    });
  });
}
