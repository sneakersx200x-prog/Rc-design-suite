import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_version.dart';

// A release number lives in two files and nowhere else: the constants the
// binary is built with, and the pubspec the build reads. Every screen derives
// its string from those constants, so a bump is one edit in each and nothing can
// go stale.
//
// This walks the source and fails when the literal shows up somewhere else. The
// failure it exists to stop is not a typo: it is a screen that keeps its own
// copy of the number, gets bumped in one place and not the other, and then a
// release goes out claiming a version it is not - which nobody can install over
// the real one, and nobody notices until the notice never comes.

void main() {
  test(
    'the version literal lives in the constants and the pubspec, nowhere else',
    () {
      final literal = kAppVersion;
      final offenders = <String>[];
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        // The constants file is where the literal belongs.
        if (entity.path.endsWith('app_version.dart')) continue;
        if (entity.readAsStringSync().contains(literal)) {
          offenders.add(entity.path);
        }
      }
      expect(
        offenders,
        isEmpty,
        reason:
            'these files carry their own copy of $literal instead of reading '
            'kAppVersion: $offenders',
      );
    },
  );

  test('the pubspec carries the same version and build', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final line = RegExp(
      r'^version:\s*(\S+)$',
      multiLine: true,
    ).firstMatch(pubspec)?.group(1);
    expect(line, '$kAppVersion+$kAppBuild');
  });
}
