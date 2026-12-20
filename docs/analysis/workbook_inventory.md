# Workbook inventory — build280-c9e52218.xlsx

Read-only structural inventory of the reference workbook. The workbook was never modified; every figure below was read from the file itself.

| Item | Value |
|---|---|
| File | `build280-c9e52218.xlsx` |
| Size | 14,981,621 bytes |
| SHA-256 | `7f22a1d0b4bed9aadcf4b0ff3caac11a08e3f8cd11e382c952e9cc7ab7513cc5` |
| SHA-256 re-checked after analysis | identical (see `sha256.txt`) |
| Worksheets | 29 — all `state="visible"`; **no hidden and no very-hidden sheets exist** |
| Total cell records | 835,578 |
| Formula cells | 609,449 |
| Shared formulas | 0 masters / 0 slaves (no shared-formula compression) |
| Defined names | 935 — 917 global, 18 sheet-scoped |
| Chart parts | 38 |
| Drawing parts | 10 (shapes/pictures/graphic frames) |
| Data-validation rules | 242 |
| Conditional-format blocks / rules | 78 / 146 |
| Hyperlinks | 87 |
| Merged ranges | 2386 |
| VBA project | **absent** (no macros anywhere) |
| External links | **absent** (no externalLinks part, no cached external data) |
| calcPr | `false` iterate, iterateCount=100, refMode=A1; **`fullCalcOnLoad` is NOT set** |
| Last saved by | LibreOffice 7.3.7.2 (docProps/app.xml) |
| Author metadata | Abdelrahman Mamdouh Khalaf (52022085), created 2026-11-09 |

Two claims in the brief are corrected here by the file itself: there are no hidden or very-hidden sheets (all 29 are visible), and `calcPr` does **not** carry `fullCalcOnLoad` — the workbook opens showing whatever caches LibreOffice last wrote. That second fact is the mechanism behind the stale-cache defects in `known_issues.md`.

## Sheet-by-sheet

| Sheet | State | Cells | Formula cells | Exported cells | DV rules | CF blocks | Migration tier |
|---|---|---|---|---|---|---|---|
| الرئيسية Home | visible | 872 | 36 | 1 | 0 | 4 | Deferred (shell) |
| المدخلات Inputs | visible | 15,864 | 3,044 | 641 | 118 | 4 | Tier 0 |
| جداول Tables | visible | 1,286 | 31 | 685 | 93 | 1 | Tier 0 |
| الشبكة Layout | visible | 856 | 589 | 331 | 0 | 2 | Tier 1 |
| الأحمال Loads | visible | 1,077 | 314 | 10 | 4 | 1 | Tier 1 |
| البلاطات Slabs | visible | 7,842 | 6,783 | 1,283 | 0 | 8 | Tier 2 |
| الكمرات Beams | visible | 16,480 | 15,408 | 2,013 | 0 | 4 | Tier 2 |
| الأعمدة Columns | visible | 65,024 | 62,342 | 6,988 | 2 | 8 | Tier 3 |
| الحوائط Walls | visible | 508 | 312 | 14 | 0 | 0 | Tier 4 |
| القواعد Footings | visible | 8,008 | 6,361 | 1,019 | 0 | 5 | Tier 3 |
| جداول التسليح Schedules | visible | 17,922 | 17,109 | 4 | 0 | 6 | Tier 5 |
| الكميات BOQ | visible | 563 | 145 | 42 | 0 | 4 | Tier 5 |
| الخلطة Mix | visible | 352 | 182 | 8 | 0 | 3 | Tier 5 |
| التحذيرات Warnings | visible | 188 | 87 | 3 | 0 | 3 | Tier 6 |
| تقرير Report | visible | 199 | 61 | 0 | 1 | 0 | Tier 6 |
| القطاعات Sections | visible | 14,241 | 13,199 | 167 | 5 | 2 | Tier 6 |
| أشكال الحديد Bars | visible | 485 | 255 | 3 | 0 | 5 | Tier 6 |
| المجسم 3D | visible | 5,668 | 5,137 | 7 | 4 | 3 | Tier 6 |
| تحليل Calc | visible | 90,084 | 87,367 | 4,823 | 0 | 3 | Tier 1 |
| فحص هندسي Engineering QA | visible | 11,954 | 3,682 | 1,162 | 0 | 8 | Tier 7 (rebuild, not migrate) |
| مراجعة Review | visible | 610 | 1 | 0 | 0 | 1 | Tier 7 |
| Formula Audit | visible | 50,607 | 0 | 0 | 0 | 0 | Tier 7 |
| Engineering Formula Library | visible | 430,252 | 376,284 | 153 | 0 | 2 | Tier 7 (harvest equations, do not port as-is) |
| QA Test Register | visible | 34,769 | 4,154 | 0 | 0 | 0 | Tier 7 |
| الكمرة والأحمال Beam Loads | visible | 1,841 | 246 | 93 | 1 | 0 | Tier 1 |
| Chart | visible | 47,955 | 4,518 | 0 | 5 | 1 | Tier 6 |
| كاب خوازيق Pile Cap | visible | 5,831 | 423 | 0 | 4 | 0 | Tier 4 |
| قاعدة مشتركة Combined Footing | visible | 3,850 | 1,232 | 0 | 5 | 0 | Tier 4 |
| السلالم Stairs | visible | 390 | 147 | 0 | 0 | 0 | Tier 4 |

