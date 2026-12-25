import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Android refuses to install an APK whose versionCode is lower than the one on
// the phone, and it treats an equal one as a reinstall of the same build. So a
// build published with a number that is not bigger than the last one is a build
// the man cannot take: the phone says "app not installed" and the update path
// stops there.
//
// The record below is the list of numbers that actually went out. The guard is
// the comparison: the number in pubspec has to be bigger than every published
// one except the newest, which is the one being published now.

/// One published build: its versionCode and the tag it went out under.
class PublishedBuild {
  const PublishedBuild(this.code, this.tag);
  final int code;
  final String tag;
}

List<PublishedBuild> readRecord(String path) {
  final builds = <PublishedBuild>[];
  for (final line in File(path).readAsLinesSync()) {
    final text = line.trim();
    if (text.isEmpty || text.startsWith('#')) continue;
    final parts = text.split(RegExp(r'\s+'));
    final code = int.tryParse(parts[0]);
    if (code == null) {
      fail('the record has a line whose first field is not a number: $text');
    }
    builds.add(PublishedBuild(code, parts.length > 3 ? parts[3] : ''));
  }
  return builds;
}

/// The versionCode in pubspec's `version: x.y.z+N` line.
int buildFromPubspec(String path) {
  for (final line in File(path).readAsLinesSync()) {
    if (!line.startsWith('version:')) continue;
    final value = line.substring('version:'.length).trim();
    final plus = value.indexOf('+');
    expect(
      plus,
      greaterThanOrEqualTo(0),
      reason: 'pubspec has no +build in "$value", so no versionCode is set',
    );
    final build = int.tryParse(value.substring(plus + 1).trim());
    expect(build, isNotNull, reason: 'the +build in "$value" is not a number');
    return build!;
  }
  fail('pubspec has no version: line');
}

void main() {
  test(
    'every published versionCode is strictly bigger than the one before',
    () {
      final builds = readRecord('tool/version_codes.txt');
      expect(builds.length, greaterThan(1), reason: 'the record is empty');
      for (var i = 1; i < builds.length; i++) {
        expect(
          builds[i].code,
          greaterThan(builds[i - 1].code),
          reason:
              '${builds[i].tag} is ${builds[i].code} and comes after '
              '${builds[i - 1].tag} at ${builds[i - 1].code}',
        );
      }
    },
  );

  test('the build in pubspec is not behind a published one', () {
    final builds = readRecord('tool/version_codes.txt');
    final mine = buildFromPubspec('pubspec.yaml');
    final highest = builds.map((b) => b.code).reduce((a, b) => a > b ? a : b);
    final newest = builds.last.code;
    expect(
      mine,
      greaterThanOrEqualTo(highest),
      reason: 'pubspec is +$mine and +$highest is already published',
    );
    expect(
      mine,
      anyOf(equals(newest), greaterThan(newest)),
      reason: 'pubspec is +$mine, behind the newest published +$newest',
    );
  });

  test('the guard reads the record it claims to read', () {
    // A guard that silently reads nothing passes everything. The record has to
    // carry the builds this app has actually published.
    final builds = readRecord('tool/version_codes.txt');
    expect(builds.map((b) => b.code), contains(33));
    expect(builds.map((b) => b.code), contains(32));
  });
}
