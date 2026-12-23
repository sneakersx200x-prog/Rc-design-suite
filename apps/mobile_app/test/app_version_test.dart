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
    expect(Ownership.version, startsWith('v1.12.2 (build 12) · '));
    expect(Ownership.plain, contains('ASTRUCT'));
  });
}
