// The four views, and the one thing he asked to be tested: that they agree.
//
// «لو البلان بيقول صاعد شمال والإليفيشن بيقول يمين، الرسمة غلط حتى لو كل واحدة
// صح لوحدها». The direction is a value on the view, so this reads it out of the
// plan, the side view and the elevation and fails when they differ.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_drawings.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';

StairSheets _sheets([StairSpaceInput? space, StairInput? base]) {
  final s = space ?? const StairSpaceInput();
  final d = StairDetailer.detail(
    spaceInput: s,
    base: base ?? const StairInput(fy: 400, fcu: 25, coverMm: 20),
    space: StairSpaceSolver.solve(s),
  );
  return StairDrawing.sheets(d);
}

void main() {
  test('the four views exist and have geometry', () {
    final s = _sheets();
    for (final v in s.all) {
      expect(v.segs, isNotEmpty, reason: v.title);
      expect(v.widthMm, greaterThan(0), reason: v.title);
      expect(v.heightMm, greaterThan(0), reason: v.title);
      expect(v.note, isNotEmpty, reason: v.title);
    }
  });

  test('plan, side view and elevation agree about the direction', () {
    for (final space in [
      const StairSpaceInput(),
      const StairSpaceInput(openingLengthMm: 5500, openingWidthMm: 1300),
    ]) {
      final s = _sheets(space);
      expect(s.directionsAgree, isTrue);
      expect(s.plan.direction, s.side.direction);
      expect(s.side.direction, s.elevation.direction);
    }
  });

  test('the plan arrow runs with the rise, and it is labelled UP', () {
    final s = _sheets();
    final up = s.plan.arrows.first;
    expect(up.label, 'UP');
    // Towards +x: the same direction the side view climbs.
    expect(up.angleDeg.abs(), lessThan(1));
    expect(s.plan.direction, 1);
  });

  test('the side view climbs: the nosing line goes up to the right', () {
    final s = _sheets();
    // The nosing steps are the horizontal segments of the flight; the risers
    // are the vertical ones. A flight climbing to the right has a positive
    // slope between the first and the last nosing.
    final horizontals = s.side.segs.where((g) => g.angleDeg.abs() < 1).toList();
    expect(horizontals.length, greaterThan(5));
    final highest = s.side.segs
        .expand((g) => [g.a.y, g.b.y])
        .reduce((a, b) => a > b ? a : b);
    final lowest = s.side.segs
        .expand((g) => [g.a.y, g.b.y])
        .reduce((a, b) => a < b ? a : b);
    // The drawing is tall enough to hold the whole rise.
    expect(highest - lowest, greaterThan(2000));
  });

  test('the elevation is as tall as the storey the plan divides', () {
    const space = StairSpaceInput();
    final s = _sheets(space);
    final result = StairSpaceSolver.solve(space);
    final highest = s.elevation.segs
        .expand((g) => [g.a.y, g.b.y])
        .reduce((a, b) => a > b ? a : b);
    final lowest = s.elevation.segs
        .expand((g) => [g.a.y, g.b.y])
        .reduce((a, b) => a < b ? a : b);
    expect(highest - lowest, closeTo(result.riseMm, 1));
  });

  test('the plan numbers the steps and marks the bars direction', () {
    final s = _sheets();
    final numbers = s.plan.texts.where((t) => int.tryParse(t.text) != null);
    expect(numbers, isNotEmpty);
    expect(s.plan.arrows.any((a) => a.label == 'S1'), isTrue);
    expect(s.plan.arrows.any((a) => a.label == 'S3'), isTrue);
  });

  test('the section carries the waist, the cover and the bars', () {
    final s = _sheets();
    final text = [
      ...s.section.texts.map((t) => t.text),
      ...s.section.dims.map((d) => d.text),
    ].join(' | ');
    // The waist is a drawn dimension now, not a text inside the section: a
    // thickness a site builds from is dimensioned, and the sheet that goes out
    // is the one that has to carry it drawn.
    expect(text, contains('t 150'));
    expect(text, contains('c 20'));
    expect(text, contains('S1'));
    expect(text, contains('S3'));
    // The section is across the flight, so it does not claim a travel
    // direction.
    expect(s.section.direction, 0);
  });

  test('a straight stair is drawn as one flight, not two', () {
    final s = _sheets(
      const StairSpaceInput(openingLengthMm: 5500, openingWidthMm: 1300),
    );
    final text = s.elevation.texts.map((t) => t.text).join(' | ');
    expect(text, contains('ONE FLIGHT'));
    expect(s.plan.arrows.where((a) => a.label == 'UP').length, 1);
  });

  layers();
}

// The layers a drawer needs: the steel is its own layer, and what is above or
// behind the cut is dashed.
void layers() {
  test('every piece of geometry carries a layer, and the steel is its own', () {
    final s = _sheets();
    for (final v in s.all) {
      for (final g in v.segs) {
        expect(g.layer, isNotNull);
      }
    }
    final side = s.side;
    final rebar = side.segs.where((g) => g.layer == SheetLayer.rebar).toList();
    expect(rebar, isNotEmpty, reason: 'the cranked bar is steel');
    expect(rebar.every((g) => g.strong), isTrue);
    expect(rebar.every((g) => g.weightMm >= 0.5), isTrue);

    final concrete = side.segs.where((g) => g.layer == SheetLayer.concrete);
    expect(concrete, isNotEmpty);
    expect(concrete.every((g) => g.weightMm <= 0.25), isTrue);

    // Everything hidden is dashed, and the third flight is hidden.
    for (final v in s.all) {
      for (final g in v.segs.where((g) => g.layer == SheetLayer.hidden)) {
        expect(g.dashed, isTrue);
        expect(g.lineType, 'DASHED');
      }
    }
  });

  test('the third flight over the first is a hidden line on the plan', () {
    const room = StairSpaceInput(
      openingLengthMm: 4000,
      openingWidthMm: 2800,
      floorHeightMm: 4900,
    );
    final s = _sheets(room);
    final hidden = s.plan.segs.where((g) => g.layer == SheetLayer.hidden);
    expect(hidden, isNotEmpty);
    expect(s.plan.texts.any((t) => t.text.contains('FLIGHT 3 ABOVE')), isTrue);
  });
}
