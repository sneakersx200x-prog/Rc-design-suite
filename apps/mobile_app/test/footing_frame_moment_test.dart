// Where a footing's moment comes from.
//
// Three things are pinned here, and each was a way the app could print a
// footing for a building it never analysed:
//
//   1. A project seeded from the model starts on the frame's first-storey
//      moment for that column, not on a zero.
//   2. A column the analysis did not reach has no moment at all - not a zero -
//      and is marked as not entered, which is what the screen shows as an
//      empty box.
//   3. When the moment in use is below the frame's, the row is flagged for
//      review and says both numbers.
//
// The fourth is the storey question: the value is the bottom storey's moment,
// taken by name, because a footing under a basement wall is not the first
// storey and must not silently inherit its number.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/load_chain.dart';

void main() {
  final model = BuildingModel();
  final chain = LoadChain.build(model);
  final first = model.columns.first.id;
  final second = model.columns[1].id;

  test('the footing starts on the frame moment of its own first storey', () {
    final rows = FootingsProject.fromModel(
      model,
      chain,
      frameMoments: {
        first: (mx: 49.9, my: 81.0),
        second: (mx: null, my: null),
      },
    );

    final c1 = rows.columns.firstWhere((c) => c.code == first);
    expect(c1.mxKNm, 49.9);
    expect(c1.myKNm, 81.0);
    expect(c1.momentsEntered, isTrue,
        reason: 'the analysis ran, so the row carries its moment');
    expect(c1.frameMxKNm, 49.9);

    // No analysis behind it: the moment is absent, not zero, and the row says
    // so. That is the difference between "not entered" and "0".
    final c2 = rows.columns.firstWhere((c) => c.code == second);
    expect(c2.momentsEntered, isFalse);
    expect(c2.frameMxKNm, isNull);
  });

  test('a moment below the frame is flagged, with both numbers', () {
    final rows = FootingsProject.fromModel(
      model,
      chain,
      frameMoments: {
        first: (mx: 49.9, my: 81.0),
      },
    );
    final c1 = rows.columns.firstWhere((c) => c.code == first);
    expect(c1.momentBelowFrame, isFalse, reason: 'in use equals the frame');

    // He types a smaller number. The design stays his; the row says what it is.
    c1.mxKNm = 20.0;
    expect(c1.momentBelowFrame, isTrue);
    expect(c1.momentDifferenceText, 'Mx 20.0 / 49.9');

    // Above the frame is his call, and not a review.
    c1.mxKNm = 60.0;
    expect(c1.momentBelowFrame, isFalse);
  });

  test('the first storey is named, not whichever index is at hand', () {
    // Bottom first: 12.0 is the base joint, 30.0 the one above it.
    expect(FootingsProject.firstStoreyFrameMoment([12.0, 30.0]), 12.0);
    // No analysis, no number.
    expect(FootingsProject.firstStoreyFrameMoment(const []), isNull);
  });
}
