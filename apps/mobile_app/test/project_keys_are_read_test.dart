import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// A test that writes a key the app never reads proves nothing, and it proves it
// quietly.
//
// Nine test files wrote the grades into 'model' after the app had moved them to
// 'slab'. Every one of them kept passing: the schedule printed its no-materials
// set, the assertions were about something else, and the suite was quieter than
// it looked for as long as that key was dead. This is the same shape as
// l10n_keys_test - pull the literal out of the call and check the other side
// knows it - applied to the project store.
//
// It reads both sides as text, and that is the source of every hole it has:
// a key read through a variable is invisible to it, a key read from the wrong
// module passes it, and intent is not in the text at all - which is why the
// deliberate writes below need their own list. All three are named rather than
// papered over: a guard that guesses is worse than a guard with a hole it says
// out loud, and a guard that fails on live code gets switched off within a
// week.

/// Every `('module', 'key')` pair the tests write into the project store.
Set<String> _writtenPairs(String source) {
  final out = <String>{};
  final re = RegExp(
    r"""(?:setValue|touch)\(\s*'([a-zA-Z0-9_]+)'\s*,\s*'([a-zA-Z0-9_]+)'""",
  );
  for (final m in re.allMatches(source)) {
    out.add("${m.group(1)}|${m.group(2)}");
  }
  return out;
}

/// Every key `lib/` names as a literal, whichever module it is read from.
///
/// A key is read through a variable as often as through a pair: the loads
/// screen walks its seven inputs and asks `hasInput('loads', key)`, so a guard
/// that demanded the pair would call `loads|finishes` dead while the app reads
/// it on every frame. The hole that leaves is named here: a key that is read
/// from another module passes this guard. That is the price of not failing on
/// nineteen live keys.
Set<String> _namedKeys(String source) {
  final out = <String>{};
  final re = RegExp(r"'([a-zA-Z0-9_]+)'");
  for (final m in re.allMatches(source)) {
    out.add(m.group(1)!);
  }
  return out;
}

/// The dead keys the suite has today, by name, so the guard starts green and
/// can only shrink.
///
/// Each one is a test writing a key the app does not read: `model|designLoadKnm2`
/// is the design load the model now computes from its loads and no longer
/// stores, and the two cover keys are ones the cover module reads under another
/// name. They are listed rather than deleted, because a key that is written and
/// not read is a finding, and the finding is the point. The list only shrinks:
/// a pair that is fixed and left here fails as a stale entry.
/// Keys a test writes **on purpose**, to prove the app does not pick them up.
///
/// These are the opposite fact from [_knownDead] and the text cannot tell them
/// apart: one is a test writing a number nothing reads, the other is a test
/// writing a number the app must ignore. `cover_drift_test` writes a stale beam
/// width and a stale `beamContinuous` from an older project, then asserts the
/// cover check still reads the model's own width and the frame's own continuity:
/// «a stale value from an older project must not survive into the verdict».
/// Deleting the write would delete the only test holding that drift shut.
const _deliberateWrites = {
  'test/cover_drift_test.dart: cover|beamWidth':
      'a stale project value the cover check must ignore',
  'test/cover_drift_test.dart: cover|beamContinuous':
      'a stale project value the cover check must ignore',
};

const _knownDead = {
  'test/zzz_memory_test.dart: schedule|rows',
  // `test/zzz_timings_test.dart: beams|lines` was here, and it had to go: the
  // timing test writes a hundred and twenty beam lines to measure a save, and
  // nothing in the app reads them - but the word 'lines' is now a key in
  // lib/report/doc_l10n.dart, so the text scan counts the pair as read. That is
  // the hole this guard names in its own header - a key read from the wrong
  // module passes it - showing up the other way round, and the entry failed as
  // stale for a reason that has nothing to do with the app.
};

void main() {
  test('every project key a test writes is a key the app reads', () {
    final lib = StringBuffer();
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is File && f.path.endsWith('.dart')) {
        lib.write(f.readAsStringSync());
        lib.write('\n');
      }
    }
    final named = _namedKeys(lib.toString());

    final written = <String, String>{};
    for (final f in Directory('test').listSync(recursive: true)) {
      if (f is File && f.path.endsWith('.dart')) {
        for (final p in _writtenPairs(f.readAsStringSync())) {
          written.putIfAbsent(p, () => f.path);
        }
      }
    }

    // The guard has to be able to fail: a pair lib/ names must pass, and the
    // dead key this test was written for must not be in the app.
    expect(named, contains('fcu'), reason: 'the guard reads lib/ at all');

    final dead = [
      for (final e in written.entries)
        if (!named.contains(e.key.split('|')[1])) '${e.value}: ${e.key}',
    ]..sort();
    // ignore: avoid_print
    print('checked ${written.length} written pairs, ${dead.length} dead');
    final fresh = dead
        .where(
          (d) => !_knownDead.contains(d) && !_deliberateWrites.containsKey(d),
        )
        .toList();
    final stale = _knownDead.where((k) => !dead.contains(k)).toList();
    expect(
      fresh,
      isEmpty,
      reason: 'written by a test, never read: ${fresh.join(', ')}',
    );
    expect(
      stale,
      isEmpty,
      reason: 'fixed and still listed: ${stale.join(', ')}',
    );
  });
}