### الرئيسية Home

- **Module**: Application shell
- **Purpose**: Cover page, ownership notice, project information header and the navigation strip used by every sheet.
- **Design code**: —
- **Main inputs**: Project name/owner fields
- **Main outputs**: Navigation, project header text
- **Size**: 872 cell records, 36 formulas, range A1:L114
- **Depends on**: QA Test Register (4 refs)
- **Feeds**: nothing
- **Migration priority**: Deferred (shell)
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### المدخلات Inputs

- **Module**: Global inputs & settings
- **Purpose**: Single entry point for every design input: geometry, materials, system selection, load values, cover, bar diameters, redistribution flags. Also hosts the per-row validation column K.
- **Design code**: ECP 203-2025 (material and detailing limits)
- **Main inputs**: ~600 blue input cells (fcu C27=30, fy C28=400, sys_i C133=1, redist_on C448=1)
- **Main outputs**: 641 cells read by other sheets
- **Size**: 15,864 cell records, 3,044 formulas, range A1:Q2414
- **Depends on**: الأعمدة Columns (26,264 refs), الكمرات Beams (12,796 refs), QA Test Register (598 refs), فحص هندسي Engineering QA (527 refs), Chart (175 refs), القواعد Footings (108 refs)
- **Feeds**: Engineering Formula Library (67 refs), الكمرات Beams (43 refs), الأعمدة Columns (8 refs)
- **Migration priority**: Tier 0
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### جداول Tables

- **Module**: Code parameter tables
- **Purpose**: Editable code coefficient and lookup tables: mu_max, redistribution factors, bar areas, unit conversion constants, waste/misc percentages.
- **Design code**: ECP 203-2025 Table 4-1, 4-2, 4-9, bar tables
- **Main inputs**: Code coefficients (93 validation rules)
- **Main outputs**: 685 cells read by other sheets
- **Size**: 1,286 cell records, 31 formulas, range A1:J280
- **Depends on**: فحص هندسي Engineering QA (680 refs), الكمرات Beams (336 refs), QA Test Register (33 refs), الأحمال Loads (13 refs)
- **Feeds**: nothing
- **Migration priority**: Tier 0
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### الشبكة Layout

- **Module**: Geometry / grid layout
- **Purpose**: Grid definition and column-layout suggestion by structural system.
- **Design code**: —
- **Main inputs**: Span limits, system type
- **Main outputs**: 331 cells (grid, suggested column positions)
- **Size**: 856 cell records, 589 formulas, range A1:N123
- **Depends on**: Engineering Formula Library (392 refs), القواعد Footings (8 refs), الأحمال Loads (3 refs), فحص هندسي Engineering QA (3 refs)
- **Feeds**: nothing
- **Migration priority**: Tier 1
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### الأحمال Loads

- **Module**: Loads & derived materials
- **Purpose**: Derived material properties (fcd = 0.67 fcu/γc, fyd, etc.), load build-up and the fy-dependent redistribution factor lookup.
- **Design code**: ECP 203-2025 ch.4 (materials), Table 4-1/4-2
- **Main inputs**: Loads, fcu, fy, gamma factors
- **Main outputs**: 10 cells read by other sheets
- **Size**: 1,077 cell records, 314 formulas, range A1:M329
- **Depends on**: البلاطات Slabs (252 refs), QA Test Register (6 refs), فحص هندسي Engineering QA (3 refs)
- **Feeds**: جداول Tables (13 refs), الشبكة Layout (3 refs)
- **Migration priority**: Tier 1
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### البلاطات Slabs

