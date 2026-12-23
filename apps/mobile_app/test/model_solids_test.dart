import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/design/model_solids.dart';

void main() {
  final model = BuildingModel(designLoadKnm2: 12.853);

  test('no two elements share volume', () {
    final solids = buildSolids(model);
    expect(solids.length, greaterThan(20));
    for (var i = 0; i < solids.length; i++) {
      for (var j = i + 1; j < solids.length; j++) {
        final v = solids[i].overlapWith(solids[j]);
        expect(
          v,
          lessThan(1e-9),
          reason:
              '${solids[i].kind} at ${solids[i].x0},${solids[i].y0},${solids[i].z0} '
              'overlaps ${solids[j].kind} at ${solids[j].x0},${solids[j].y0},${solids[j].z0} '
              'by $v m3',
        );
      }
    }
  });

  test('every element is a real volume', () {
    for (final s in buildSolids(model)) {
      expect(s.volumeM3, greaterThan(0));
    }
  });

  test(
    'the slab top is at the floor level and the beams hang below its soffit',
    () {
      final solids = buildSolids(model);
      final slab = solids.firstWhere((s) => s.kind == SolidKind.slab);
      expect(slab.z1, closeTo(model.storeyHeightM, 1e-9));
      expect(slab.z1 - slab.z0, closeTo(model.slabThicknessM, 1e-9));
      final beam = solids.firstWhere((s) => s.kind == SolidKind.beam);
      expect(beam.z1, closeTo(slab.z0, 1e-9));
    },
  );

  test('a beam stops at the column face', () {
    final solids = buildSolids(model);
    final half = model.columnSideM / 2;
    for (final b in solids.where((s) => s.kind == SolidKind.beam)) {
      final xs = model.xLines;
      final ys = model.yLines;
      // A beam running in X starts on a grid line plus half a column.
      final startsOnFace = xs.any((x) => (b.x0 - (x + half)).abs() < 1e-9);
      final startsOnFaceY = ys.any((y) => (b.y0 - (y + half)).abs() < 1e-9);
      expect(startsOnFace || startsOnFaceY, isTrue);
    }
  });
}
