import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/update/release_manifest.dart';

// The tags this repository actually publishes, read by the code that has to
// read them.
//
// Two shapes are on the release list and both are live: `v1.18.1+27`, the
// build after a plus, and `v1.18.3-30-train`, the build after the version and
// the branch the APK was built from. The second shape arrived on 25 Dec and the
// parser read it as no version at all - so the newest release answered
// "malformed", the notice never came, and nothing anywhere said so.
//
// The names below are the published tags, in the order the release list holds
// them. A change that stops reading one of them fails here rather than going
// quiet on his phone.

/// tag, the version it names, the build it names (null when it names none).
const List<(String, String, int?)> _published = [
  ('v1.18.3-30-train', '1.18.3', 30),
  ('v1.18.3-29-train', '1.18.3', 29),
  ('v1.18.1+27', '1.18.1', 27),
  ('v1.18.0+26', '1.18.0', 26),
  ('v1.17.0+22', '1.17.0', 22),
  ('v1.16.1', '1.16.1', null),
  ('v1.15.0', '1.15.0', null),
  ('v1.13.0', '1.13.0', null),
];

void main() {
  test('every tag published on the repository reads', () {
    for (final (tag, version, build) in _published) {
      expect(tagVersion(tag), version, reason: 'version of $tag');
      expect(parseBuild(tag), build, reason: 'build of $tag');
      expect(
        parseVersion(tag),
        version.split('.').map(int.parse).toList(),
        reason: 'numbers of $tag',
      );
    }
  });

  test('a tag with no number in it is not a release', () {
    for (final tag in <String>['', 'v', 'latest', 'release-train', 'v-train']) {
      expect(parseVersion(tag), isNull, reason: tag);
      expect(parseBuild(tag), isNull, reason: tag);
    }
  });

  test('a branch name is not read as a build', () {
    // Only a number counts. `-train` is where the APK came from, not a build.
    expect(parseBuild('v1.18.3-train'), isNull);
    expect(parseBuild('v1.18.3-preview'), isNull);
  });

  test('the newer build of one version is newer, in the published shape', () {
    // The decision the release list is read for, on the tags as they are
    // written: a phone on build 29 has to hear about build 30.
    expect(
      isNewerRelease(
        tagVersion('v1.18.3-30-train'),
        '1.18.3',
        latestBuild: parseBuild('v1.18.3-30-train'),
        installedBuild: 29,
      ),
      isTrue,
    );
    expect(
      isNewerRelease(
        tagVersion('v1.18.3-30-train'),
        '1.18.3',
        latestBuild: parseBuild('v1.18.3-30-train'),
        installedBuild: 30,
      ),
      isFalse,
    );
  });
}
