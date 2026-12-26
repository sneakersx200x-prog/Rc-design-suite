// Every wait has a way out.
//
// A screen that waits on a future and never asks whether it failed leaves the
// reader on a spinner for ever, and a spinner says "wait" with no end to it.
// An error message at least tells him what to do. The projects list sat behind
// exactly that shape of wait: a read that never returned would have turned
// under him with no timeout and no failure state.
//
// This is a source-level guard: it reads lib/ and fails on the shapes that
// cannot end. It is deliberately blunt - a file that builds a Future and never
// mentions hasError cannot have an error branch - and it names every file it
// fails on, so the list is the work.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

List<File> _sources() {
  final root = Directory('lib');
  return root
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();
}

void main() {
  test('no FutureBuilder or StreamBuilder without an error branch', () {
    final offenders = <String>[];
    for (final f in _sources()) {
      final src = f.readAsStringSync();
      final builds =
          src.contains('FutureBuilder') || src.contains('StreamBuilder');
      if (!builds) continue;
      if (!src.contains('hasError')) offenders.add(f.path);
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'these files build a future or a stream and never ask whether it '
          'failed, so a failure leaves the screen on a spinner for ever:\n'
          '${offenders.join('\n')}',
    );
  });

  test('no spinner without a deadline or an error branch beside it', () {
    final offenders = <String>[];
    for (final f in _sources()) {
      final src = f.readAsStringSync();
      if (!src.contains('CircularProgressIndicator')) continue;
      final hasWayOut = src.contains('.timeout(') || src.contains('hasError');
      if (!hasWayOut) offenders.add(f.path);
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'these files draw a spinner and have neither a timeout nor an error '
          'branch, so a read that hangs turns for ever:\n'
          '${offenders.join('\n')}',
    );
  });

  test('every store read carries a timeout', () {
    final offenders = <String>[];
    for (final f in _sources()) {
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (!line.contains('await ') || !line.contains('store.')) continue;
        final end = i + 3 > lines.length ? lines.length : i + 3;
        final window = lines.sublist(i, end).join(' ');
        if (!window.contains('.timeout(')) {
          offenders.add('${f.path}:${i + 1}: ${line.trim()}');
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'these store reads have no deadline, so a store that stops answering '
          'stops the screen:\n${offenders.join('\n')}',
    );
  });
}
