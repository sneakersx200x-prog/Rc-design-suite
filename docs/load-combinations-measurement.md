# What each load combination does to the design, measured

Measured 27 Dec 2026 on `c59853c0`, before any wiring. Nothing in `lib/` was
changed to produce these numbers: a probe built the same model twice, once per
combination, and read the design the engine already returns.

The path these numbers are about: `model.designLoadKnm2`
(`building_model.dart:373`) is `loads.factoredKnm2` (`load_model.dart:169`),
which is `1.40 D + 1.60 L` and nothing else. A lateral case is added to that
solve as a value, with no factor of its own (`frame3_for_model.dart:742` for
the nodal loads, `:905` for the gravity it is added to), and the wind module's
own numbers are characteristic (`wind_engine.dart:21`).

Grades: fcu 30, fy 400 (`projectWithMaterials`). Beam section 250 mm wide.

## One beam line, D = 10 kN/m2, L = 6 kN/m2, one 5.00 m span

The line's load is `Beams!P`, the moment-equivalent share, plus 1.40 times the
beam's own weight. For this model P is `wu * S / 3` = 39.333 kN/m and the self
weight is 2.563 kN/m, so the design load is `39.333 + 1.40 * 2.563` = 42.921.

| combination | wu kN/m2 | line load kN/m | wL2/8 kNm | design moment kNm | depth mm | As+ mm2 |
|---|---|---|---|---|---|---|
| (3-1) 1.40D + 1.60L | 23.600 | 42.92 | 134.13 | 134.13 | 550 | 778 |
| (3-2) 1.50(D + L) | 24.000 | 43.84 | 137.01 | 137.01 | 550 | 795 |
| (3-4) 0.80(1.40D + 1.60L), gravity part | 18.880 | 33.99 | 106.21 | 106.21 | 500 | 683 |
| (3-6) 0.90D | 9.000 | 16.74 | 52.32 | 52.32 | 450 | 374 |

(3-2) governs for a beam at this ratio: L = 6 is 60% of D = 10, under the
clause's 75%, and 24.000 > 23.600. The difference is +1.69% load, +2.15%
moment, +2.2% steel.

(3-4) and (3-6) are lighter in gravity than (3-1), so neither governs a beam.
They govern a column, where the moment and the axial trade against each other.

## The roof, against the one load the building is designed on

`loads_engine.dart:186` computes `ultimateRoof` = 1.40 x 5.90 + 1.60 x 2.00 =
11.460 kN/m2. `load_model.dart:169` computes one `factoredKnm2` = 1.40 x 6.895
+ 1.60 x 2.00 = 12.853, and that single number is what every element is given
(`building_model.dart:373`). `beam_loads.dart` does not contain the word roof.

So the roof is designed on 12.853 where its own load is 11.460: **+12.16%**.

| roof beam, 5.00 m span | wu kN/m2 | line load kN/m | design moment kNm | depth mm | As+ mm2 |
|---|---|---|---|---|---|
| its own load | 11.460 | 21.81 | 68.16 | 450 | 489 |
| the floor load it gets | 12.853 | 24.13 | 75.42 | 450 | 543 |

+11.0% steel on the roof beam. The direction depends on the project: on this
one the roof is lighter than the floor (no partitions, finishes 2.0), so it is
over-designed. A roof whose dead load exceeds the floor's (insulation, screed,
tanks) goes the other way and is under-designed.

## A whole building: 3 bays of 5 m, 2 of 6 m, 5 storeys

Lateral case: 30 kN at every storey, 150 kN in all, along each axis. The
building's own loads. 12 columns, 24 groups.

### Beams, (3-1) against (3-2)

| | wu kN/m2 | sum As+ mm2 |
|---|---|---|
| (3-1) 1.40D + 1.60L | 12.853 | 4545 |
| (3-2) 1.50(D + L) | 13.343 | 4589 |

+3.81% load, +0.98% steel. The steel barely moves because the section steps:
X1 and X3 go from 450 to 500 mm deep and their As+ falls from 631 to 587 mm2;
the other lines gain 3.4% each.

### Columns, the envelope over (3-1), (3-4), (3-8) and (3-5)

| combination | wu kN/m2 | column steel kg |
|---|---|---|
| (3-1) 1.40D + 1.60L + 1.00W | 12.853 | 4239.6 |
| (3-4) 1.12D + 1.28L + 1.28W | 10.282 | 3640.4 |
| (3-8) 0.90D + 1.30W | 6.206 | 2772.3 |
| (3-5) 1.12D + 0.25L + 1.00S | 8.222 | 2996.3 |
| envelope, group by group | | 4239.6 |

(3-4) moves the design moment of all 24 groups, the largest by 21.09 kNm, and
no group's steel: 4239.6 kg against 4239.6 kg, 0.00%. This building is governed
by axial load, so the lateral factor never reaches the section.

That is not the same as the combinations being unnecessary. The case the
envelope exists for - 0.90 D with wind, where the permanent load stops
stabilising - does not appear on a five-storey building with these loads. It
appears on a tall or a light one, and that case is not in the path at all.

## Not measured here

`beam_loads.dart:414-419` defines two line loads: `designLoadKNm` on P, the
moment-equivalent, and `frameLoadKNm` on Q, the shear-equivalent, with a
comment saying Q "is the one that reaches the frame and the columns". The
column engine computes its reactions from `designLoadKNm`
(`column_engine.dart:1944`), which is the P one. On a 5 x 6 panel P/Q is
1.333 for an X beam and 1.139 for a Y beam. Which of the two a column should
carry is a question for its own measurement, not for this file.
