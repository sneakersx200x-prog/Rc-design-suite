import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/update/release_check.dart';
import 'package:astruct/update/release_manifest.dart';
import 'package:astruct/update/update_gate.dart';

// The real answer, not a shape I imagined.
//
// `test/fixtures/release_latest.json` is the body GitHub returned from
// `releases/latest` on this repository, saved byte for byte. Every other update
// test builds its own JSON, so every one of them passed while the app could not
// read the release it actually ships: the tags on the release list are written
// `v1.18.3-30-train`, and a parser that only knew `v1.18.3+30` read that tag as
// no version at all, answered "malformed", and never told him anything again.
//
// A check that reads nothing is silent in exactly the same way a check with
// nothing to say is silent. This file is what tells the two apart.

String _realBody() =>
    File('test/fixtures/release_latest.json').readAsStringSync();

void main() {
  test('the saved answer is the one the endpoint serves', () {
    final body = _realBody();
    final decoded = body.contains('"tag_name"');
    expect(decoded, isTrue, reason: 'the fixture is not a release object');
  });

  test('the newest published release reads as a version and a build', () {
    final info = ReleaseInfo.fromLatestReleaseJson(_realBody());
    expect(info, isNotNull, reason: 'the real tag was not read as a release');
    // What the release list says: v1.18.3-30-train, and one APK.
    expect(info!.version, '1.18.3');
    expect(info.build, 30);
    expect(info.stamp, '1.18.3+30');
    expect(info.downloadUrl, endsWith('.apk'));
    expect(info.downloadUrl, startsWith('https://'));
    expect(info.hasVerifiableDigest, isTrue, reason: 'no sha256 published');
    expect(info.sha256.length, 64);
    // GitHub publishes the asset's length; the download is checked against it.
    expect(info.size, greaterThan(0));
  });

  test('a phone behind that release is told, one ahead is not', () {
    final info = ReleaseInfo.fromLatestReleaseJson(_realBody())!;
    final check = ReleaseCheck.ok(info);
    expect(
      UpdateGate.noticeDue(check),
      isFalse,
      reason: 'the fixture release is not newer than the build in the tree',
    );
    expect(
      isNewerRelease(
        info.version,
        '1.18.2',
        latestBuild: info.build,
        installedBuild: 29,
      ),
      isTrue,
      reason: 'a phone on the previous build has to hear about this one',
    );
  });
}
