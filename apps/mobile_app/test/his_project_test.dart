import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/his_project.dart';

// His building, as a project. The test proves the two things that make the
// comparison worth anything: the model is built from his grid, floors and
// loads, and every value carries the cell it came from. A value with no cell
// is a value we invented, and an invented value makes the comparison prove
// nothing.

void main() {
  final project = hisProject();

  test('the model is his grid, his storeys and his overall height', () {
    final model = project.model;
    expect(model.xSpans, const [5, 5, 5]);
    expect(model.ySpans, const [6, 6]);
    expect(model.columns.length, 12, reason: 'four grid lines by three');
    expect(model.floors, 5);
    expect(model.heightM, closeTo(15.5, 1e-9));
    expect(model.widthM, closeTo(15, 1e-9));
  });

  test('his loads are the ones the model carries', () {
    final loads = project.model.loads;
    expect(loads.slabSelfKnm2, 3.500);
    expect(loads.sdlKnm2, 3.395);
    expect(loads.liveKnm2, 2.000);
    expect(loads.deadFactor, 1.400);
    expect(loads.liveFactor, 1.600);
    expect(loads.wallKnm, 11.024);
    expect(loads.factoredKnm2, closeTo(12.853, 0.0005));
    expect(
      project.model.designLoadKnm2,
      closeTo(12.853, 0.0005),
      reason: 'his Loads C32',
    );
  });

  test('every value carries the cell it came from', () {
    expect(project.provenance.length, greaterThan(20));
    for (final cell in project.provenance) {
      expect(cell.cell, isNotEmpty, reason: cell.field);
      expect(
        RegExp(r'^[A-Z][A-Za-z]+ [A-Z]{1,2}\d').hasMatch(cell.cell),
        isTrue,
        reason: '${cell.field} cites "${cell.cell}", which is not a sheet cell',
      );
      expect(cell.value, isNotEmpty, reason: cell.field);
    }
    for (final cell in project.hisSummary) {
      expect(cell.cell, isNotEmpty, reason: cell.field);
      expect(cell.value, isNotEmpty, reason: cell.field);
    }
  });

  test('his twelve footings are all here, with their loads', () {
    expect(project.footings.length, 12);
    expect(project.footings.map((f) => f.code).toList(), [
      for (var i = 1; i <= 12; i++) 'F$i',
    ]);
    final f5 = project.footings.firstWhere((f) => f.code == 'F5');
    expect(f5.type, 1, reason: 'F5 is his interior footing, Footings D19');
    expect(f5.puKN, closeTo(2872.90259074102, 1e-6));
    expect(f5.psKN, closeTo(1988.21042127452, 1e-6));
    expect(f5.sizeBM, 3.20, reason: 'his own design, Footings R19');
    final f2 = project.footings.firstWhere((f) => f.code == 'F2');
    expect(f2.columnBMm, 450, reason: 'his 450 column, Footings F12');
    expect(f2.puKN, closeTo(1997.81822037051, 1e-6));
    for (final f in project.footings) {
      expect(f.sizeBM, greaterThan(0), reason: f.code);
      expect(f.sizeLM, greaterThan(0), reason: f.code);
      expect(f.row, greaterThan(0), reason: f.code);
    }
  });

  test('what his book does not state is listed, not filled in', () {
    expect(project.missing, isNotEmpty);
    expect(
      project.missing.join(' '),
      contains('representative positions'),
      reason: 'the per-column upper-group section is not in his book',
    );
    expect(project.missing.join(' '), contains('not stated anywhere'));
  });

  test('the summary cells that disagree with his own rows are named', () {
    final stale = project.staleSummaryCells.join(' ');
    expect(stale, contains('24'));
    expect(stale, contains('six active blocks'));
    expect(stale, contains('eighteen inactive rows'));
    expect(project.staleSummaryCells.length, greaterThanOrEqualTo(2));
  });
}
