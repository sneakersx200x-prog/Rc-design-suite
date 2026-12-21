import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_notes.dart';

// His sentence, pinned to the file it was read out of. If the sheet corrects it
// again, this test fails and the app is told, instead of printing a citation the
// sheet has stopped printing.

void main() {
  test('the beam shear note is his cell, character for character', () {
    final source = File('test/fixtures/beams_a221.txt').readAsStringSync();
    expect(kBeamShearNote.trim(), source.trim());
    expect(kBeamShearNote, contains('Corrected 21 Dec 2026'));
    expect(kBeamShearNote, contains('0.0030 mild / 0.0025 high strength'));
    expect(kBeamShearNoteSource, 'Beams!A221, build407');
  });
}
