import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_identity.dart';
import 'package:astruct/ownership.dart';

// The name has moved twice. He chose «Monsha» on 20 December, and on 24 December,
// looking at build 22 on his phone, he said: «رجع اسم التطبيق ASTRUCT و متغيرهوش
// هو دا الاسم الاساسي» — put it back to ASTRUCT, that is the base name, do not
// change it again.
//
// A comment cannot stop a third move and neither can a careful grep: the last
// time this was checked the count came back zero and the phone still said Monsha,
// because the check looked at the wrong paths. This walks the files that reach a
// person — the Dart under lib/, the launcher manifest, the pubspec, the assets —
// and fails on the old name in any casing.

const String _old = 'monsha';

Iterable<File> _files() sync* {
  for (final dir in ['lib', 'assets']) {
    final d = Directory(dir);
    if (!d.existsSync()) continue;
    for (final f in d.listSync(recursive: true).whereType<File>()) {
      if (f.path.endsWith('.dart') ||
          f.path.endsWith('.json') ||
          f.path.endsWith('.yaml') ||
          f.path.endsWith('.txt') ||
          f.path.endsWith('.html')) {
        yield f;
      }
    }
  }
  for (final path in [
    'android/app/src/main/AndroidManifest.xml',
    'pubspec.yaml',
  ]) {
    final f = File(path);
    if (f.existsSync()) yield f;
  }
}

void main() {
  test('the app calls itself ASTRUCT', () {
    expect(kAppName, 'ASTRUCT');
    expect(Ownership.productLine, startsWith('ASTRUCT'));
  });

  test('the old name is nowhere a person can read it', () {
    final hits = <String>[];
    for (final f in _files()) {
      // app_identity.dart carries the history on purpose: it is the record of
      // what he asked for and when, and a record that deletes itself is how the
      // next person repeats the mistake.
      if (f.path.endsWith('lib/app_identity.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].toLowerCase().contains(_old)) {
          hits.add('${f.path}:${i + 1}');
        }
      }
    }
    expect(hits, isEmpty, reason: 'the old name is still printed here: $hits');
  });
}
