import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/update/release_manifest.dart';

// The update check is the one thing in the app that reads the network, and it
// must never be the reason a working build will not start. Everything that
// decides "is there a newer release" is here, so the decisions are tested
// without a network and without a phone.

const String _latest = '''
{
  "tag_name": "v1.13.0",
  "name": "v1.13.0 (build 14)",
  "body": "Build 14 of ASTRUCT.",
  "html_url": "https://github.com/sneakersx200x-prog/Rc-design-suite/releases/tag/v1.13.0",
  "draft": false,
  "prerelease": false,
  "assets": [
    {
      "name": "ASTRUCT-v1.13.0.apk",
      "browser_download_url": "https://github.com/sneakersx200x-prog/Rc-design-suite/releases/download/v1.13.0/ASTRUCT-v1.13.0.apk"
    }
  ]
}
''';

void main() {
  test('the newest release gives its version and its own APK', () {
    final release = ReleaseInfo.fromLatestReleaseJson(_latest);
    expect(release, isNotNull);
    expect(release!.version, '1.13.0');
    expect(release.downloadUrl, endsWith('ASTRUCT-v1.13.0.apk'));
    expect(release.downloadUrl, startsWith('https://'));
    expect(release.notes, contains('Build 14'));
  });

  test('a release with no APK is not an update the app can offer', () {
    final body = _latest.replaceAll('.apk', '.txt');
    expect(ReleaseInfo.fromLatestReleaseJson(body), isNull);
  });

  test('a download that is not https is refused', () {
    final body = _latest.replaceAll('https://github.com', 'http://github.com');
    expect(ReleaseInfo.fromLatestReleaseJson(body), isNull);
  });

  test('a body that is not the release JSON is silence, not a gate', () {
    expect(ReleaseInfo.fromLatestReleaseJson('not json at all'), isNull);
    expect(ReleaseInfo.fromLatestReleaseJson('[]'), isNull);
    expect(ReleaseInfo.fromLatestReleaseJson('{"tag_name": "latest"}'), isNull);
  });

  test('versions compare as numbers, not as text', () {
    expect(compareVersions('1.12.10', '1.12.9'), greaterThan(0));
    expect(compareVersions('v1.13.0', '1.12.3'), greaterThan(0));
    expect(compareVersions('1.13', '1.13.0'), 0);
    expect(compareVersions('1.12.3+13', '1.12.3'), 0);
    expect(compareVersions('1.12.2', '1.12.3'), lessThan(0));
  });

  test('a number the app cannot read never gates anything', () {
    expect(compareVersions('nightly', '1.12.3'), 0);
    expect(isNewerRelease('nightly', '1.12.3'), isFalse);
  });

  test('the build he has is not gated by the release it was made from', () {
    expect(isNewerRelease('1.12.3', '1.12.3'), isFalse);
    expect(isNewerRelease('1.12.2', '1.12.3'), isFalse);
    expect(isNewerRelease('1.13.0', '1.12.3'), isTrue);
  });
}
