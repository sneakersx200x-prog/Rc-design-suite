import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The twelve sites citecheck named, one assertion each, in the shape
// pending_citation_test.dart uses: the number the print does not carry is gone
// from the file, and the clause that replaced it is there. The gate itself is
// run at the end, because a file-level string check can pass while the list the
// gate reads still names something else.
//
// What each site was, and what it became:
//
//   column_engine.dart 203/208/213/218     6-4-2-1..4   -> 6-4-2 · ١..٤
//   column_screen.dart 800/802/804/806     6-4-2-1..4   -> the same four keys
//     (that repair came in on train as 70c096d8; the case below guards it)
//   walls_engine.dart 213                  6-6-8-2-3    -> no number, subject only
//   walls_engine.dart 216                  6-8-2-3-6    -> 6-9-5, p.6-97
//   pile_cap_engine.dart 860/1080          7-3-7-1      -> 7-3-3-1
//   report/combined_footing_pdf.dart 454   7-3-7-1      -> 7-3-3-1
//   report/pile_cap_pdf.dart 605           7-3-7-1      -> 7-3-3-1
//   l10n.dart 929/1123 (key and value)     7-3-7-1      -> 7-3-3-1
//   footing_engine.dart 671                6-7-1-3      -> no number, rule kept

String _read(String path) => File('lib/$path').readAsStringSync();

void main() {
  test('the four brace conditions cite 6-4-2, not a sub-clause it does not '
      'print', () {
    final engine = _read('column_engine.dart');
    final screen = _read('column_screen.dart');
    for (final n in ['6-4-2-1', '6-4-2-2', '6-4-2-3', '6-4-2-4']) {
      expect(engine.contains(n), isFalse, reason: 'column_engine cites $n');
      expect(screen.contains(n), isFalse, reason: 'column_screen cites $n');
    }
    // The clause the contents page does list, with the item beside it and
    // separated from it - 6-4-2 followed by the item, not 6-4-2 hyphen item.
    expect(engine, contains("code: '6-4-2 · ١',"));
    expect(engine, contains("code: '6-4-2 · ٤',"));
    expect(engine, contains("code: '6-4-2 · و',"));
    // The switch is keyed on the same string the row shows, so a row and its
    // case cannot drift apart, and nothing on the screen prints a number the
    // index lacks.
    expect(screen, contains("case '6-4-2 · ١':"));
    expect(screen, contains("case '6-4-2 · ٤':"));
  });

  test('the walls ductile-shear note carries no clause number it cannot '
      'point at', () {
    final walls = _read('walls_engine.dart');
    expect(
      walls.contains('6-6-8-2-3'),
      isFalse,
      reason: 'chapter 6-6 has only 6-6-1 and 6-6-2',
    );
    expect(
      walls.contains('6-8-2-2-3'),
      isFalse,
      reason:
          'that is the column hoop clause; a walls file must not cite it, '
          'or a wall rule reads as a column one',
    );
    expect(
      walls.contains('6-8-2-3-6'),
      isFalse,
      reason: '6-8-2-3 has three sub-clauses under it, not six',
    );
    // What the note says instead. CHANGED 2026-12-24: this test used to demand
    // 6-9-5 and p.6-97, the joint clause the walls file named when the column
    // hoop number was taken off it. The walls engine no longer applies a joint
    // clause at all - its ductile-shear note is the wall shear clause 6-8-3-5 -
    // so demanding a joint number here asked the file to carry a citation for
    // work it does not do. What is checked instead is the clause it does apply
    // and the two conditions that clause prints, read on printed p.6-93
    // (PDF 286) on 2026-12-24: item (ب) «مرة وربع» on the seismic shear demand,
    // and item (ج) dropping the concrete only below 0.05 f_cu A_c.
    expect(walls, contains('6-8-3-5'));
    expect(walls, contains('p.6-93'));
    expect(walls, contains('0.05 f_cu A_c'));
    expect(walls, contains('one and a quarter'));
  });

  test('the clear-spacing floor is 7-3-3-1 everywhere it is named', () {
    for (final name in [
      'pile_cap_engine.dart',
      'report/combined_footing_pdf.dart',
      'report/pile_cap_pdf.dart',
      'l10n.dart',
    ]) {
      expect(
        _read(name).contains('7-3-7-1'),
        isFalse,
        reason: '$name cites a transposition of 7-3-3-1',
      );
      expect(
        _read(name).contains('7-3-3-1'),
        isTrue,
        reason: '$name should cite 7-3-3-1 instead',
      );
    }
    // The Arabic dictionary row carries it too, key and value: a key corrected
    // without its value leaves the screen printing the dead number.
    expect(_read('l10n.dart'), contains('٧-٣-٣-١'));
    expect(_read('l10n.dart').contains('٧-٣-٧-١'), isFalse);
  });

  test('the footing minimum steel states the rule without a clause number', () {
    final footing = _read('footing_engine.dart');
    expect(
      footing.contains('6-7-1-3'),
      isFalse,
      reason: '6-7-1 has no numbered sub-clauses; the contents go to 6-7-2',
    );
    // The shrinkage-and-temperature rule is still applied and still says so;
    // only the number it cannot point at is gone. CHANGED 2026-12-24: the
    // expectation was '0.10%' and the file writes '0.10 %', with the space the
    // printed page uses - the test was failing on the spacing, not on a missing
    // rule, which is the kind of red that trains a reader to ignore red.
    expect(footing, contains('0.10 %'));
    expect(footing, contains('p.6-69'));
  });

  test(
    'citecheck is green: no site names a clause the print does not carry',
    () {
      final r = Process.runSync('python3', ['tool/citecheck.py']);
      final out = '${r.stdout}${r.stderr}';
      expect(out.contains('WRONG'), isFalse, reason: out);
      expect(out.contains('NEW '), isFalse, reason: out);
      expect(out.contains('GREW'), isFalse, reason: out);
      expect(out.contains('GONE'), isFalse, reason: out);
      expect(r.exitCode, 0, reason: out);
    },
  );
}