- **Module**: Slab design
- **Purpose**: Slab system selection, thickness, load take-off, moment/reinforcement design and the slab check block (M13 cover check).
- **Design code**: ECP 203-2025 ch.6 (slabs)
- **Main inputs**: t_slab, system, spans, loads
- **Main outputs**: 1,283 cells read by other sheets
- **Size**: 7,842 cell records, 6,783 formulas, range A1:CU199
- **Depends on**: القطاعات Sections (6,475 refs), جداول التسليح Schedules (2,592 refs), Chart (176 refs), الكميات BOQ (120 refs), QA Test Register (120 refs), فحص هندسي Engineering QA (78 refs)
- **Feeds**: الأحمال Loads (252 refs), المدخلات Inputs (7 refs)
- **Migration priority**: Tier 2
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### الكمرات Beams

- **Module**: Beam design
- **Purpose**: Beam summary, moment/shear from the Calc engine, flexure and shear reinforcement, anchorage (ld_tens), the 1.2 M0 equilibrium check and the redist_on pass switch.
- **Design code**: ECP 203-2025 ch.4 detailing, ch.8 redistribution
- **Main inputs**: Calc pass results, geometry, materials
- **Main outputs**: 2,013 cells read by other sheets
- **Size**: 16,480 cell records, 15,408 formulas, range A1:FI228
- **Depends on**: جداول التسليح Schedules (2,100 refs), Engineering Formula Library (1,620 refs), تحليل Calc (1,036 refs), الأعمدة Columns (336 refs), Chart (286 refs), فحص هندسي Engineering QA (173 refs)
- **Feeds**: المدخلات Inputs (12,796 refs), تحليل Calc (924 refs), جداول Tables (336 refs), الأعمدة Columns (168 refs)
- **Migration priority**: Tier 2
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### الأعمدة Columns

- **Module**: Column design
- **Purpose**: Column groups, biaxial interaction, second-order effects and column reinforcement.
- **Design code**: ECP 203-2025 ch.6 (columns)
- **Main inputs**: Loads from Beams/Calc, section, materials
- **Main outputs**: 6,988 cells read by other sheets (largest exporter)
- **Size**: 65,024 cell records, 62,342 formulas, range A1:FG487
- **Depends on**: جداول التسليح Schedules (14,510 refs), فحص هندسي Engineering QA (1,756 refs), Chart (1,212 refs), QA Test Register (224 refs), الكمرات Beams (168 refs), Engineering Formula Library (165 refs)
- **Feeds**: المدخلات Inputs (26,264 refs), تحليل Calc (1,568 refs), الكمرات Beams (336 refs)
- **Migration priority**: Tier 3
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### الحوائط Walls

- **Module**: Wall design
- **Purpose**: Reinforced concrete wall design.
- **Design code**: ECP 203-2025
- **Main inputs**: Wall geometry and loads
- **Main outputs**: 14 cells read by other sheets
- **Size**: 508 cell records, 312 formulas, range A1:AQ25
- **Depends on**: جداول التسليح Schedules (300 refs)
- **Feeds**: nothing
- **Migration priority**: Tier 4
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### القواعد Footings

- **Module**: Isolated footing design
- **Purpose**: Isolated footing sizing, punching, flexure and reinforcement.
- **Design code**: ECP 203-2025 ch.6 (footings)
- **Main inputs**: Column loads, SBC, geometry
- **Main outputs**: 1,019 cells read by other sheets
- **Size**: 8,008 cell records, 6,361 formulas, range A1:CV146
- **Depends on**: جداول التسليح Schedules (931 refs), فحص هندسي Engineering QA (677 refs), Chart (429 refs), القطاعات Sections (48 refs), QA Test Register (48 refs), تحليل Calc (45 refs)
- **Feeds**: تحليل Calc (135 refs), المدخلات Inputs (108 refs), الشبكة Layout (8 refs)
- **Migration priority**: Tier 3
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### جداول التسليح Schedules

