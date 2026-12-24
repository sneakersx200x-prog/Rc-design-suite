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
      "browser_download_url": "https://github.com/sneakersx200x-prog/Rc-design-suite/releases/download/v1.13.0/ASTRUCT-v1.13.0.apk",
      "digest": "sha256:E363C13FE3A3723A6E6927F45D0A35955C343CDAEDF2AC665B76B7E27DDF314B"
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
    // GitHub publishes the digest with a prefix and in upper case; the app
    // compares it lower-case against what it hashed.
    expect(
      release.sha256,
      'e363c13fe3a3723a6e6927f45d0a35955c343cdaedf2ac665b76b7e27ddf314b',
    );
  });

  test('a release that publishes no digest leaves the hash empty', () {
    final body = _latest.replaceAll(RegExp(r',\s*"digest": "[^"]*"'), '');
    final release = ReleaseInfo.fromLatestReleaseJson(body);
    expect(release, isNotNull);
    expect(release!.sha256, isEmpty);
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

  test('a tag with no number in it is read from the title instead', () {
    // A tag like v1.18.0-rc1 has no readable version, and the release would go
    // out with the notice silenced for it. The title carries the same numbers.
    final body = _latest
        .replaceAll('"tag_name": "v1.13.0"', '"tag_name": "v1.13.0-rc1"')
        .replaceAll(
          '"name": "v1.13.0 (build 14)"',
          '"name": "ASTRUCT v1.14.0+15"',
        );
    final release = ReleaseInfo.fromLatestReleaseJson(body);
    expect(release, isNotNull);
    expect(release!.version, '1.14.0');
    expect(release.build, 15);
  });

  test('a release with no version in the tag or the title is no notice', () {
    final body = _latest
        .replaceAll('"tag_name": "v1.13.0"', '"tag_name": "nightly"')
        .replaceAll('"name": "v1.13.0 (build 14)"', '"name": "nightly build"');
    expect(ReleaseInfo.fromLatestReleaseJson(body), isNull);
  });

  test('a title with a year in it is not read as a version', () {
    final body = _latest
        .replaceAll('"tag_name": "v1.13.0"', '"tag_name": "release-2024"')
        .replaceAll(
          '"name": "v1.13.0 (build 14)"',
          '"name": "the 2024 release"',
        );
    expect(ReleaseInfo.fromLatestReleaseJson(body), isNull);
  });

  test('the build he has is not gated by the release it was made from', () {
    expect(isNewerRelease('1.12.3', '1.12.3'), isFalse);
    expect(isNewerRelease('1.12.2', '1.12.3'), isFalse);
    expect(isNewerRelease('1.13.0', '1.12.3'), isTrue);
  });

  test('the tag gives its version and its build apart', () {
    final release = ReleaseInfo.fromLatestReleaseJson(_latest);
    expect(release, isNotNull);
    expect(release!.version, '1.13.0');
    // Every release published so far carries no build in its tag, and must go
    // on reading exactly as it did.
    expect(release.build, isNull);
    expect(release.stamp, '1.13.0');
    expect(parseBuild('v1.13.0+14'), 14);
    expect(parseBuild('v1.13.0'), isNull);
    expect(parseBuild('v1.13.0+'), isNull);
    expect(tagVersion('v1.13.0+14'), '1.13.0');
  });

  test('a release a build ahead of the phone is newer', () {
    // The case this was written for: a phone on 1.17.0+21 and a release
    // tagged v1.17.0+22.
    expect(
      isNewerRelease('1.17.0', '1.17.0', latestBuild: 22, installedBuild: 21),
      isTrue,
    );
  });

  test('the same version and the same build is not newer', () {
    expect(
      isNewerRelease('1.17.0', '1.17.0', latestBuild: 22, installedBuild: 22),
      isFalse,
    );
  });

  test('an older release is never offered as a downgrade', () {
    expect(isNewerRelease('1.16.1', '1.17.0', installedBuild: 22), isFalse);
  });

  test('a phone on an older version still hears about a newer build', () {
    expect(
      isNewerRelease('1.17.0', '1.16.1', latestBuild: 22, installedBuild: 20),
      isTrue,
    );
  });

  test('a tag with no build is not newer than the same version', () {
    expect(isNewerRelease('1.17.0', '1.17.0'), isFalse);
  });

  test('a tag that drops the build cannot claim to be ahead', () {
    // A release tagged v1.17.0 has no build to compare, so it is build 0: it
    // says nothing to a phone that is on a build of the same version.
    expect(isNewerRelease('1.17.0', '1.17.0', installedBuild: 21), isFalse);
  });
}
