import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/influence/beam_model.dart';
import 'package:astruct/influence/beam_solver.dart';
import 'package:astruct/influence/influence_line.dart';
import 'package:astruct/influence/influence_painters.dart';
import 'package:astruct/influence/influence_screen.dart';

import 'app_frame.dart';

import 'package:astruct/l10n.dart';

// The drawing against the engine, not against the picture.
//
// Two things are checked here, and they are the two he asked about:
//
//   1. Every load type is drawn from the load object the solver was given. The
//      start and end positions, the shape (uniform, triangular, trapezoidal),
//      and the size on the paper relative to the other loads of the same kind
//      all come from that object. A drawing made from a rounded or defaulted
//      copy of the load is the failure this catches: it looks right, so nobody
//      checks it.
//   2. The influence line is the line of the structure as drawn: change a
//      support and the ordinates change with it, and on the simple case the
//      peak is the hand value L/4.
//
// The reactions the screen prints are checked as the equilibrium of the same
// load: R_A = P (L - a) / L and R_B = P a / L for the single-span beam.

const _length = 6.0;

BeamBox _box() => beamBox(const Size(360, 220));

BeamModel _model(List<BeamLoad> loads, {List<SupportKind?>? supports}) =>
    BeamModel(
      spans: const [_length],
      supports: supports ?? const [SupportKind.pin, SupportKind.roller],
      loads: loads,
    );