- **Module**: Reinforcement schedules
- **Purpose**: Design and reinforcement schedule for every element type; the widest downstream consumer of the design sheets.
- **Design code**: ECP 203-2025 detailing
- **Main inputs**: Beams, Columns, Slabs, Footings, Walls
- **Main outputs**: 4 cells read by other sheets (BOQ mainly)
- **Size**: 17,922 cell records, 17,109 formulas, range A1:CO582
- **Depends on**: فحص هندسي Engineering QA (3 refs), الكميات BOQ (2 refs)
- **Feeds**: الأعمدة Columns (14,510 refs), البلاطات Slabs (2,592 refs), الكمرات Beams (2,100 refs), القواعد Footings (931 refs), الحوائط Walls (300 refs)
- **Migration priority**: Tier 5
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### الكميات BOQ

- **Module**: Bill of quantities
- **Purpose**: Concrete and steel quantities with waste and miscellaneous uplift; feeds steel_kg.
- **Design code**: —
- **Main inputs**: Schedules, element counts
- **Main outputs**: 42 cells read by other sheets
- **Size**: 563 cell records, 145 formulas, range A1:F111
- **Depends on**: QA Test Register (40 refs), فحص هندسي Engineering QA (14 refs)
- **Feeds**: البلاطات Slabs (120 refs), جداول التسليح Schedules (2 refs)
- **Migration priority**: Tier 5
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### الخلطة Mix

- **Module**: Concrete mix design
- **Purpose**: Absolute-volume mix design and site batching proportions.
- **Design code**: —
- **Main inputs**: Target strength, materials
- **Main outputs**: 8 cells read by other sheets
- **Size**: 352 cell records, 182 formulas, range A1:Q36
- **Depends on**: QA Test Register (6 refs), فحص هندسي Engineering QA (3 refs)
- **Feeds**: nothing
- **Migration priority**: Tier 5
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### التحذيرات Warnings

- **Module**: Warnings aggregation
- **Purpose**: Collects warnings and design-review notes from every module into one summary.
- **Design code**: —
- **Main inputs**: All design sheets
- **Main outputs**: 3 cells read by other sheets
- **Size**: 188 cell records, 87 formulas, range A1:I33
- **Depends on**: فحص هندسي Engineering QA (2 refs), تقرير Report (1 refs)
- **Feeds**: البلاطات Slabs (11 refs)
- **Migration priority**: Tier 6
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### تقرير Report

- **Module**: Report
- **Purpose**: Structural design report assembled from the other sheets.
- **Design code**: —
- **Main inputs**: All sheets
- **Main outputs**: Print/PDF only
- **Size**: 199 cell records, 61 formulas, range B1:G57
- **Depends on**: nothing
- **Feeds**: البلاطات Slabs (39 refs), القواعد Footings (15 refs), الكمرات Beams (10 refs), الأعمدة Columns (7 refs), التحذيرات Warnings (1 refs)
- **Migration priority**: Tier 6
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### القطاعات Sections

- **Module**: Sections & drawings
- **Purpose**: Section drawings and reinforcement details driven by chart-data ranges.
- **Design code**: —
- **Main inputs**: Slabs, Columns, Beams
- **Main outputs**: 167 cells read by other sheets
- **Size**: 14,241 cell records, 13,199 formulas, range A1:HN739
- **Depends on**: تحليل Calc (233 refs), المجسم 3D (5 refs), فحص هندسي Engineering QA (3 refs)
- **Feeds**: البلاطات Slabs (6,475 refs), الأعمدة Columns (72 refs), الكمرات Beams (60 refs), المدخلات Inputs (54 refs), القواعد Footings (48 refs), Engineering Formula Library (43 refs)
- **Migration priority**: Tier 6
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### أشكال الحديد Bars

- **Module**: Bar shapes / BBS
- **Purpose**: Reinforcement shape parameters and the bar bending schedule.
- **Design code**: ECP 203-2025 detailing
- **Main inputs**: Sections, Schedules
- **Main outputs**: 3 cells read by other sheets
- **Size**: 485 cell records, 255 formulas, range A1:BH59
- **Depends on**: فحص هندسي Engineering QA (3 refs)
- **Feeds**: الأعمدة Columns (6 refs), الكمرات Beams (2 refs), المدخلات Inputs (1 refs)
- **Migration priority**: Tier 6
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### المجسم 3D

- **Module**: 3D model
- **Purpose**: 3D building model built from chart-data helper ranges.
- **Design code**: —
- **Main inputs**: Calc, Columns
- **Main outputs**: 7 cells read by other sheets
- **Size**: 5,668 cell records, 5,137 formulas, range A1:AS3632
- **Depends on**: تحليل Calc (8 refs), فحص هندسي Engineering QA (3 refs)
- **Feeds**: تحليل Calc (27 refs), القطاعات Sections (5 refs)
- **Migration priority**: Tier 6
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### تحليل Calc

