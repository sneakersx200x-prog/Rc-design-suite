import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';

import 'fixtures/his_project.dart';
import 'schedule_materials_fixture.dart';

import 'package:astruct/bar_schedule.dart';
import 'package:astruct/schedule_engine.dart';

// The top zone, counted across both groups. The row used to test each group on
// its own, so 4 T12 and 2 T16 each "fitted one line" and the row printed one
// layer while the support carries six bars. The count that matters is the count
// in the zone, and the row now says it.

void main() {
  // The two grades are the project's: a beam with no f_cu and f_y is not
  // designed at all, so the schedule is empty and there is no row to read.
  setUp(projectWithMaterials);
  tearDown(() => AppState.instance.project = null);

  test('every beam row prints the layers its top zone needs', () {
    for (final e in {
      'demo': BuildingModel(),
      'his building': hisProject().model,
    }.entries) {
      final s = scheduleForModel(e.value);
      expect(s.rows.length, 7);
      for (final r in s.rows) {
        final where = '${e.key} ${r.mark}';
        // The row's own zone: the groups it prints, in the web it prints.
        // Not every line needs two layers - X1 and X3 carry 3 T12 + 2 T16,
        // five bars, and five is what one line of a 250 web holds - so the
        // check is per row and comes off the row's own numbers.
        final groups = RegExp(r'(\d+) T(\d+)')
            .allMatches(r.topBars)
            .map((m) => (int.parse(m[1]!), double.parse(m[2]!)))
            .toList();
        expect(groups, isNotEmpty, reason: '$where: ${r.topBars}');
        final widthMm = double.parse(r.section.split('\u00d7').first);
        final n = layersInWeb(
          widthMm: widthMm,
          coverMm: 25,
          stirrupMm: hisBeamStirrupMm,
          groups: groups,
        );
        // What the row says is what the zone needs.
        expect(r.topLayers, n, reason: '$where: ${r.topBars}');
        // N - 1 layers do not hold the zone and N do, worked out from the same
        // pitch the engine uses: the clear width less the covers and the links,
        // and the code's minimum spacing, the larger of the bar diameter and
        // 25 mm. This is the assertion the constant 2 could never make: it
        // fails for the right reason when a zone gains or loses a bar.
        final clear = widthMm - 2 * 25 - 2 * hisBeamStirrupMm;
        final dia = groups.map((g) => g.$2).reduce((a, b) => a > b ? a : b);
        final gap = dia > 25 ? dia : 25.0;
        final perLayer = ((clear + gap) / (dia + gap)).floor();
        final total = groups.fold<int>(0, (a, g) => a + g.$1);
        expect(perLayer, greaterThan(0), reason: where);
        expect(
          total,
          greaterThan(perLayer * (n - 1)),
          reason:
              '$where: $total bars at $perLayer a layer do not need $n layers',
        );
        expect(
          total,
          lessThanOrEqualTo(perLayer * n),
          reason: '$where: $total bars at $perLayer a layer need more than $n',
        );
        // And the words: the count is printed only when it is more than one,
        // and then it is the same count.
        if (n > 1) {
          expect(r.topBars, endsWith(', $n layers'), reason: where);
          expect(r.status, contains('need $n layers'), reason: where);
          expect(r.status, contains('top bars'), reason: where);
        } else {
          expect(r.topBars, isNot(contains('layers')), reason: where);
          expect(r.status, isNot(contains('need')), reason: where);
        }
      }
    }
  });

  test('the layer count is the zone count, not a group count', () {
    // The same eight bars in a 400 web fit one line: 400 less two covers less
    // two links is 334 mm, and eight bars at 41 mm pitch need 303.
    expect(
      layersInWeb(
        widthMm: 400,
        coverMm: 25,
        stirrupMm: 10,
        groups: const [(5, 12.0), (3, 16.0)],
      ),
      1,
    );
    // In the 250 web they do not.
    expect(
      layersInWeb(
        widthMm: 250,
        coverMm: 25,
        stirrupMm: 10,
        groups: const [(5, 12.0), (3, 16.0)],
      ),
      2,
    );
    // One group on its own, the case the old note covered.
    expect(
      layersInWeb(
        widthMm: 250,
        coverMm: 25,
        stirrupMm: 10,
        groups: const [(5, 12.0)],
      ),
      1,
    );
  });

  test('the row weights on his model, held to the gram', () {
    // Printing an arrangement must not design anything, so the row weights are
    // held here, to the gram.
    //
    // First the arithmetic: the row's kg is the bars the row prints, at the
    // lengths the row prints, weighed at d squared over 162.2. The bottom and
    // the continuous top run the span; the extra top bars run 0.30 L each side
    // of the support, which is 0.60 L; every group is counted once per span.
    // Then the numbers themselves, so a change in the design shows up here.
    //
    // They moved when the 10 per cent redistribution at the interior supports
    // became the moment the beams are designed for. X1 and X3 lost one T16 from
    // their extra top group - three to two - because the hogging they are
    // designed for fell from 98.9 to 89.0 kN.m, and the extra steel it needs
    // from 483 to 389 mm2, which two T16 carry. Y2 and Y3 lost one the same
    // way, 242.3 to 218.1 kN.m and four T16 to three. For the old 152.700 on
    // X1 to be right the line would have to carry two T16 extra at a shorter
    // cut length than 0.60 L, or different bottom and continuous bars; with
    // three T16 it weighs 177.3, with two 163.1, and 152.7 is neither. For
    // 174.481 on Y2 to be right its extra group would have to carry four T16,
    // which is the elastic hogging's steel and not the redistributed one.
    final demo = scheduleForModel(BuildingModel());
    final lines = {for (final l in BuildingModel().beamLines) l.name: l};
    for (final r in demo.rows) {
      final line = lines[r.mark]!;
      final spanM = line.beams
          .map((b) => b.spanM)
          .reduce((a, b) => a > b ? a : b);
      final bottom = RegExp(r'(\d+) T(\d+)').firstMatch(r.bottomBars)!;
      final top = RegExp(r'(\d+) T(\d+)')
          .allMatches(r.topBars)
          .map((m) => (int.parse(m[1]!), double.parse(m[2]!)))
          .toList();
      var oneSpan =
          int.parse(bottom[1]!) * spanM * barKgPerM(double.parse(bottom[2]!));
      oneSpan += top[0].$1 * spanM * barKgPerM(top[0].$2);
      if (top.length > 1) {
        oneSpan += top[1].$1 * 0.6 * spanM * barKgPerM(top[1].$2);
      }
      expect(
        r.steelKg,
        closeTo(oneSpan * line.beams.length, 0.001),
        reason: '${r.mark}: the row prints ${r.bottomBars} and ${r.topBars}',
      );
    }
    final byMark = {for (final r in demo.rows) r.mark: r.steelKg};
    for (final mark in ['X1', 'X3']) {
      expect(byMark[mark], closeTo(163.058, 0.001), reason: mark);
    }
    expect(byMark['X2'], closeTo(176.375, 0.001), reason: 'X2');
    for (final mark in ['Y1', 'Y4']) {
      expect(byMark[mark], closeTo(151.753, 0.001), reason: mark);
    }
    for (final mark in ['Y2', 'Y3']) {
      expect(byMark[mark], closeTo(163.117, 0.001), reason: mark);
    }
    final total = demo.rows.fold<double>(0, (a, r) => a + r.steelKg);
    expect(total, closeTo(1132.232, 0.001));
    // And his building is the same set of lines, so the same numbers.
    final his = scheduleForModel(hisProject().model);
    final hisTotal = his.rows.fold<double>(0, (a, r) => a + r.steelKg);
    expect(hisTotal, closeTo(1132.232, 0.001));
  });
}
