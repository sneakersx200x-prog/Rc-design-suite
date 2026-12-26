// Where a footing's moment comes from.
//
// The settled column design owns the section and the base moment together, and
// the frame's own number reaches the row through that design and nowhere else.
// These tests pin the three things that were ways the app could print a footing
// for a building it never analysed:
//
//   1. A row seeded from the model starts on the frame's moment at the column's
//      base - the fixed end, not the joint one floor up - not on a zero.
//   2. A design that has not settled leaves the moment missing, not zero.
//   3. When the moment in use is below the frame's, the row is flagged for
//      review and says both numbers.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/building_chain.dart';
import 'package:astruct/load_chain.dart';

import 'full_project_fixture.dart';

void main() {
  // One shared footing project: a value left behind is a footing the next test
  // did not enter.
  setUp(() {
    FootingsProject.resetShared();
  });

  // The design and the screens read the project: with no grades, cover, loads
  // or building they refuse, and a refusal is not what these tests check.
  setUp(installFullProject);
  tearDown(clearFullProject);

  BuildingModel model() =>
      BuildingModel(xSpans: const [5, 5, 5], ySpans: const [6, 6], floors: 5);

  test('the row starts on the settled design\'s base moment', () {
    final m = model();
    final design = AppState.instance.settledColumns;
    expect(design, isNotNull, reason: 'the fixture settles a design');
    final rows = FootingsProject.fromModel(
      m,
      BuildingChain.build(m),
      columnDesign: design,
    );

    final id = m.columns.first.id;
    final group = design!.groups.firstWhere((g) => g.code == '$id-G1');
    final row = rows.columns.firstWhere((c) => c.code == id);
    // The number in use is the frame's base moment for this column, and it is
    // the design's own number: one design, one moment.
    expect(row.mxKNm, closeTo(group.mxBaseKNm, 1e-9));
    expect(row.myKNm, closeTo(group.myBaseKNm, 1e-9));
    expect(row.frameMxKNm, closeTo(group.mxBaseKNm, 1e-9));
    expect(row.frameMyKNm, closeTo(group.myBaseKNm, 1e-9));
    // Not his: the row may refresh it, and it is not an axial-only row.
    expect(row.momentsEntered, isFalse);
    expect(row.momentsFromFrame, isTrue);
    expect(row.hasMoments, isTrue);
    // The section is the design's too, not the model's provisional 500.
    expect(row.columnBMm, closeTo(group.bMm, 1e-9));
  });

  test('a moment below the frame is flagged, with both numbers', () {
    final m = model();
    final rows = FootingsProject.fromModel(
      m,
      BuildingChain.build(m),
      columnDesign: AppState.instance.settledColumns,
    );
    final row = rows.columns.firstWhere((c) => c.code == m.columns.first.id);
    expect(row.momentBelowFrame, isFalse, reason: 'in use equals the frame');

    // He types a smaller number. The design stays his; the row says what it is.
    row.mxKNm = row.frameMxKNm! * 0.5;
    expect(row.momentBelowFrame, isTrue);
    expect(row.momentDifferenceText, isNotNull);

    // Above the frame is his call, and not a review.
    row.mxKNm = row.frameMxKNm! * 1.5;
    expect(row.momentBelowFrame, isFalse);
  });

  test('a design that has not settled leaves the moment missing, not zero', () {
    final m = model();
    final rows = FootingsProject.fromModel(m, BuildingChain.build(m));
    final row = rows.columns.firstWhere((c) => c.code == m.columns.first.id);
    expect(row.momentsFromFrame, isFalse);
    expect(row.momentsEntered, isFalse);
    expect(row.hasMoments, isFalse);
    expect(row.frameMxKNm, isNull);
  });
}
