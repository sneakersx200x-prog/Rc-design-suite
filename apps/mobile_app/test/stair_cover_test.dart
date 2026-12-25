// The stair's cover comes from the cover module, not from a default in the
// stair. These tests hold the three cases the code allows: the fire row
// governing, the durability row governing, and the plaster note closing the
// gap so the concrete cover stays where he put it.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/cover_inputs.dart';
import 'package:astruct/dxf/stair_sheet.dart';
import 'package:astruct/stair_cover.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stairs_project.dart';

// A stair design needs the project's concrete grade; its cover comes from this module.
StairsProject _stairWithCoverModule(CoverInputs covers) =>
    StairsProject(base: const StairInput(fy: 400, fcu: 30, coverMm: 20))
      ..covers = covers;

void main() {
  // One shared stair project: a flight left behind is a flight
  // the next test did not enter.
  setUp(() {
    StairsProject.resetShared();
  });

  test('with no durability value read, the fire row governs at 25 mm', () {
    // جدول ٢-٢٥ at two hours: 25 mm of cover for a slab. Nothing else claims a
    // value, so the stair is designed at 25 and the sheet says why.
    final cover = StairCover.forStair(const CoverInputs());
    expect(cover.mm, 25);
    expect(cover.governs, 'fire');
    expect(cover.fireMm, 25);
    expect(
      cover.line,
      '25 mm - fire governs (carbonate aggregate, 2 h, Table 2-25). '
      'Durability not entered.',
    );
  });

  test(
    'a durability value of 35 governs, and the fire row is met beside it',
    () {
      final cover = StairCover.forStair(
        const CoverInputs(durabilityCoverMm: 35),
      );
      expect(cover.mm, 35);
      expect(cover.governs, 'durability');
      expect(
        cover.line,
        '35 mm - durability governs (carbonate aggregate, 2 h, Table 2-25), '
        'fire 25 mm',
      );
    },
  );

  test('25 mm of cement plaster closes the gap and the cover stays at 20', () {
    // Note (أ) on p 2-41: 0.6 of the plaster counts, so 20 + 15 = 35 meets the
    // durability row without moving the steel.
    final cover = StairCover.forStair(
      const CoverInputs(
        durabilityCoverMm: 35,
        slabPlasterMm: 25,
        slabPlasterType: PlasterType.cementMortar,
      ),
    );
    expect(cover.plasterEquivalentMm, closeTo(15, 1e-9));
    expect(cover.mm, 20);
    expect(cover.governs, 'durability');
    expect(cover.line, contains('plaster adds 15 mm'));
  });

  test('the stair designs at the cover the module decided', () {
    final stair = _stairWithCoverModule(
      const CoverInputs(durabilityCoverMm: 35),
    );
    expect(stair.cover.mm, 35);
    expect(
      stair.detail.coverMm,
      35,
      reason: 'the detail is designed at the governing cover',
    );
    // And without covers it falls back to what he typed, saying so.
    final bare = StairsProject(
      base: const StairInput(fy: 400, fcu: 30, coverMm: 20),
    );
    expect(bare.cover.governs, 'input');
    expect(bare.detail.coverMm, bare.base.coverMm);
  });

  test('the sheet prints the cover and the check that governs it', () {
    final stair = _stairWithCoverModule(
      const CoverInputs(durabilityCoverMm: 35),
    );
    final dxf = stairSheetDxf(
      detail: stair.detail,
      projectName: 'Cover test',
      levelNote: '3.000 m',
      cover: stair.cover,
      date: DateTime(2026, 12, 23),
    ).toDxf();
    expect(
      dxf,
      contains(
        'COVER: 35 mm - durability governs (carbonate aggregate, 2 h, '
        'Table 2-25), fire 25 mm',
      ),
    );
  });
}
