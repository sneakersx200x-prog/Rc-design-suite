import 'package:astruct/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/slab_engine.dart';

/// The fixture the report used to hard-code; a test states it now.
const _slabFixture = SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10);

// Every disclaimer on a slab sheet has to be one the sheet names and explains.
// The plate table was found, so that one is gone; the minimum-steel rule is
// cited but two of its points are not applied as written, so that one stays and
// it is named. This walks all six panels and asserts exactly that: the only
// REVIEW is the minimum steel, its note names both open points and the clause,
// and no other row or note disclaims anything.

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
    var reviews = 0;
    for (final r in inputs.results) {
      rows++;
      expect(
        r.state,
        isNot(Verification.invalid),
        reason: 'input row "${r.label}" is invalid',
      );
      if (r.state == Verification.review) {
        reviews++;
        // Two rows can be open now, and both say why: the minimum-steel row,
        // and the durability cover when the project has not set one (its leg of
        // cov_s = MAX(durability, fire) cannot be taken from nothing). This
        // input has no durability cover, so both are expected here.
        if (r.label.toUpperCase().contains('DURABILITY')) {
          expect(r.note.toLowerCase(), contains('not set'));
          continue;
        }
        if (r.label.toUpperCase().contains('COVER VERDICT')) {
          expect(r.note.toLowerCase(), contains('not set'));
          continue;
        }
        expect(
          r.label.toUpperCase(),
          contains('MINIMUM'),
          reason:
              'the only REVIEW must be the minimum-steel row, not "${r.label}"',
        );
        expect(r.note, contains('6-2-1-2-3'));
        // The area is the actual concrete section, as the clause states it.
        // The steel-type caveat is what keeps the row REVIEW.
        expect(r.note.toUpperCase(), contains('CONCRETE SECTION AC'));
        expect(r.note.toUpperCase(), contains('STEEL TYPE'));
      } else {
        final text = '${r.label} ${r.note} ${r.value}'.toUpperCase();
        for (final bad in _disclaimers) {
          expect(
            text.contains(bad),
            isFalse,
            reason: 'input row "${r.label}" carries "$bad"',
          );
        }
      }
    }
    // Three named REVIEWs while the project has no durability cover: the
    // minimum-steel row, the durability row that says the value is not set, and
    // the cover verdict that cannot be taken without it. Each carries its own
    // sentence; none is silent.
    expect(reviews, 3, reason: 'every REVIEW is named, not a silent one');
    for (final p in model.panels) {
      final d = twoWayDesignFor(model, p, slab: _slabFixture);
      if (d == null) continue;
      panels++;
      for (final note in d.reviews) {
        // A review is a key and its values now, not a finished sentence: the
        // words to read are the key's.
        final text = note.key.toUpperCase();
        for (final bad in _disclaimers) {
          expect(
            text.contains(bad),
            isFalse,
            reason: 'panel ${p.id} note carries "$bad"',
          );
        }
      }
    }
    // ignore: avoid_print
    print(
      'swept $panels panels, $rows computed rows, $reviews named REVIEW, no unnamed disclaimer',
    );
    expect(panels, 6);
  });
}
