import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_version.dart';
import 'package:astruct/update/release_check.dart';
import 'package:astruct/update/release_manifest.dart';
import 'package:astruct/update/release_source.dart';
import 'package:astruct/update/update_gate.dart';

// A throwaway probe, not part of the suite: it asks the published release the
// question the app asks and prints the answers, so the report can say what the
// app itself decides rather than what a script decided about the app.

void main() {
  test('the live release, read by the app own code', () async {
    // The exact body GitHub returned for /releases/latest, captured live.
    final body = File('live_latest.json').readAsStringSync();
    final check = await checkForLatestRelease(
      fetch: (url, timeout) async => FetchBody.answer(body),
    );
    expect(
      check.isOk,
      isTrue,
      reason: 'the app could not read the live release',
    );
    final release = check.release!;
    // ignore: avoid_print
    print(
      'LIVE version=${release.version} build=${release.build} '
      'stamp=${release.stamp} digest=${release.hasVerifiableDigest} '
      'url=${release.downloadUrl}',
    );
    expect(release.version, '1.17.0');
    expect(release.build, 22);
    expect(release.hasVerifiableDigest, isTrue);
    expect(release.downloadUrl, endsWith('app-release.apk'));

    // The notice, for three phones.
    final forOld = isNewerRelease(
      release.version,
      '1.16.1',
      latestBuild: release.build,
      installedBuild: 20,
    );
    final forBehind = isNewerRelease(
      release.version,
      '1.17.0',
      latestBuild: release.build,
      installedBuild: 21,
    );
    final forSame = isNewerRelease(
      release.version,
      kAppVersion,
      latestBuild: release.build,
      installedBuild: kAppBuild,
    );
    // ignore: avoid_print
    print(
      'LIVE notice for 1.16.1+20=$forOld  for 1.17.0+21=$forBehind  '
      'for 1.17.0+22=$forSame',
    );
    // ignore: avoid_print
    print(
      'LIVE noticeDue on this build (${kAppVersion}+${kAppBuild}) = '
      '${UpdateGate.noticeDue(check)}',
    );
    expect(forOld, isTrue);
    expect(forBehind, isTrue);
    expect(forSame, isFalse);
    expect(UpdateGate.noticeDue(check), isFalse);
  });

  test('the app own socket against the live endpoint', () async {
    final check = await checkForLatestRelease();
    // ignore: avoid_print
    print(
      'SOCKET ok=${check.isOk} failure=${check.failure} '
      'version=${check.release?.version} build=${check.release?.build}',
    );
    expect(check.isOk, isTrue, reason: 'socket: ${check.failure}');
  });
}
