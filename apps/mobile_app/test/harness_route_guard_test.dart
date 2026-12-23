// The harness route must not exist in a release build.
//
// `main.dart` can be opened straight on a named screen so a screenshot harness
// can capture it without a click. That is a development affordance, and a
// development affordance that ships is a back door: it would let anyone skip
// the splash and land inside the app from a URL.
//
// Two checks, because either alone can be fooled: the source says the branch is
// guarded by kReleaseMode, and the guard is the first statement in the function
// rather than something further down that a later edit could walk around.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final source = File('lib/main.dart').readAsStringSync();

  test('the harness route is guarded by kReleaseMode', () {
    expect(
      source.contains('import \'package:flutter/foundation.dart\' show kReleaseMode;'),
      isTrue,
      reason: 'the guard has to be the real constant, not a flag we set ourselves',
    );
    final start = source.indexOf('_harnessStart()');
    expect(start, greaterThan(0), reason: 'the function is named _harnessStart');
    final body = source.indexOf('{', start);
    final guard = source.indexOf('if (kReleaseMode) return null;', body);
    expect(guard, greaterThan(0), reason: 'the guard is in the function');
    final firstStatement = source.substring(body + 1, guard).trim();
    expect(
      firstStatement,
      isEmpty,
      reason:
          'the kReleaseMode guard must be the first thing the function does, so '
          'no later edit can run before it',
    );
  });

  test('nothing else in the app reads the route parameter', () {
    // One reader, in the entry point. A second reader somewhere else is how a
    // development affordance becomes a product feature.
    final offenders = <String>[];
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      if (f.path == 'lib/main.dart') continue;
      final text = f.readAsStringSync();
      if (text.contains("queryParameters['route']") ||
          text.contains('INSTINCT_ROUTE')) {
        offenders.add(f.path);
      }
    }
    expect(offenders, isEmpty, reason: 'only main.dart may read the route');
  });
}
