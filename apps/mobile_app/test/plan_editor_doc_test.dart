import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_to_model.dart';

void main() {
  PlanDoc rectangle() => PlanDoc.empty
      .addWall(Offset.zero, const Offset(6, 0), thicknessM: 0.25)
      .addWall(const Offset(6, 0), const Offset(6, 4), thicknessM: 0.25)
      .addWall(const Offset(6, 4), const Offset(0, 4), thicknessM: 0.25)
      .addWall(const Offset(0, 4), Offset.zero, thicknessM: 0.25);

  group('the drawing', () {
    test('a wall is added with its own id and its length', () {
      final d = PlanDoc.empty.addWall(
        Offset.zero,
        const Offset(5, 0),
        thicknessM: 0.25,
      );
      expect(d.walls, hasLength(1));
      expect(d.walls.single.id, 'W1');
      expect(d.walls.single.lengthM, 5);
      expect(d.totalWallLengthM, 5);
    });

    test('a wall of no length is not a wall', () {
      final d = PlanDoc.empty;
      expect(
        identical(
          d.addWall(Offset.zero, const Offset(0.001, 0), thicknessM: 0.25),
          d,
        ),
        isTrue,
      );
    });

    test('a column is one to a point', () {
      final d = PlanDoc.empty.addColumn(const Offset(3, 2), sizeM: 0.5);
      expect(d.columns, hasLength(1));
      final again = d.addColumn(const Offset(3, 2), sizeM: 0.5);
      expect(identical(again, d), isTrue);
      expect(again.columns, hasLength(1));
    });

    test('removing an element that is not there changes nothing', () {
      final d = rectangle();
      expect(identical(d.remove('nope'), d), isTrue);
    });

    test(
      'the drawing knows the rectangle it occupies, wall thickness included',
      () {
        final b = rectangle().bounds!;
        expect(b.minX, closeTo(-0.125, 1e-9));
        expect(b.minY, closeTo(-0.125, 1e-9));
        expect(b.maxX, closeTo(6.125, 1e-9));
        expect(b.maxY, closeTo(4.125, 1e-9));
        expect(b.width, closeTo(6.25, 1e-9));
        expect(b.height, closeTo(4.25, 1e-9));
      },
    );

    test('a tap near a wall picks the wall', () {
      final d = rectangle();
      final hit = d.hitTest(const Offset(3, 0.08));
      expect(hit, isNotNull);
      expect(hit!.kind, PlanHitKind.run);
      expect(d.hitTest(const Offset(3, 2)), isNull);
    });

    test('a column sitting on a wall can still be picked', () {
      final d = rectangle().addColumn(const Offset(3, 0), sizeM: 0.5);
      expect(d.hitTest(const Offset(3, 0))!.kind, PlanHitKind.column);
    });

    test('the drawing survives being written down and read back', () {
      final d = rectangle().addColumn(const Offset(3, 0), sizeM: 0.5);
      final back = PlanDoc.fromJson(d.toJson());
      expect(back.walls.map((w) => w.id), d.walls.map((w) => w.id));
      expect(back.columns.single.at, const Offset(3, 0));
      expect(back.seq, d.seq);
    });
  });

  group('undo', () {
    test('takes the drawing back one edit at a time', () {
      final h = PlanHistory();
      final one = h.doc.addWall(
        Offset.zero,
        const Offset(5, 0),
        thicknessM: 0.25,
      );
      h.push(one);
      final two = one.addColumn(const Offset(5, 0), sizeM: 0.5);
      h.push(two);

      expect(h.doc.walls, hasLength(1));
      expect(h.canUndo, isTrue);
      h.undo();
      expect(h.doc.walls, hasLength(1));
      expect(h.doc.columns, isEmpty);
      h.undo();
      expect(h.doc.isEmpty, isTrue);
      expect(h.canUndo, isFalse);
      h.redo();
      h.redo();
      expect(h.doc.columns, hasLength(1));
      expect(h.canRedo, isFalse);
    });

    test('an edit that changed nothing is not an undo step', () {
      final h = PlanHistory();
      final one = h.doc.addWall(
        Offset.zero,
        const Offset(5, 0),
        thicknessM: 0.25,
      );
      h.push(one);
      h.push(one);
      expect(h.undoDepth, 1);
    });

    test('a new edit after an undo drops the redo', () {
      final h = PlanHistory();
      final one = h.doc.addWall(
        Offset.zero,
        const Offset(5, 0),
        thicknessM: 0.25,
      );
      h.push(one);
      h.undo();
      expect(h.canRedo, isTrue);
      h.push(one.addColumn(const Offset(0, 0), sizeM: 0.5));
      expect(h.canRedo, isFalse);
    });
  });

  group('the drawing as a grid', () {
    test('four columns on a rectangle are a complete grid', () {
      var d = PlanDoc.empty;
      for (final p in const [
        Offset(0, 0),
        Offset(6, 0),
        Offset(0, 4),
        Offset(6, 4),
      ]) {
        d = d.addColumn(p, sizeM: 0.5);
      }
      final g = DrawnGrid.of(d)!;
      expect(g.isComplete, isTrue);
      expect(g.xs, [0, 6]);
      expect(g.ys, [0, 4]);
      expect(g.xSpans, [6]);
      expect(g.ySpans, [4]);
      expect(g.widthM, 6);
      expect(g.depthM, 4);
    });

    test('a missing intersection is reported, not filled in', () {
      var d = PlanDoc.empty;
      for (final p in const [Offset(0, 0), Offset(6, 0), Offset(0, 4)]) {
        d = d.addColumn(p, sizeM: 0.5);
      }
      final g = DrawnGrid.of(d)!;
      expect(g.isComplete, isFalse);
      expect(g.present, 3);
      expect(g.expected, 4);
    });

    test('columns a millimetre apart are one grid line', () {
      var d = PlanDoc.empty;
      for (final p in const [
        Offset(0, 0),
        Offset(6, 0),
        Offset(0, 4),
        Offset(6.01, 4),
      ]) {
        d = d.addColumn(p, sizeM: 0.5);
      }
      final g = DrawnGrid.of(d)!;
      expect(g.xs, hasLength(2));
      expect(g.isComplete, isTrue);
    });

    test('two columns on one line are not a grid', () {
      final d = PlanDoc.empty
          .addColumn(Offset.zero, sizeM: 0.5)
          .addColumn(const Offset(6, 0), sizeM: 0.5);
      expect(DrawnGrid.of(d), isNull);
    });
  });
}