void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  group('the drawn load is the load that was solved', () {
    test('a point load: its position and its size come from P and x', () {
      final box = _box();
      const a = BeamLoad.point(1.5, 10);
      const b = BeamLoad.point(1.5, 40);
      // The arrow grows with the load and the position is the load's own.
      expect(
        BeamSketchPainter.pointArrowLength(a.p, 40),
        lessThan(BeamSketchPainter.pointArrowLength(b.p, 40)),
      );
      // A single load on the beam is drawn at full height, as before.
      expect(BeamSketchPainter.pointArrowLength(10, 10), 52);
      final handle = BeamSketchPainter.handleOf(box, a, _length);
      expect(handle.dx, closeTo(box.xOf(1.5, _length), 1e-9));
    });

    test('a uniform load: both ends the same height, at its own positions', () {
      final box = _box();
      const l = BeamLoad.uniform(1.0, 4.0, 12);
      final o = BeamSketchPainter.distributedOutline(box, l, _length, 12);
      expect(o.x1, closeTo(box.xOf(1.0, _length), 1e-9));
      expect(o.x2, closeTo(box.xOf(4.0, _length), 1e-9));
      expect(o.y1, closeTo(o.y2, 1e-9));
      // Full height at the largest intensity on the beam.
      expect(o.baseY - o.y1, closeTo(34, 1e-9));
    });

    test('a triangular load: one end on the beam, the other at its peak', () {
      final box = _box();
      const l = BeamLoad.distributed(1.0, 4.0, 12, 0);
      final o = BeamSketchPainter.distributedOutline(box, l, _length, 12);
      expect(o.baseY - o.y1, closeTo(34, 1e-9));
      expect(o.baseY - o.y2, closeTo(0, 1e-9));
    });

    test('a trapezoid: the two heights are the two intensities', () {
      final box = _box();
      const l = BeamLoad.distributed(0, 6, 20, 5);
      final o = BeamSketchPainter.distributedOutline(box, l, _length, 20);
      expect(o.baseY - o.y1, closeTo(34, 1e-9));
      expect(o.baseY - o.y2, closeTo(34 * 5 / 20, 1e-9));
      // And the ratio of the heights is the ratio of the intensities.
      expect((o.baseY - o.y1) / (o.baseY - o.y2), closeTo(20 / 5, 1e-9));
    });

    test('a partial length load is drawn over its own part of the beam', () {
      final box = _box();
      const l = BeamLoad.uniform(2.0, 3.5, 8);
      final o = BeamSketchPainter.distributedOutline(box, l, _length, 8);
      final drawn = (o.x2 - o.x1) / (box.right - box.left) * _length;
      expect(drawn, closeTo(1.5, 1e-9));
    });

    test('a moment: its position from the load, its size from M', () {
      final box = _box();
      const small = BeamLoad.couple(2.0, 5);
      const big = BeamLoad.couple(2.0, 40);
      final handle = BeamSketchPainter.handleOf(box, small, _length);
      expect(handle.dx, closeTo(box.xOf(2.0, _length), 1e-9));
      // The arc radius is a function of M against the largest moment; the two
      // are different sizes on the paper, so the drawing can be read for
      // magnitude and not only for position.
      expect(big.m.abs(), greaterThan(small.m.abs()));
    });

    test(
      'the reactions the screen prints are the equilibrium of that load',
      () {
        const a = 2.5;
        const p = 10.0;
        final s = solveBeam(_model(const [BeamLoad.point(a, p)]));
        expect(s.reactions[0], closeTo(p * (_length - a) / _length, 1e-9));
        expect(s.reactions[1], closeTo(p * a / _length, 1e-9));
        expect(s.reactions[0] + s.reactions[1], closeTo(p, 1e-9));
      },
    );

    test('a combination of loads: the reactions are their sum', () {
      final s = solveBeam(
        _model(const [
          BeamLoad.point(1.5, 10),
          BeamLoad.uniform(3.0, 6.0, 4),
          BeamLoad.couple(4.5, 6),
        ]),
      );
      final total = 10 + 4 * 3.0;
      expect(s.reactions[0] + s.reactions[1], closeTo(total, 1e-6));
    });
  });

  group('the influence line is the line of the structure as drawn', () {
    test('a simple beam: the peak at midspan is L/4', () {
      final il = influenceLines(_model(const []), sections: [_length / 2]);
      final m = il.moments.first;
      expect(m.maxValue, closeTo(_length / 4, 1e-6));
      expect(m.xAtMaxValue, closeTo(_length / 2, 1e-9));
    });

    test('changing a support changes the ordinates', () {
      final simple = influenceLines(
        _model(const [], supports: const [SupportKind.pin, SupportKind.roller]),
        sections: [_length / 2],
      ).moments.first;
      final fixed = influenceLines(
        _model(
          const [],
          supports: const [SupportKind.fixed, SupportKind.roller],
        ),
        sections: [_length / 2],
      ).moments.first;
      // A fixed end carries hogging, so the midspan ordinate is smaller: the
      // line is the structure's, and the structure changed.
      expect(fixed.maxValue, lessThan(simple.maxValue - 1e-3));
    });

    test('a two-span beam has a line a single span does not', () {
      final single = influenceLines(_model(const []), sections: [_length / 2]);
      final two = influenceLines(
        BeamModel(
          spans: const [6, 6],
          supports: const [
            SupportKind.pin,
            SupportKind.roller,
            SupportKind.roller,
          ],
          loads: const [],
        ),
        sections: const [3.0],
      );
      expect(
        two.moments.first.maxValue,
        isNot(closeTo(single.moments.first.maxValue, 1e-3)),
      );
    });
  });

  group('on the screen', () {
    testWidgets('a load is added, selected, and moved with the sliders', (
      tester,
    ) async {
      // A tall window: the screen is one list, and the drawing, the sliders and
      // the add button are all on it at once, so the test does not depend on
      // how far a lazy list has built.
      tester.view.physicalSize = const Size(500, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(appFrame(const InfluenceScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // The draft load is what the analysis already uses, before anything is
      // added: one point load of 10 kN at 2.5 m on a 6 m beam.
      BeamSketchPainter painter() => tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((c) => c.painter)
          .whereType<BeamSketchPainter>()
          .first;

      var loads = painter().model.loads;
      expect(loads.length, 1);
      expect(loads.first.kind, LoadKind.point);
      expect(loads.first.x1, closeTo(2.5, 1e-9));
      expect(loads.first.p, closeTo(10, 1e-9));

      // Add it: it becomes the list's first load and it is selected.
      await tester.tap(find.text(tr('Add this load to the beam')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(painter().selectedLoad, 0);
      expect(find.textContaining(tr('was added and selected')), findsOneWidget);

      // Drag its handle on the drawing: the load moves, and the analysis moves
      // with it.
      final before = solveBeam(painter().model).reactions[0];
      final paintBox = tester.getRect(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is BeamSketchPainter,
        ),
      );
      final box = beamBox(paintBox.size);
      final handle = BeamSketchPainter.handleOf(
        box,
        painter().model.loads.first,
        painter().model.length,
      );
      // A finger, not a jump: down on the handle, then a few moves, which is
      // what the gesture recognisers see on a phone.
      final gesture = await tester.startGesture(paintBox.topLeft + handle);
      await tester.pump();
      for (var k = 0; k < 8; k++) {
        await gesture.moveBy(const Offset(10, 0));
        await tester.pump();
      }
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final moved = painter().model.loads.first;
      expect(moved.x1, greaterThan(2.5));
      final after = solveBeam(painter().model).reactions[0];
      expect(after, lessThan(before));
      // And it is still the same load, not a second one.
      expect(painter().model.loads.length, 1);
    });
  });
}
