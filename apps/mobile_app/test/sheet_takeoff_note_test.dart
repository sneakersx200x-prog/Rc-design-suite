// The sheet's take-off belongs to the sheet's building and to no other.
//
// The report prints it beside our own figure only when the project on screen is
// that building: 15 x 12 m, five floors, a 140 mm slab. These tests are the
// guard on that condition, so a later change cannot widen it and put one
// building's take-off on another building's report.

import 'package:astruct/building_model.dart';
import 'package:astruct/report/project_report_button.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the sheet\'s own building gets the take-off line', () {
    final m = BuildingModel();
    expect(m.widthM, 15);
    expect(m.depthM, 12);
    expect(m.floors, 5);
    expect(isSheetBuilding(m), isTrue);
    final note = sheetTakeoffNote(m);
    expect(note, isNotNull);
    expect(note, contains('275.01'));
    expect(note, contains('292.14'));
  });

  test('one floor more, and there is no comparison', () {
    expect(isSheetBuilding(BuildingModel(floors: 6)), isFalse);
    expect(sheetTakeoffNote(BuildingModel(floors: 6)), isNull);
  });

  test('a different slab, a different plan, or a different depth: none', () {
    expect(isSheetBuilding(BuildingModel(slabThicknessM: 0.18)), isFalse);
    expect(isSheetBuilding(BuildingModel(xSpans: const [5, 5, 5, 4])), isFalse);
    expect(isSheetBuilding(BuildingModel(ySpans: const [6, 6, 3])), isFalse);
  });
}