- **Module**: Structural analysis engine
- **Purpose**: Continuous-beam analysis by the three-moment equation, per line and per span; the computational heart of the workbook (87,367 formulas).
- **Design code**: —
- **Main inputs**: Beam Loads, geometry, EI
- **Main outputs**: 4,823 cells read by other sheets
- **Size**: 90,084 cell records, 87,367 formulas, range A1:CV14795
- **Depends on**: فحص هندسي Engineering QA (5,171 refs), الأعمدة Columns (1,568 refs), الكمرات Beams (924 refs), الكمرة والأحمال Beam Loads (706 refs), QA Test Register (476 refs), القواعد Footings (135 refs)
- **Feeds**: الكمرات Beams (1,036 refs), الكمرة والأحمال Beam Loads (336 refs), القطاعات Sections (233 refs), القواعد Footings (45 refs), المجسم 3D (8 refs)
- **Migration priority**: Tier 1
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### فحص هندسي Engineering QA

- **Module**: QA dashboard
- **Purpose**: Independent numerical re-derivation of program equations. Explicitly not a code-certification statement.
- **Design code**: —
- **Main inputs**: Calc, Columns, Beams, Slabs, Footings, Tables
- **Main outputs**: 1,162 cells read by other sheets (mostly QA Test Register)
- **Size**: 11,954 cell records, 3,682 formulas, range A1:L1922
- **Depends on**: QA Test Register (1,690 refs)
- **Feeds**: تحليل Calc (5,171 refs), الأعمدة Columns (1,756 refs), جداول Tables (680 refs), القواعد Footings (677 refs), المدخلات Inputs (527 refs), Engineering Formula Library (247 refs)
- **Migration priority**: Tier 7 (rebuild, not migrate)
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### مراجعة Review

- **Module**: Review log
- **Purpose**: Chronological log of what changed, what was fixed and what still needs review.
- **Design code**: —
- **Main inputs**: Manual entries
- **Main outputs**: —
- **Size**: 610 cell records, 1 formulas, range A1:F109
- **Depends on**: nothing
- **Feeds**: nothing
- **Migration priority**: Tier 7
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### Formula Audit

- **Module**: Audit archive
- **Purpose**: Phase-1 formula audit table. 50,607 cells, zero formulas: the audit rows are typed text, not live checks.
- **Design code**: —
- **Main inputs**: Manual entries
- **Main outputs**: —
- **Size**: 50,607 cell records, 0 formulas, range A1:M7008
- **Depends on**: nothing
- **Feeds**: nothing
- **Migration priority**: Tier 7
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### Engineering Formula Library

- **Module**: Formula library (experimental)
- **Purpose**: Legacy and proposed calculation branches: section resultants, strain envelopes, biaxial material boundary, circular sections, discrete bars. Largest sheet by formula count (376,284).
- **Design code**: ECP 203-2025 + experimental
- **Main inputs**: Beams, Layout, Inputs
- **Main outputs**: 153 cells read by other sheets
- **Size**: 430,252 cell records, 376,284 formulas, range A1:OZ132298
- **Depends on**: فحص هندسي Engineering QA (247 refs), المدخلات Inputs (67 refs), القطاعات Sections (43 refs), Chart (25 refs)
- **Feeds**: الكمرات Beams (1,620 refs), الشبكة Layout (392 refs), الأعمدة Columns (165 refs), تحليل Calc (24 refs), المدخلات Inputs (18 refs)
- **Migration priority**: Tier 7 (harvest equations, do not port as-is)
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### QA Test Register

- **Module**: Test register
- **Purpose**: Test-by-test register of QA cases; largely mirrors the QA sheet rather than testing independently.
- **Design code**: —
- **Main inputs**: QA sheet, Inputs, Calc
- **Main outputs**: —
- **Size**: 34,769 cell records, 4,154 formulas, range A1:U5725
- **Depends on**: nothing
- **Feeds**: فحص هندسي Engineering QA (1,690 refs), المدخلات Inputs (598 refs), تحليل Calc (476 refs), الأعمدة Columns (224 refs), البلاطات Slabs (120 refs), القواعد Footings (48 refs)
- **Migration priority**: Tier 7
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### الكمرة والأحمال Beam Loads

