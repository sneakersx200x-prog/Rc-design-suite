// The stiffness line: what the joint moments were solved on.
//
// Three sentences, and each is pinned for the reason it exists:
//
//   - the report's, which says the moments belong to this stiffness and to no
//     other, so a reader knows why the number is on the page;
//   - the project's own, which must not be described by the clause's defaults -
//     a project may declare its own stiffness, and a sentence that printed 0.70
//     over a frame solved on 0.60 would describe a different analysis;
//   - the card's, which sits under the moments it describes.
//
// The numbers come from the project, so they are checked against a project that
// declares its own rather than only against the defaults.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/frame3_for_model.dart';
import 'package:astruct/stiffness_note_text.dart';

void main() {
  test('the clause line names the clause, the factors and A_eff', () {
    final line = stiffnessLineFor(
      0.70,
      0.50,
      clauseColumn: kColumnStiffnessFactor,
      clauseBeam: kBeamStiffnessFactor,
    );
    expect(line, contains('8-7-1'));
    expect(line, contains('columns 0.70 Ig'));
    expect(line, contains('beams 0.50 Ig'));
    expect(line, contains('A_g'));
    // The sentence that tells him why the stiffness is on the page at all.
    expect(
      line,
      contains('A frame on the uncracked section puts a different moment'),
    );
    // And it must not claim more analysis than happened: no "space frame".
    expect(line.toLowerCase(), isNot(contains('space frame')));
  });

  test('a project with its own stiffness is described by its own numbers', () {
    final line = stiffnessLineFor(
      0.60,
      0.45,
      clauseColumn: kColumnStiffnessFactor,
      clauseBeam: kBeamStiffnessFactor,
    );
    expect(line, contains('declares its own stiffness'));
    expect(line, contains('columns 0.60 Ig'));
    expect(line, contains('beams 0.45 Ig'));
    expect(line, contains('defaults are 0.70 and 0.50'));
    expect(line, contains('moves every joint moment'));
  });

  test('the card line is one row and carries the same numbers', () {
    final line = stiffnessCardLine(0.70, 0.50);
    expect(line, contains('columns 0.70 Ig'));
    expect(line, contains('beams 0.50 Ig'));
    expect(line, contains('A_eff = A_g'));
    expect(line.split('\n'), hasLength(1));
  });

  test('the Arabic twins carry the same numbers, in Western digits', () {
    final ar = stiffnessCardLine(0.70, 0.50, arabic: true);
    expect(ar, contains('0.70'));
    expect(ar, contains('0.50'));
    // No Arabic-Indic digit anywhere: the app writes Western digits in both
    // languages, so a screen beside a drawing labelled 550 reads the same.
    expect(RegExp(r'[\u0660-\u0669]').hasMatch(ar), isFalse);
    final arReport = stiffnessLineFor(
      0.60,
      0.45,
      clauseColumn: kColumnStiffnessFactor,
      clauseBeam: kBeamStiffnessFactor,
      arabic: true,
    );
    expect(arReport, contains('0.60'));
    expect(arReport, contains('0.45'));
    expect(RegExp(r'[\u0660-\u0669]').hasMatch(arReport), isFalse);
  });
}
