# Conformance map: app number to workbook cell

One rule: every number the app prints traces to a cell in the workbook, or it is
marked as not in the workbook and is not used to decide anything.

Status words: **mapped** means the cell is read and the app's number agrees with
it; **differs** means both numbers are known and they disagree; **to verify**
means the cell is named but not yet read against the app; **not in workbook**
means there is no such cell and the value is labelled as analysis.

## Column

| App value | Source in the app | Workbook | Status |
| --- | --- | --- | --- |
| Reaction per direction | `Calc!C101` + `Calc!C451` | Calc!C101 = 190.949183851727, C451 = 325.729981780323 | mapped |
| Reaction factor | `Beams!AE` | Beams!AE14 = 0.769316, AE56 = 0.888881 | mapped |
| Reaction chain | `Column!O74`, `P74` | O74 = P74 = 2633.75291159704 | mapped |
| Per-floor reaction | `Column!S74`, `T74` | 2633.75291159704 | mapped |
| Axial at base | `Column!AT74`, `AU74`, `AV74` | 2633.75291159704 (C5-G1), AV75 = 1000.59041470089 (C5-G2) | mapped |
| Strain-compat check | `Column!DG74`, `DH74`, `DL74` | DG74 = 247.288526721905, DH74 = 240.278418069557, DX74 = 427.001953125 | mapped |
| Design moment | `Column!V10`, `W10` | edge column: beam simple-span wL²/8; interior: 0, so the minimum-eccentricity floor governs | to verify |
| Frame joint moment | `lib/frame_solver.dart` | none | not in workbook: analysis only, shown beside the workbook moment and never used to design |
| Fire cover | tables جدول ٢-٨ (columns), ٢-٢٦ (beams), ٢-٢٥ (slabs) | transcribed tables | mapped |
| Durability cover | tables جدول ٢-٢١ to ٢-٢٣ | transcribed tables | mapped |

## Beam

| App value | Source in the app | Workbook | Status |
| --- | --- | --- | --- |
| Flexural steel | `beam_engine.asPosFlex` | Beams!AC14 = 35.764, AC56 = 41.993 | mapped |
| Shear / stirrups | `beam_engine.stirrupBar`, `stirrupLegs` | Beams!AD14 = 10.667, AD56 = 12.296 | mapped |
| Torsion | `beam_engine.torsionKnm` | Beams!AE14 = 0.769316, AE56 = 0.888881 | mapped |

## Slab

| App value | Source in the app | Workbook | Status |
| --- | --- | --- | --- |
| Two-way moments | `slab_engine.results` | panel tables | to verify |
| Punching (waffle, hollow block) | not built | tonight's build adds it | to port |

## Known differences

- Column axial runs about 10 per cent above his: his envelope is 1.069 wL (X) and
  1.125 wL (Y); the correct pattern maximum is 1.2 wL, which his station formula
  cannot produce. Reported, not adjusted in the app.
- The frame joint moment has no cell. Under the standing rule it is displayed
  beside the workbook moment, labelled as analysis, and the design uses the
  workbook's rule until he decides otherwise.
