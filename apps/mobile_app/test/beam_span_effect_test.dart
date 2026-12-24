import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_span.dart';
import 'package:astruct/building_model.dart';

// cl 6-3-1-2, p.6-34: the span a beam is designed on is the least of a few
// measures that depend on how it meets its supports, and the app designs every
// beam on the centre-to-centre distance - the largest of them. lib/beam_span.dart
// has the rule and nothing calls it.
//
// This test does not change the design. It measures the project: how many lines
// would design on a shorter span, and how much of the moment that is worth, so
// the number is on the record before anyone changes a beam.

void main() {
  test('how much the effective span is worth on the project', () {
    final model = BuildingModel();
    var lines = 0;
    var shorter = 0;
    var worstReduction = 0.0;
    var worstWhere = '';

    for (final line in model.beamLines) {
      for (final b in line.beams) {
        lines++;
        final cc = b.spanM * 1000;
        final clear = cc - model.beamWidthM * 1000;
        final eff = beamEffectiveSpanMm(
          support: BeamSupport.continuousCast,
          centreToCentreMm: cc,
          clearMm: clear,
          depthMm: 500,
        );
        if (eff < cc - 1e-9) {
          shorter++;
          final reduction = 1 - (eff / cc) * (eff / cc);
          if (reduction > worstReduction) {
            worstReduction = reduction;
            worstWhere =
                '${line.name}: ${(cc / 1000).toStringAsFixed(2)} m '
                'to ${(eff / 1000).toStringAsFixed(2)} m';
          }
        }
      }
    }

    // The measurement is the point; the assertions only keep it honest.
    expect(lines, greaterThan(0));
    expect(
      shorter,
      greaterThan(0),
      reason:
          'every line is over the effective span, or none is: the '
          'measurement has to say which',
    );
    // ignore: avoid_print
    print(
      'lines $lines, shorter $shorter, worst moment reduction '
      '${(worstReduction * 100).toStringAsFixed(1)}% at $worstWhere',
    );
  });
}