- **Module**: Beam mechanics
- **Purpose**: First-order linear-elastic beam and load mechanics used as the input side of the analysis chain.
- **Design code**: —
- **Main inputs**: Spans, E, I, loads
- **Main outputs**: 93 cells read by other sheets
- **Size**: 1,841 cell records, 246 formulas, range A1:N145
- **Depends on**: تحليل Calc (336 refs)
- **Feeds**: تحليل Calc (706 refs)
- **Migration priority**: Tier 1
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### Chart

- **Module**: Column P-M charts
- **Purpose**: Live column P-M interaction curves and demand points, sampled from the Columns sheet.
- **Design code**: ECP 203-2025
- **Main inputs**: Columns rows (C4 selects the active column)
- **Main outputs**: None (presentation)
- **Size**: 47,955 cell records, 4,518 formulas, range A1:BJ841
- **Depends on**: nothing
- **Feeds**: الأعمدة Columns (1,212 refs), القواعد Footings (429 refs), الكمرات Beams (286 refs), البلاطات Slabs (176 refs), المدخلات Inputs (175 refs), Engineering Formula Library (25 refs)
- **Migration priority**: Tier 6
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### كاب خوازيق Pile Cap

- **Module**: Pile cap design
- **Purpose**: Pile cap design and check to ECP 203/2025 ch.4, including the crack-width module that currently returns FAIL.
- **Design code**: ECP 203-2025 ch.4 (4-2-1, 4-3-2, Table 4-12)
- **Main inputs**: Piles, cap geometry, loads, materials
- **Main outputs**: None (self-contained check sheet)
- **Size**: 5,831 cell records, 423 formulas, range A1:Z261
- **Depends on**: nothing
- **Feeds**: nothing
- **Migration priority**: Tier 4
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### قاعدة مشتركة Combined Footing

- **Module**: Combined & strap footing
- **Purpose**: Combined footing and strap beam design/check to ECP 203/2025 ch.6, including a rigid and a flexible (beam-on-elastic-foundation) branch.
- **Design code**: ECP 203-2025 6-7-1..6-7-3
- **Main inputs**: Two columns, loads, SBC, geometry
- **Main outputs**: None (self-contained check sheet)
- **Size**: 3,850 cell records, 1,232 formulas, range A1:W477
- **Depends on**: nothing
- **Feeds**: nothing
- **Migration priority**: Tier 4
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

### السلالم Stairs

- **Module**: Stairs
- **Purpose**: Single-flight solid waist-slab stair design.
- **Design code**: ECP 203-2025 6-2-1-1-1, 6-2-1-2, 6-2-1-3
- **Main inputs**: Flight geometry, loads
- **Main outputs**: None
- **Size**: 390 cell records, 147 formulas, range A1:L195
- **Depends on**: nothing
- **Feeds**: nothing
- **Migration priority**: Tier 4
- **Verification status**: NOT VERIFIED — inherited from the workbook; the sheet's own banner reads DEVELOPMENT / NOT CODE-VERIFIED

## Cell roles (input / intermediate / output)

Roles are assigned from structure, not from colour:

- **Input**: a cell that holds a constant and is read by a formula (in this workbook, a non-formula cell with a numeric or text value inside the used range).
- **Output**: a formula cell that at least one other worksheet reads by explicit cell reference. Counts per sheet are in the *Exported cells* column above and in `formula_inventory.csv`.
- **Intermediate**: a formula cell read only within its own sheet (formula_cells − exported).
- **Lookup table**: the `جداول Tables` sheet plus the inline array constants embedded in formulas (`INDEX({...},MATCH(...))`), which are code tables that never appear as cells — these are a migration hazard because they are invisible in the grid.

## Unit conversions and constants

- All sheets are SI/millimetre based (N, mm, MPa) with metre-based geometry on the Layout/Loads sheets; conversion factors live in `جداول Tables` and in inline constants such as `*1000`, `/1000000`, `/162.2` (bar mass per metre).
- Inline array constants carry code tables: redistribution factors `{0.5,0.45,0.42,0.41,0.39,0.36,0.33}` keyed on `{240,350,400,420,500,600,700}` (Loads!C15), and the anchorage table used by `ld_tens` `{38,36,35,35,35,35}` / `{60,55,50,45,42,40}`.
- `ld_tens` (global name) has branches only for `fy<=280` and the 281–420 band; there is no 500-grade row. See `known_issues.md` D7.

