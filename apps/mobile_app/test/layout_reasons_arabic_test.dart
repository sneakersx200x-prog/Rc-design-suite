import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/design/site_geometry.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/layout_engine.dart';

// The site layout's reasons and warnings are built in the engine as templates
// and printed with trf(), so no tr() call site carries them and the l10n key
// test cannot see them: they printed English on the Arabic screen under an
// Arabic heading, which is what he reported.
//
// This test runs the engine over plots that reach the branches, collects every
// template and source line it emits, and fails on any that the dictionary does
// not carry. A branch a fixture does not reach is covered by the same check run
// over the source: `tool/layout_reason_keys.py` extracts every literal handed to
// LayoutReason() and LayoutWarning() and compares it with the dictionary.

List<SitePoint> _rect(double w, double d) => [
  const SitePoint(0, 0),
  SitePoint(w, 0),
  SitePoint(w, d),
  SitePoint(0, d),
];

void main() {
  test('every reason and source the layout prints has Arabic', () {
    final cases = <String, SiteInput>{
      'rect 20x15': SiteInput(
        boundary: _rect(20, 15),
        floors: 5,
        liveLoadKnm2: 2,
        slabThicknessMm: 140,
        fyMpa: 400,
        fcuMpa: 30,
      ),
      'rect 12x18, slope, heavy live load': SiteInput(
        boundary: _rect(12, 18),
        floors: 5,
        liveLoadKnm2: 5,
        slabThicknessMm: 140,
        fyMpa: 420,
        fcuMpa: 30,
        slopePercent: 3,
        slopeDirectionDeg: 0,
      ),
      'triangle, smallest bay, an opening': SiteInput(
        boundary: const [SitePoint(0, 0), SitePoint(21, 0), SitePoint(0, 17)],
        floors: 4,
        liveLoadKnm2: 2,
        slabThicknessMm: 120,
        fyMpa: 420,
        fcuMpa: 30,
        minBayM: 3,
        openings: [
          [
            const SitePoint(2, 2),
            const SitePoint(5, 2),
            const SitePoint(5, 5),
            const SitePoint(2, 5),
          ],
        ],
      ),
      'thin slab': SiteInput(
        boundary: _rect(24, 24),
        floors: 3,
        liveLoadKnm2: 5,
        slabThicknessMm: 90,
        fyMpa: 420,
        fcuMpa: 30,
      ),
      'plot too small for the bay asked for': SiteInput(
        boundary: _rect(3, 3),
        floors: 2,
        liveLoadKnm2: 2,
        slabThicknessMm: 140,
        fyMpa: 420,
        fcuMpa: 30,
        minBayM: 4,
      ),
      'L shape': SiteInput(
        boundary: const [
          SitePoint(0, 0),
          SitePoint(18, 0),
          SitePoint(18, 6),
          SitePoint(9, 6),
          SitePoint(9, 12),
          SitePoint(0, 12),
        ],
        floors: 5,
        liveLoadKnm2: 2,
        slabThicknessMm: 140,
        fyMpa: 420,
        fcuMpa: 30,
      ),
    };

    final missing = <String>[];
    var seen = 0;
    for (final input in cases.values) {
      final s = suggestColumnLayout(input);
      for (final r in s.reasons) {
        seen++;
        if (!translations.containsKey(r.template)) {
          missing.add('reason: ${r.template}');
        }
        if (!translations.containsKey(r.source)) {
          missing.add('source: ${r.source}');
        }
      }
      for (final w in s.warnings) {
        seen++;
        if (!translations.containsKey(w.template)) {
          missing.add('warning: ${w.template}');
        }
      }
    }

    expect(
      seen,
      greaterThan(30),
      reason: 'the fixtures must reach the branches',
    );
    expect(missing, isEmpty, reason: missing.join('\n'));
  });
}
