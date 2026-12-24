import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/plan_topology.dart';

// The drawing is segments; a plan is a closed outline. This is the step between
// them, and it has one job: say which ends meet and which do not, with the
// distance, so a gap is a number the engineer can close and not a word he has
// to hunt for.

PlanSegment seg(double x0, double y0, double x1, double y1) =>
    PlanSegment(PlanPoint(x0, y0), PlanPoint(x1, y1));

void main() {
  test('four sides that meet make one loop, and its area is its own', () {
    final t = analysePlan([
      seg(0, 0, 5, 0),
      seg(5, 0, 5, 5),
      seg(5, 5, 0, 5),
      seg(0, 5, 0, 0),
    ]);
    expect(t.loops, hasLength(1));
    expect(t.gaps, isEmpty);
    expect(t.isClosed, isTrue);
    expect(t.loops.single.points, hasLength(4));
    expect(t.loops.single.areaM2, closeTo(25, 1e-9));
    expect(t.loops.single.perimeterM, closeTo(20, 1e-9));
  });

  test('three sides of a square are not closed, and the gap has a distance', () {
    final t = analysePlan([seg(0, 0, 5, 0), seg(5, 0, 5, 5), seg(5, 5, 0, 5)]);
    expect(t.loops, isEmpty);
    expect(t.isClosed, isFalse);
    expect(t.gaps, hasLength(2));
    // The two loose ends are the two corners of the missing side: 5.00 m apart.
    expect(t.gaps.first.nearestM, closeTo(5, 1e-9));
    // The missing side is the left one, from (0, 0) to (0, 5): its middle.
    final middles = t.gaps.map((g) => g.middle).toList();
    expect(middles.first.x, closeTo(0, 1e-9));
    expect(middles.first.y, closeTo(2.5, 1e-9));
  });

  test('a slip of the finger still closes: the ends are the same point', () {
    final t = analysePlan([
      seg(0, 0, 5, 0),
      seg(5, 0, 5, 5),
      seg(5, 5, 0, 5),
      seg(0, 5, 0.03, 0.02),
    ]);
    expect(t.loops, hasLength(1));
    expect(t.gaps, isEmpty);
    expect(t.loops.single.areaM2, closeTo(25, 0.2));
  });

  test('an L shape closes with six sides and its own area', () {
    // 6 by 4 with a 2 by 2 bite out of the top right corner: 24 - 4 = 20.
    final t = analysePlan([
      seg(0, 0, 6, 0),
      seg(6, 0, 6, 2),
      seg(6, 2, 4, 2),
      seg(4, 2, 4, 4),
      seg(4, 4, 0, 4),
      seg(0, 4, 0, 0),
    ]);
    expect(t.loops, hasLength(1));
    expect(t.loops.single.points, hasLength(6));
    expect(t.loops.single.areaM2, closeTo(20, 1e-9));
    expect(t.gaps, isEmpty);
  });

  test('two separate loops are two loops, not one', () {
    final t = analysePlan([
      seg(0, 0, 3, 0),
      seg(3, 0, 3, 3),
      seg(3, 3, 0, 3),
      seg(0, 3, 0, 0),
      seg(10, 0, 12, 0),
      seg(12, 0, 12, 2),
      seg(12, 2, 10, 2),
      seg(10, 2, 10, 0),
    ]);
    expect(t.loops, hasLength(2));
    expect(t.loops.map((l) => l.areaM2).toList()..sort(), [
      closeTo(4, 1e-9),
      closeTo(9, 1e-9),
    ]);
  });

  test('a wall running into a corner is a junction, and it is not guessed at', () {
    final t = analysePlan([
      seg(0, 0, 5, 0),
      seg(5, 0, 5, 5),
      seg(5, 5, 0, 5),
      seg(0, 5, 0, 0),
      seg(0, 0, -3, 0),
    ]);
    // Three walls meet at (0, 0). Which two of them are the outline is a
    // question, and a question is reported, not answered by a preference for
    // the straight one: that preference would draw a building he did not draw.
    expect(t.junctions, hasLength(1));
    expect(t.junctions.single.x, closeTo(0, 1e-9));
    expect(t.junctions.single.y, closeTo(0, 1e-9));
    expect(t.loops, isEmpty);
    expect(t.isClosed, isFalse);
  });

  test('a tap is not a side', () {
    final t = analysePlan([seg(2, 2, 2.01, 2.01)]);
    expect(t.loops, isEmpty);
    expect(t.gaps, isEmpty);
  });
}
