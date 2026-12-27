import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/line_frame.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

// Rule: a value the analysis has not produced is absent, never zero.
//
// The column design used to take a joint moment of 0.0 when the frame for its
// line was not there, and design a section on it. A zero moment is not a
// missing analysis: it is a column designed as if it carried no bending, and
// the section that comes out looks like an answer. The design now refuses those
// columns and names them, and these tests hold it to that.

void main() {
  // The project's grades, set once. The app has no fallback for f_cu and f_y:
  // it was removed on purpose, because a design on grades nobody entered is a
  // design for another building. A test that wants a designed element has to
  // give the project its grades.
  setUp(() {
    AppState.instance.project = Project(
      name: 'grades',
      modules: <String, Map<String, dynamic>>{
        'slab': <String, dynamic>{'fcu': 30, 'fy': 420},
      },
    );
  });
  tearDown(() => AppState.instance.project = null);

  test(
    'with no analysis at all, no column is designed and every one is named',
    () {
      final model = BuildingModel();
      final design = modelColumnDesign(
        model,
        const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
        const {},
        null,
        null,
        const {},
        const {},
      );
      expect(design.groups, isEmpty, reason: 'nothing may be designed');
      expect(design.everyColumnAnalysed, isFalse);
      expect(design.unanalysed.length, model.columns.length);
      expect(design.unanalysed.toSet(), {
        for (final c in model.columns) 'C${c.id}',
      }, reason: 'each refused column is named by its code');
    },
  );

  test(
    'a partial analysis designs the columns it covers and refuses the rest',
    () {
      final model = BuildingModel();
      final line = model.beamLines.first;
      final partial = <String, LineFrameResult>{
        line.name: solveLineFrameEnveloped(model, line)!,
      };
      final design = modelColumnDesign(
        model,
        const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
        const {},
        null,
        null,
        const {},
        partial,
      );
      expect(design.unanalysed, isNotEmpty);
      expect(design.everyColumnAnalysed, isFalse);
      // The columns on the analysed line are designed, and the ones off it are
      // not: no group is printed for a refused column.
      final designed = {for (final g in design.groups) g.code.split('-').first};
      for (final code in design.unanalysed) {
        expect(designed.contains(code), isFalse, reason: '$code is refused');
      }
      // Every column is either designed or named, and never both.
      expect(
        designed.length + design.unanalysed.length,
        model.columns.length,
        reason: 'no column disappears silently',
      );
    },
  );

  test('the design the app runs covers every column', () {
    final model = BuildingModel();
    final design = modelColumnDesign(
      model,
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    expect(design.everyColumnAnalysed, isTrue);
    expect(design.unanalysed, isEmpty);
    final designed = {for (final g in design.groups) g.code.split('-').first};
    expect(designed.length, model.columns.length);
    // And the moments it designed on are the frame's, not a stand-in zero.
    for (final g in design.groups) {
      expect(g.mxKNm, greaterThan(0));
      expect(g.myKNm, greaterThan(0));
    }
  });

  test('a refused column carries no number a screen could print', () {
    final model = BuildingModel();
    final design = modelColumnDesign(
      model,
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      const {},
      null,
      null,
      const {},
      const {},
    );
    // Not one group, not one size, not one moment: a refusal is not a design
    // with zeros in it.
    expect(design.groups, isEmpty);
    expect(design.maxDimMm, 0);
    expect(design.steelT, 0);
    expect(design.concreteM3, 0);
  });
}
