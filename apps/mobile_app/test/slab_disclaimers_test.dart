import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/slab_engine.dart';

// A family that reads CLEAN must have nothing in it that disclaims its model.
// The slab family flipped from OPEN to CLEAN when the plate table was found, so
// this walks all six panels and asserts that no row, and no note, disclaims
// anything: no REVIEW state, no invalid input, and no sentence that says the
// model is not verified or a source is not identified.

const _disclaimers = [
  'REVIEW',
  'NOT VERIFIED',
  'NOT OTHERWISE VERIFIED',
  'UNVERIFIED',
  'NOT IDENTIFIED',
  'NO IDENTIFIED SOURCE',
  'NOT CHECKED',
  'NOT EVALUATED',
  'ASSUMED',
];

void main() {
  test('no panel carries a disclaimer after the plate table was identified', () {
    final model = BuildingModel();
    // The input strip the set builds for every slab sheet, checked once.
    final inputs = SlabInputs(
      fcu: 30,
      fy: 400,
      cover: 20,
      barDiameter: 10,
      thickness: model.slabThicknessM * 1000,
    );
    var panels = 0;
    var rows = 0;
    for (final r in inputs.results) {
      rows++;
      expect(r.state, isNot(Verification.review), reason: 'input row "${r.label}" is a REVIEW');
      expect(r.state, isNot(Verification.invalid), reason: 'input row "${r.label}" is invalid');
      final text = '${r.label} ${r.note} ${r.value}'.toUpperCase();
      for (final bad in _disclaimers) {
        expect(text.contains(bad), isFalse, reason: 'input row "${r.label}" carries "$bad"');
      }
    }
    for (final p in model.panels) {
      final d = twoWayDesignFor(model, p);
      if (d == null) continue;
      panels++;
      for (final note in d.reviews) {
        final text = note.toUpperCase();
        for (final bad in _disclaimers) {
          expect(text.contains(bad), isFalse,
              reason: 'panel ${p.id} note carries "$bad"');
        }
      }
    }
    // ignore: avoid_print
    print('swept $panels panels, $rows computed rows, no disclaimer found');
    expect(panels, 6);
  });
}
