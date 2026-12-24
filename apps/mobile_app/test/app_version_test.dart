import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_version.dart';
import 'package:astruct/ownership.dart';

// The number he reads on screen must be the number the APK was built with, so
// a defect report names a build rather than "the latest one". If these drift,
// the test fails instead of the version lying to him.
void main() {
  test('the version on screen is the version in pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final line = RegExp(
      r'^version:\s*(\S+)$',
      multiLine: true,
    ).firstMatch(pubspec)?.group(1);
    expect(line, isNotNull, reason: 'pubspec.yaml has a version line');
    expect(line, '$kAppVersion+$kAppBuild');
  });

  test('the notice carries the version in the words he reads', () {
    // The stamp names the version, the build and the commit it was built from,
    // so a screenshot of his screen identifies the binary on it.
    // Read from the constants, not a copy of them: a literal here has to be
    // edited on every release, and the one time it is forgotten the test says
    // the binary lies when it does not.
    expect(
      Ownership.version,
      startsWith('v$kAppVersion (build $kAppBuild) · '),
    );
    expect(Ownership.plain, contains('52022085'));
  });
}
