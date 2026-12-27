import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_biaxial_check.dart';
import 'package:astruct/column_engine.dart';

// The strain-compatibility cross-check is his sheet's DG to DL block. These hold
// it to his own cached numbers, hold the guards he puts on it, and hold the
// promise that it never moves the governing check.

void main() {
  test('his C5-G1 comes out on his own numbers', () {
    // Columns DG74 = 247.288526721905 and DH74 = 240.278418069557, at
    // Pu = AV74 = 2633.75291159704, b = h = 500, d' = 41, 4 bars on the h face
    // and 3 on the b face, fcu 30 and fy 400.
    final r = strainCompatCheck(
      bMm: 500,
      hMm: 500,
      dPrimeMm: 41,
      barsFaceB: 3,
      barsFaceH: 4,
      barDiaMm: 16,
      fcu: 30,
      fy: 400,
      puKN: 2633.75291159704,
      mEqXKNm: 65.8438227899261,
      mEqYKNm: 113.54217263528307,
    );
    expect(r.mCapXKNm, closeTo(247.288526721905, 0.01));
    expect(r.mCapYKNm, closeTo(240.278418069557, 0.01));
    // The walk lands on his own depth, DX74 = 427.001953125 mm.
    expect(r.neutralAxisXMm, closeTo(427.001953125, 1e-6));
    expect(r.valid, isTrue);
  });

  test('the square section is symmetric in the two directions', () {
    final r = strainCompatCheck(
      bMm: 500,
      hMm: 500,
      dPrimeMm: 41,
      barsFaceB: 3,
      barsFaceH: 4,
      barDiaMm: 16,
      fcu: 30,
      fy: 400,
      puKN: 2633.75291159704,
      mEqXKNm: 65.84,
      mEqYKNm: 113.54,
    );
    // Same section both ways but not the same bar count on the faces, so the
    // two capacities differ; what must hold is that they are both finite,
    // positive, and within a few per cent of each other.
    expect(r.mCapXKNm, greaterThan(0));
    expect(r.mCapYKNm, greaterThan(0));
    expect((r.mCapXKNm - r.mCapYKNm).abs() / r.mCapXKNm, lessThan(0.05));
  });

  test('a layout that is not a perimeter ring is refused', () {
    final r = strainCompatCheck(
      bMm: 500,
      hMm: 500,
      dPrimeMm: 41,
      barsFaceB: 1,
      barsFaceH: 4,
      barDiaMm: 16,
      fcu: 30,
      fy: 400,
      puKN: 1000,
      mEqXKNm: 50,
      mEqYKNm: 50,
    );
    expect(r.valid, isFalse);
    expect(r.note, contains('not a perimeter ring'));
  });

  test('a design axial beyond the section range is reported, not guessed', () {
    final r = strainCompatCheck(
      bMm: 300,
      hMm: 300,
      dPrimeMm: 41,
      barsFaceB: 3,
      barsFaceH: 4,
      barDiaMm: 16,
      fcu: 30,
      fy: 400,
      puKN: 9000,
      mEqXKNm: 50,
      mEqYKNm: 50,
    );
    expect(r.valid, isFalse);
    expect(r.note, contains('out of range'));
  });

  test('the cross-check never moves the governing check', () {
    // The card's verdict comes from axialUtil and bendingUtil, which are the
    // design path's. Nothing in the cross-check writes to the row.
    final design = modelColumnDesign(
      BuildingModel(),
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    final before = design.groups
        .map(
          (g) =>
              '${g.code} ${g.axialUtil.toStringAsFixed(6)} '
              '${g.bendingUtil.toStringAsFixed(6)} ${g.bMm.toStringAsFixed(0)}',
        )
        .toList();
    for (final g in design.groups) {
      final c = design.config;
      strainCompatCheck(
        bMm: g.bMm,
        hMm: g.hMm,
        dPrimeMm: c.coverMm + g.stirrupDiaMm + g.barDiaMm / 2,
        barsFaceB: g.barsPerFaceB,
        barsFaceH: g.barsPerFaceH,
        barDiaMm: g.barDiaMm,
        fcu: c.fcu!,
        fy: c.fy!,
        puKN: g.puKN,
        mEqXKNm: g.mEqXKNm,
        mEqYKNm: g.mEqYKNm,
      );
    }
    final after = design.groups
        .map(
          (g) =>
              '${g.code} ${g.axialUtil.toStringAsFixed(6)} '
              '${g.bendingUtil.toStringAsFixed(6)} ${g.bMm.toStringAsFixed(0)}',
        )
        .toList();
    expect(after, before);
  });
}
