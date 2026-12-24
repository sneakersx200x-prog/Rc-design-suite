// His Beams sheet's distribution rule, pinned to his own cells, and the
// arithmetic that says what the rule does to a panel.
//
// The rule lives in one place, slab_load_distribution.dart. These tests are
// the two independent checks on it: the cells it was transcribed from, and a
// sum worked out from the geometry alone rather than from anything the frame
// reports about itself.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/slab_load_distribution.dart';

void main() {
  // His Loads!C34 = MAX(wu_f, wu_r) = 13.203 in b501q-42bf34a8.xlsx, and his
  // Beams sheet indexes it as wu_s. Every expected value below is a stored
  // value read out of that file, not a number this app computed:
  //
  //   b501q-42bf34a8.xlsx  Beams!P8  = 22.005            (= 13.203 x 5/3)
  //                        Beams!Q8  = 16.50375          (= 13.203 x 5/4)
  //                        Beams!P50 = 25.366875
  //                        Beams!Q50 = 22.2684643414888
  //
  // A pin here is a fact about that file. If the file moves, the pin moves with
  // it and the test says so by failing; what it must never become is a snapshot
  // of the app's own arithmetic, which would keep passing while the app drifts.
  const wu = 13.203;

  test(
    'a 5.0 x 6.0 panel gives his Beams!P8 and Q8 on the short direction',
    () {
      final share = slabShareOnBeam(
        wuKnm2: wu,
        panelWidthM: 5,
        panelDepthM: 6,
        beamAlongX: true, // the X span is the short side of this panel
      );
      // Beams!P8 = 22.005 and Beams!Q8 = 16.50375, both stored values read from
      // b501q. Not "about 22": the cells.
      expect(share.momentKnm, closeTo(22.005, 1e-9));
      expect(share.shearKnm, closeTo(16.50375, 1e-9));
      expect(share.fromPanels, isTrue);
    },
  );

  test('the same panel gives his Beams!P50 and Q50 on the long direction', () {
    final share = slabShareOnBeam(
      wuKnm2: wu,
      panelWidthM: 5,
      panelDepthM: 6,
      beamAlongX: false, // the Y span is the long side
    );
    // Beams!P50 = 25.366875 and Beams!Q50 = 22.2684643414888, both stored in
    // b501q. The closed form here gives 22.2677 against the cell's 22.26846,
    // 0.003 per cent, which is the sheet's own rounding of r and not a
    // different expression: the tolerance is the cell's, the expression is his.
    expect(share.momentKnm, closeTo(25.366875, 1e-9));
    expect(share.shearKnm, closeTo(22.2684643414888, 0.002));
  });

  test('a one-way panel loads the beam across it and nothing along it', () {
    // Slabs!S: r >= 2 is one way. The span the panel spans the short way takes
    // nothing; the beam across it takes w S / 2.
    final along = slabShareOnBeam(
      wuKnm2: wu,
      panelWidthM: 3,
      panelDepthM: 7,
      beamAlongX: true,
    );
    final across = slabShareOnBeam(
      wuKnm2: wu,
      panelWidthM: 3,
      panelDepthM: 7,
      beamAlongX: false,
    );
    expect(along.momentKnm, 0);
    expect(along.shearKnm, 0);
    expect(across.momentKnm, closeTo(wu * 3 / 2, 1e-9));
    expect(across.shearKnm, closeTo(wu * 3 / 2, 1e-9));
  });

  test('the model beam lines carry his Q, not their tributary width', () {
    // The model is on the app's own reference inputs, which are still b501m's:
    // 140 mm slab, 12.853 kN/m2. b501q has 150 mm and 13.203, so these three
    // numbers move when that input is corrected - and they are pinned here so
    // that correction cannot happen silently.
    final model = BuildingModel(); // 5, 5, 5 by 6, 6: his own plan
    final x1 = model.beams.firstWhere((b) => b.id == 'B1');
    expect(x1.tributaryWidthM, closeTo(3.0, 1e-9));
    // The tributary would give 3.0 x 12.853 = 38.56 kN/m. The share is his Q
    // at the app's load, 16.06625, the same number the beam design's shear
    // side reads.
    expect(x1.lineLoadKNm, closeTo(16.06625, 1e-9));
    expect(x1.slabShearKNm, closeTo(16.06625, 1e-9));
    // And the moment side keeps his P, which is the larger of the two.
    expect(x1.slabMomentKNm, closeTo(21.4216666666667, 1e-9));
    expect(x1.fromPanels, isTrue);
  });

  test('the four edges of a panel are measured against the panel itself', () {
    // Arithmetic from the geometry, not from the frame: one 5.0 x 6.0 panel,
    // its two short edges and its two long ones, each share multiplied by the
    // length it runs.
    const s = 5.0, l = 6.0;
    final shortEdge = slabShareOnBeam(
      wuKnm2: wu,
      panelWidthM: s,
      panelDepthM: l,
      beamAlongX: true,
    ).shearKnm!;
    final longEdge = slabShareOnBeam(
      wuKnm2: wu,
      panelWidthM: s,
      panelDepthM: l,
      beamAlongX: false,
    ).shearKnm!;
    final carried = 2 * s * shortEdge + 2 * l * longEdge;
    final panel = wu * s * l;

    // His Q does not divide the panel out. The r^4 branch governs on the long
    // edges at r = 1.2, so the four edges carry 1.091 times the panel.
    expect(carried / panel, closeTo(1.0913, 0.001));
    // The absolute numbers at b501q's load: 432.25 kN of edge against the
    // panel's 396.09. The ratio is the same at any load, because both sides
    // are linear in w; the kN are not.
    expect(carried, closeTo(432.25, 0.05));
    expect(panel, closeTo(396.09, 1e-9));

    // The trapezoid branch alone is the equilibrium one, and it is exact:
    // w S/2 plus w S (2L - S)/2 over the panel is w S L, to the digit. That is
    // the arithmetic behind the 1.091: nothing is lost, the MAX adds.
    final trapezoidLong = wu * s / 4 * (2 - s / l);
    final balanced = 2 * s * shortEdge + 2 * l * trapezoidLong;
    expect(balanced, closeTo(panel, 1e-9));

    // And P is the moment envelope, inflated by 4/3 as the sheet intends:
    // its four edges sum to 1.32 times the panel.
    final pShort = slabShareOnBeam(
      wuKnm2: wu,
      panelWidthM: s,
      panelDepthM: l,
      beamAlongX: true,
    ).momentKnm!;
    final pLong = slabShareOnBeam(
      wuKnm2: wu,
      panelWidthM: s,
      panelDepthM: l,
      beamAlongX: false,
    ).momentKnm!;
    expect((2 * s * pShort + 2 * l * pLong) / panel, closeTo(1.3241, 0.001));
  });

  test('a square panel is the one ratio where Q divides the panel exactly', () {
    const side = 5.0;
    final along = slabShareOnBeam(
      wuKnm2: wu,
      panelWidthM: side,
      panelDepthM: side,
      beamAlongX: true,
    ).shearKnm!;
    final across = slabShareOnBeam(
      wuKnm2: wu,
      panelWidthM: side,
      panelDepthM: side,
      beamAlongX: false,
    ).shearKnm!;
    final carried = 2 * side * along + 2 * side * across;
    expect(carried, closeTo(wu * side * side, 1e-9));
  });

  test('a line with no panel beside it has no share, and says so', () {
    final shares = beamLineShares(
      xLines: const [0, 5],
      yLines: const [0, 6, 12],
      alongX: true,
      gridIndex: 1, // the line at y = 6, with no panel touching it
      panels: const [SlabPanelGeometry(x0: 0, x1: 5, y0: 0, y1: 6)],
      wuKnm2: wu,
    );
    // The line at y = 6 is the far edge of the only panel, so it does touch
    // it; the line at y = 12 is the one that carries nothing.
    expect(shares.single.fromPanels, isTrue);
    final none = beamLineShares(
      xLines: const [0, 5],
      yLines: const [0, 6, 12],
      alongX: true,
      gridIndex: 2,
      panels: const [SlabPanelGeometry(x0: 0, x1: 5, y0: 0, y1: 6)],
      wuKnm2: wu,
    );
    expect(none.single.fromPanels, isFalse);
    expect(none.single.shearKnm, isNull);
  });
}
