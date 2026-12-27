import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';

/// cl 6-4-2: the building counts as braced only when the concrete walls are
/// there and the four conditions are confirmed. The code cannot check any of
/// them from the model, so the checklist is the user's confirmations, and
/// anything short of all five stays on the unbraced limits.
void main() {
  const none = ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400);

  test('nothing confirmed is unknown, not braced', () {
    expect(none.braceResolved, BraceState.unknown);
    expect(none.isBraced, isFalse);
    expect(none.braceNote, isNotNull);
    expect(none.braceAllConfirmed, isFalse);
  });

  test('the checklist carries the clause wording, not a label', () {
    expect(none.braceChecklist, hasLength(5));
    final text = none.braceChecklist.map((c) => c.clause).join(' | ');
    // The wall precondition and the four conditions, in the clause's own words.
    expect(text, contains('حوائط خرسانية مستمرة بكامل ارتفاع المبنى'));
    expect(text, contains('توزيع متماثل تقريبا في المسقط'));
    expect(text, contains('لا فتحات كبيرة تؤثر على تشكلات القص'));
    expect(text, contains('لا تغير فجائي في الجساءة على الارتفاع'));
    expect(text, contains('انتظام الأحمال على كامل الارتفاع'));
    expect(none.braceUnconfirmed, hasLength(5));
  });

  test('four of five confirmed still leaves it unknown', () {
    const four = ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, 
      fcu: 30,
      fy: 400,
      braceWallsConcrete: true,
      braceSymmetric: true,
      braceNoLargeOpenings: true,
      braceNoSuddenStiffness: true,
    );
    expect(four.braceResolved, BraceState.unknown);
    expect(four.isBraced, isFalse);
    expect(
      four.braceUnconfirmed.single.clause,
      'انتظام الأحمال على كامل الارتفاع',
    );
  });

  test('all five confirmed is braced and drops the note', () {
    const all = ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, 
      fcu: 30,
      fy: 400,
      braceWallsConcrete: true,
      braceSymmetric: true,
      braceNoLargeOpenings: true,
      braceNoSuddenStiffness: true,
      braceUniformLoads: true,
    );
    expect(all.braceAllConfirmed, isTrue);
    expect(all.braceResolved, BraceState.braced);
    expect(all.isBraced, isTrue);
    expect(all.braceNote, isNull);
    expect(all.braceUnconfirmed, isEmpty);
  });

  test('brick walls confirmed four times is still not braced', () {
    // The precondition the clause puts before the four conditions: the walls
    // have to be concrete, full height, tied to the foundations.
    const brick = ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, 
      fcu: 30,
      fy: 400,
      braceSymmetric: true,
      braceNoLargeOpenings: true,
      braceNoSuddenStiffness: true,
      braceUniformLoads: true,
    );
    expect(brick.braceResolved, BraceState.unknown);
    expect(brick.braceUnconfirmed.single.code, '6-4-2 · و');
  });

  test('a declared state beats the checklist both ways', () {
    const declaredBraced = ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, 
      fcu: 30,
      fy: 400,
      brace: BraceState.braced,
    );
    expect(declaredBraced.braceResolved, BraceState.braced);
    expect(declaredBraced.isBraced, isTrue);

    const declaredUnbraced = ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, 
      fcu: 30,
      fy: 400,
      brace: BraceState.unbraced,
      braceWallsConcrete: true,
      braceSymmetric: true,
      braceNoLargeOpenings: true,
      braceNoSuddenStiffness: true,
      braceUniformLoads: true,
    );
    expect(declaredUnbraced.braceResolved, BraceState.unbraced);
    expect(declaredUnbraced.isBraced, isFalse);
  });
}
