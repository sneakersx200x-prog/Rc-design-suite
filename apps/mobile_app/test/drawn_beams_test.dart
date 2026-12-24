import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/beams_store.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/member_graph.dart';
import 'package:astruct/project_store.dart';

import 'loads_fixture.dart';

// A drawn member is the only thing that can reach a column off the grid, and a
// member that reaches nothing is a line on a drawing. The graph is asked the
// plain question - does each end stand on a column - and it answers with the
// column's name or with the coordinate where nothing is.
//
// Nothing in it invents a node to close the answer: a gap is a gap, named the
// way the outline names the distance that stops it closing.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory docs;
  late ProjectStore store;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('astruct-beams');
    store = ProjectStore(docsRoot: docs);
    AppState.instance.store = store;
    await AppState.instance.createProject(
      name: 'كمرات مرسومة',
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 3,
      storeyHeightM: 3.1,
    );
    // The design load the test designs on, written as the seven inputs a
    // project stores: the project is handed loads, not a factored result.
    putLoadsFor(AppState.instance.project!, 10);
  });

  tearDown(() async {
    store.dispose();
    if (await docs.exists()) await docs.delete(recursive: true);
    AppState.instance.project = null;
  });

  BuildingModel modelWith({
    List<DrawnColumn>? columns,
    List<DrawnBeam>? beams,
  }) {
    final base = AppState.instance.model;
    return BuildingModel(
      xSpans: base.xSpans,
      ySpans: base.ySpans,
      floors: base.floors,
      storeyHeightM: base.storeyHeightM,
      columnSideM: base.columnSideM,
      drawnColumns: columns,
      drawnBeams: beams,
    );
  }

  test('a member is one row in and one row out', () {
    saveBeamRow(const BeamInput(id: 'D1', x0: 5, y0: 6, x1: 7.25, y1: 4.25));
    saveBeamRow(const BeamInput(id: 'D2', x0: 0, y0: 0, x1: 0, y1: 6));
    expect((projectBeams() ?? const <BeamInput>[]).length, 2);
    // The same name replaces the row instead of adding a second one.
    saveBeamRow(const BeamInput(id: 'D1', x0: 5, y0: 6, x1: 10, y1: 6));
    final after = projectBeams() ?? const <BeamInput>[];
    expect(after.map((b) => b.id).toList(), ['D1', 'D2']);
    expect(after.first.x1, 10.0);
    deleteBeamRow('D1');
    expect((projectBeams() ?? const <BeamInput>[]).map((b) => b.id), ['D2']);
  });

  test('a member between a grid column and a placed column reaches both', () {
    final m = modelWith(
      columns: const [
        DrawnColumn(id: 'P1', xM: 7.25, yM: 4.25, cellM2: 20, kind: 'interior'),
      ],
      beams: const [DrawnBeam(id: 'D1', x0: 5, y0: 6, x1: 7.25, y1: 4.25)],
    );
    final gridAt56 = m.columns.firstWhere((c) => c.xM == 5 && c.yM == 6);
    final g = memberGraph(m)!;
    expect(g.members, hasLength(1));
    expect(g.members.single.startColumn, gridAt56.id);
    expect(g.members.single.endColumn, 'P1');
    expect(g.gaps, isEmpty);
    expect(g.complete, isTrue);
    expect(g.reachedColumns, containsAll([gridAt56.id, 'P1']));
    // ignore: avoid_print
    print(
      'MEMBER GRAPH members=${g.members.length} gaps=${g.gaps.length} '
      'reached=${g.reachedColumns.length} of ${g.columns.length} columns',
    );
  });

  test('an end that stands on nothing is named by its coordinate', () {
    final m = modelWith(
      columns: const [
        DrawnColumn(id: 'P1', xM: 7.25, yM: 4.25, cellM2: 20, kind: 'interior'),
      ],
      beams: const [
        // One end on the placed column, one end in the middle of nothing.
        DrawnBeam(id: 'D1', x0: 7.25, y0: 4.25, x1: 2.50, y1: 3.00),
      ],
    );
    final g = memberGraph(m)!;
    expect(g.complete, isFalse);
    expect(g.gaps, hasLength(1));
    final gap = g.gaps.single;
    expect(gap.member, 'D1');
    expect(gap.x, 2.50);
    expect(gap.y, 3.00);
    expect(gap.atStart, isFalse);
    // Nothing was invented to close it: the column count is the same, and the
    // member is still the one member.
    expect(g.members, hasLength(1));
    expect(g.columns, hasLength(m.columns.length + 1));
    // ignore: avoid_print
    print(
      'MEMBER GAP ${gap.member} at (${gap.x.toStringAsFixed(2)}, '
      '${gap.y.toStringAsFixed(2)}) start=${gap.atStart}',
    );
  });

  test('no drawn member means no graph, and the grid stands alone', () {
    expect(memberGraph(modelWith()), isNull);
  });

  test('a placed column nothing reaches is a column standing alone', () {
    final m = modelWith(
      columns: const [
        DrawnColumn(id: 'P1', xM: 7.25, yM: 4.25, cellM2: 20, kind: 'interior'),
      ],
    );
    // No member at all: the graph is null, so nothing claims the column is
    // reachable.
    expect(memberGraph(m), isNull);
  });
}