## Charts and shapes

| Chart part | Title | Type |
|---|---|---|
| chart1.xml | مسقط الأعمدة المقترح | Suggested column plan | scatterChart |
| chart10.xml | Solid wall, elevation and plan | from the entere | scatterChart |
| chart11.xml | Box section | from the entered inputs | not a de | scatterChart |
| chart12.xml | Stair with landing, schematic 3D | from the ente | scatterChart |
| chart13.xml | ① كانة الكمرة | Beam stirrup Φ8&#10;200×550 مم — | scatterChart |
| chart14.xml | ② رباط العمود | Column tie Φ8&#10;450×450 مم — ق | scatterChart |
| chart15.xml | ③ سيخ سفلي مكسح | Bent-up bar 2Φ16&#10;توضيحي —  | scatterChart |
| chart16.xml | ④ حديد إضافي علوي | Extra top bar 5Φ16&#10;1.96  | scatterChart |
| chart17.xml | ⑤ حديد القاعدة | Footing bar Φ16@145&#10;اتجاه B | scatterChart |
| chart18.xml | ⑥ دواية العمود | Starter bar 10Φ16&#10;مدفون + ك | scatterChart |
| chart19.xml | Building model, isometric | نموذج المبنى | live  | scatterChart |
| chart2.xml | منتصف البحر | Beam mid-span section | live detai | scatterChart |
| chart20.xml | (untitled) | scatterChart |
| chart21.xml | (untitled) | scatterChart |
| chart22.xml | Projected concrete and active bars | scatterChart |
| chart23.xml | Fixed-P material boundary and demand | scatterChart |
| chart24.xml | (untitled) | scatterChart |
| chart25.xml | (untitled) | scatterChart |
| chart26.xml | Sampled signed P-Mx points: curves C1 (+y), C2 ( | scatterChart |
| chart27.xml | Sampled signed P-My points: curves C3 (+x), C4 ( | scatterChart |
| chart28.xml | Circular section, sampled signed P-Mx points: C2 | scatterChart |
| chart29.xml | Circular section, sampled signed P-My points: C1 | scatterChart |
| chart3.xml | عند الركيزة | Beam support section | live detail | scatterChart |
| chart30.xml | Solved sample points only | one axial target | n | scatterChart |
| chart31.xml | (untitled) | scatterChart |
| chart32.xml | x (m) | scatterChart |
| chart33.xml | x (m) | scatterChart |
| chart34.xml | Biaxial contour at Pu | كفاءة المقطع ثنائى المحو | scatterChart |
| chart35.xml | P-M interaction at the section | تفاعل P-M للمقط | scatterChart |
| chart36.xml | β from the printed rule | β = 0.9 - R/2, clamped | scatterChart |
| chart37.xml | شكل الانحناء | Deflected shape | scatterChart |
| chart38.xml | ضغط التربة | Soil pressure | scatterChart |
| chart4.xml | الكمرة | Beam elevation | live detail: Sections  | scatterChart |
| chart5.xml | القاعدة | Footing | live detail: Sections D25 | scatterChart |
| chart6.xml | Footing 3D view, oblique projection | detailing  | scatterChart |
| chart7.xml | Slab 3D view, oblique projection | bottom bars o | scatterChart |
| chart8.xml | Column 3D cage, oblique projection | detailing i | scatterChart |
| chart9.xml | Stair with landing, side sketch | geometry from  | scatterChart |

Drawing parts: drawing1.xml (0 shapes, 0 pictures, 1 frames), drawing10.xml (0 shapes, 0 pictures, 0 frames), drawing2.xml (0 shapes, 0 pictures, 11 frames), drawing3.xml (0 shapes, 0 pictures, 6 frames), drawing4.xml (0 shapes, 0 pictures, 3 frames), drawing5.xml (0 shapes, 0 pictures, 0 frames), drawing6.xml (0 shapes, 1 pictures, 9 frames), drawing7.xml (0 shapes, 0 pictures, 0 frames), drawing8.xml (0 shapes, 0 pictures, 3 frames), drawing9.xml (0 shapes, 0 pictures, 3 frames)

## Hyperlinks

Navigation strip only: every sheet carries ⌂ Home and next/previous arrows as internal hyperlinks (3 per sheet, 29 sheets = 87, plus 2 external-style ones on Home/Inputs).
