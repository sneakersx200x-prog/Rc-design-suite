// A cantilever flight: the engine designs it, the detailing refuses it.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/stair_drawings.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';

void main() {
  test('a cantilever is designed on Lc/10 and w L^2/2', () {
    final r = StairEngine.run(
      const StairInput(
        fy: 400,
        fcu: 25,
        coverMm: 20,
        restraint: StairRestraint.cantilever,
      ),
    );
    // ts = Lc / 10 (reference p.27, S2 Cantilever), and the moment a cantilever
    // carries sits at its support: w L^2 / 2, not w L^2 / 8.
    expect(
      r.minThicknessFromSpanMm,
      closeTo(r.clearSpanM * 1000 / 10, 1e-9),
      reason: 'C60: ts = Lc / 10',
    );
    expect(
      r.momentKnmPerM,
      closeTo(r.factoredKnm2 * r.spanM * r.spanM / 2, 1e-9),
      reason: 'C61: w L^2 / 2 at the support',
    );
    final oneWay = StairEngine.run(
      const StairInput(fy: 400, fcu: 25, coverMm: 20),
    );
    expect(
      r.momentKnmPerM,
      greaterThan(oneWay.momentKnmPerM * 3),
      reason: 'a cantilever of the same span is not a simply supported slab',
    );
  });

  test(
    'the steel of a cantilever is all at the top, and anchored in the beam',
    () {
      const room = StairSpaceInput();
      const base = StairInput(
        fy: 400,
        fcu: 25,
        coverMm: 20,
        restraint: StairRestraint.cantilever,
      );
      final d = StairDetailer.detail(
        spaceInput: room,
        base: base,
        space: StairSpaceSolver.solve(room),
      );

      // Every main bar is at the top face: a cantilever has no sagging zone.
      final c1 = d.marks.firstWhere((m) => m.mark == 'C1');
      expect(c1.position, 'top');
      expect(c1.role.toLowerCase(), contains('top'));
      expect(d.marks.firstWhere((m) => m.mark == 'C2').position, 'top');
      // The bottom gets the minimum mesh only, and it says why.
      final c3 = d.marks.firstWhere((m) => m.mark == 'C3');
      expect(c3.position, 'bottom');
      expect(c3.source, contains('minimum steel'));
      // The nosing bar is still practice, still its own row.
      expect(
        d.marks.firstWhere((m) => m.mark == 'N1').source,
        contains('practice — no clause'),
      );

      // Its length is the slope, the anchorage with the 90 degree bend, and the
      // down-turn at the free end.
      final inclined =
          d.space.flightRunMm / math.cos(d.space.slopeDeg * math.pi / 180);
      expect(
        c1.cutLengthMm,
        closeTo(inclined + d.ldHookedMm + (d.waistMm - d.coverMm), 1.0),
      );

      // With no beam depth the anchorage is a question, not a verdict.
      final anchorage = d.checks.firstWhere(
        (c) => c.name == 'Top bars anchored into the beam',
      );
      expect(anchorage.unverified, isTrue);
      expect(anchorage.detail.toLowerCase(), contains('not known'));

      // With the beam depth the check judges it, and names the number.
      final withBeam = StairDetailer.detail(
        spaceInput: room,
        base: base.copyWith(cantileverSupportMm: 600),
        space: StairSpaceSolver.solve(room),
      );
      final judged = withBeam.checks.firstWhere(
        (c) => c.name == 'Top bars anchored into the beam',
      );
      expect(judged.unverified, isFalse);
      expect(judged.passes, isTrue);
      expect(judged.detail, contains('600'));
      expect(judged.detail, contains(withBeam.ldHookedMm.round().toString()));
    },
  );

  test('the plan, the elevation and the side view all say one flight', () {
    const room = StairSpaceInput();
    final d = StairDetailer.detail(
      spaceInput: room,
      base: const StairInput(
        fy: 400,
        fcu: 25,
        coverMm: 20,
        restraint: StairRestraint.cantilever,
      ),
      space: StairSpaceSolver.solve(room),
    );
    final goings = d.space.totalRisers - 1;
    final plan = StairDrawing.planView(d);
    final planText = plan.texts.map((t) => t.text).join(' ');
    expect(planText, contains('ONE FLIGHT'));
    expect(planText, contains('$goings GOINGS'));
    expect(planText, isNot(contains(' then ')));
    // One flight in the elevation too: no FLIGHT 2 column.
    final elev = StairDrawing.elevationView(d);
    final elevText = elev.texts.map((t) => t.text).join(' ');
    expect(elevText, isNot(contains('FLIGHT 2')));
    expect(elevText, contains('ONE FLIGHT · ${d.space.totalRisers}'));
    // And the side view draws the same run the plan dimensions.
    final side = StairDrawing.sideView(d);
    final runDim = plan.dims
        .map((x) => x.text)
        .firstWhere((x) => x.startsWith('RUN'));
    expect(
      runDim,
      contains(((goings * d.space.treadMm) / 1000).toStringAsFixed(2)),
    );
    expect(side.dims.map((x) => x.text), contains(runDim));
  });

  test('a cantilever is drawn, not refused', () {
    const room = StairSpaceInput();
    final d = StairDetailer.detail(
      spaceInput: room,
      base: const StairInput(
        fy: 400,
        fcu: 25,
        coverMm: 20,
        restraint: StairRestraint.cantilever,
      ),
      space: StairSpaceSolver.solve(room),
    );
    final sheets = StairDrawing.sheets(d);
    expect(sheets.all, isNotEmpty);
    // The steel in the side view is on the top face, where the moment is.
    final side = StairDrawing.sideView(d);
    final rebar = side.segs.where((s) => s.layer == SheetLayer.rebar);
    expect(rebar, isNotEmpty);
    expect(side.texts.map((t) => t.text).join(' '), contains('TOP'));
  });
}
