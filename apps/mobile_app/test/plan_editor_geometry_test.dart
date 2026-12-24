import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/plan_editor/plan_geometry.dart';

void main() {
  const empty = <(Offset, Offset)>[];
  const noPoints = <Offset>[];

  SnapHit resolve(
    Offset raw, {
    Offset? anchor,
    List<(Offset, Offset)> segments = empty,
    List<Offset> points = noPoints,
    SnapSettings settings = const SnapSettings(),
    double pxPerM = 40,
  }) => resolveSnap(
    raw: raw,
    anchor: anchor,
    segments: segments,
    points: points,
    settings: settings,
    pxPerM: pxPerM,
  );

  group('the grid', () {
    test('rounds a point to the nearest grid node', () {
      final hit = resolve(const Offset(1.13, 2.62));
      expect(hit.kind, SnapKind.grid);
      expect(hit.point, const Offset(1.25, 2.50));
    });

    test('follows the step the drawing is set to', () {
      final hit = resolve(
        const Offset(1.13, 2.62),
        settings: const SnapSettings(gridStepM: 1.0),
      );
      expect(hit.point, const Offset(1.0, 3.0));
    });

    test('is off when the grid is off', () {
      final hit = resolve(
        const Offset(1.13, 2.62),
        settings: const SnapSettings(grid: false, ortho: false),
      );
      expect(hit.kind, SnapKind.free);
      expect(hit.point, const Offset(1.13, 2.62));
    });
  });

  group('the snaps', () {
    test('an endpoint is taken exactly, not rounded to the grid', () {
      final hit = resolve(
        const Offset(2.06, 1.96),
        points: const [Offset(2, 2)],
      );
      expect(hit.kind, SnapKind.endpoint);
      expect(hit.point, const Offset(2, 2));
    });

    test('a midpoint is taken exactly', () {
      final hit = resolve(
        const Offset(2.1, 0.06),
        segments: const [(Offset(0, 0), Offset(4, 0))],
      );
      expect(hit.kind, SnapKind.midpoint);
      expect(hit.point, const Offset(2, 0));
    });

    test('a perpendicular foot is taken from the point being drawn', () {
      final hit = resolve(
        const Offset(1.08, 0.09),
        anchor: const Offset(1, 3),
        segments: const [(Offset(0, 0), Offset(4, 0))],
      );
      expect(hit.kind, SnapKind.perpendicular);
      expect(hit.point.dx, closeTo(1, 1e-9));
      expect(hit.point.dy, closeTo(0, 1e-9));
    });

    test('standing on a wall snaps onto the wall', () {
      final hit = resolve(
        const Offset(2.7, 0.08),
        segments: const [(Offset(0, 0), Offset(4, 0))],
      );
      expect(hit.kind, SnapKind.onWall);
      expect(hit.point.dx, closeTo(2.7, 1e-9));
      expect(hit.point.dy, closeTo(0, 1e-9));
    });

    test(
      'an endpoint beats the right angle it would otherwise be locked to',
      () {
        final hit = resolve(
          const Offset(2.04, 2.03),
          anchor: Offset.zero,
          points: const [Offset(2, 2)],
        );
        expect(hit.kind, SnapKind.endpoint);
        expect(hit.point, const Offset(2, 2));
      },
    );

    test('nothing within reach leaves the point where the finger is', () {
      final hit = resolve(
        const Offset(9.9, 9.9),
        settings: const SnapSettings(
          grid: false,
          endpoint: false,
          midpoint: false,
          perpendicular: false,
        ),
      );
      expect(hit.kind, SnapKind.free);
    });
  });

  group('the right angle', () {
    test('a wall drawn mostly across stays horizontal', () {
      final hit = resolve(
        const Offset(3.0, 0.4),
        anchor: Offset.zero,
        settings: const SnapSettings(grid: false),
      );
      expect(hit.point, const Offset(3.0, 0));
    });

    test('a wall drawn mostly up stays vertical', () {
      final hit = resolve(
        const Offset(0.4, 3.0),
        anchor: Offset.zero,
        settings: const SnapSettings(grid: false),
      );
      expect(hit.point, const Offset(0, 3.0));
    });

    test('the free end still lands on the grid', () {
      final hit = resolve(const Offset(3.13, 0.4), anchor: Offset.zero);
      expect(hit.point, const Offset(3.25, 0));
    });

    test('is off when ortho is off', () {
      final hit = resolve(
        const Offset(3.0, 0.4),
        anchor: Offset.zero,
        settings: const SnapSettings(grid: false, ortho: false),
      );
      expect(hit.kind, SnapKind.free);
      expect(hit.point, const Offset(3.0, 0.4));
    });
  });

  group('geometry', () {
    test('a perpendicular that falls outside the wall is not a snap', () {
      expect(
        footOfPerpendicular(
          const Offset(6, 3),
          Offset.zero,
          const Offset(4, 0),
        ),
        isNull,
      );
    });

    test('the nearest point on a wall is clamped to its ends', () {
      expect(
        nearestOnSegment(const Offset(-3, 1), Offset.zero, const Offset(4, 0)),
        Offset.zero,
      );
    });

    test('angles are read anticlockwise from east', () {
      expect(segmentAngleDeg(Offset.zero, const Offset(0, 5)), 90);
      expect(segmentAngleDeg(Offset.zero, const Offset(-5, 0)), 180);
      expect(segmentAngleDeg(Offset.zero, const Offset(0, -5)), 270);
      expect(segmentAngleDeg(Offset.zero, const Offset(3, 3)), 45);
    });

    test('a length is written as the sheet writes it: bare millimetres', () {
      // One formatter, not two: drawing_units.dart says why - the sheet prints
      // whole millimetres with the unit stated once, and the screen that draws
      // the line is a picture of that sheet, so 5 m is '5000', not '5.00 m'.
      // This test still expected the old metres spelling.
      expect(lengthText(5), '5000');
      expect(lengthText(4.756), '4756');
    });

    test('an angle is written without a pointless decimal', () {
      expect(angleText(90), '90');
      expect(angleText(45.5), '45.5');
    });
  });
}
