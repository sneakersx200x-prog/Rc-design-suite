# Module catalog — engineering modules behind the workbook

One entry per engineering module, not per sheet. A sheet may host two modules (Inputs hosts the durability/fire chain and the second-order flags) and a module may span sheets (the analysis engine spans `الكمرة والأحمال Beam Loads`, `تحليل Calc` and the beam pass switch on `الكمرات Beams`).

Every module below is **NOT VERIFIED** as software. The workbook's own banner says `DEVELOPMENT / NOT CODE-VERIFIED`, and the QA sheet says its checks are a numerical re-derivation, not a code certificate.

| # | Module | Sheets | Inputs | Outputs | Core equations (as found in the file) | Code basis | Status |
|---|---|---|---|---|---|---|---|
| M1 | Global inputs & settings | Inputs, Tables | fcu=30, fy=400, sys_i=1, redist_on=1, cover, bar diameters, spans, loads | 641 exported cells; every module reads it | Lookup tables, `MATCH/INDEX` on code tables; validation column K | ECP 203-2025 | Partially verified (see D1) |
| M2 | Loads & derived materials | Loads, Tables | Loads, fcu, fy, partial factors | fcd, fyd, redistribution factor | `fcd = 0.67 fcu / gamma_c`; fy-keyed redistribution table `{0.5,0.45,0.42,0.41,0.39,0.36,0.33}` on `{240,350,400,420,500,600,700}` (Loads!C15) | ECP 203-2025 Table 4-1 / 4-2 | Unverified |
| M3 | Grid & layout | Layout | Span limits, system | Suggested column grid | Empirical span limits | — | Unverified (advisory only) |
| M4 | Structural analysis | Beam Loads, Calc | Spans, E, I, EI factor, loads | Span moments, shears, reactions per line (Calc!B48/D48 vs B14697/B14702) | Three-moment equation for continuous beams; first-order linear-elastic | — | Unverified; two parallel passes (see D6) |
| M5 | Slab design | Slabs | System, t_slab=140, spans, loads | Moment, As, bar spacing, cover verdict M13 | One-way/two-way coefficient method, flexure | ECP 203-2025 ch.6 | Unverified; cover check FAIL (D1) |
| M6 | Beam design | Beams | Calc moments/shears, geometry, materials | As, stirrups, Ld/lap (FL/FM), cut-off (FJ/FK), 1.2 M0 check | Flexure, shear, anchorage `MAX(ld_tens*d_b, 40 d_b, 300)` | ECP 203-2025 4-2-5-2-1, Table 4-9 | Unverified; ld_tens gap (D7) |
| M7 | Column design (uniaxial + biaxial) | Columns, Chart | Loads, section, materials | As, ties, biaxial capacity, verdict cells (ED, three-state) | Strain compatibility / interaction surface; second-order magnification | ECP 203-2025 ch.6 | Unverified |
| M8 | Wall design | Walls | Geometry, loads | Reinforcement | Panel design | ECP 203-2025 | Unverified |
| M9 | Isolated footings | Footings | Column loads, SBC, geometry | Size, punching, flexure, As | Punching perimeter, one-way shear, flexure | ECP 203-2025 ch.6 | Unverified |
| M10 | Combined & strap footing | Combined Footing | Two columns, loads, SBC | Rigid and flexible (Winkler) solutions, checks | Rigid pressure distribution; beam-on-elastic-foundation via a tridiagonal recursion (R396..R432, T397..T433) | ECP 203-2025 6-7-1..6-7-3 | Unverified; flexible branch has 38 blank refs (D4) |
| M11 | Pile cap | Pile Cap | Pile layout, cap geometry, loads | Punching, flexure, crack width w_k, verdict | `w_k = 1.7 s_rm e_sm`; limit from `LOOKUP(C44,{1,2,3,4},{0.3,0.2,0.15,0.1})` | ECP 203-2025 4-3-2, Table 4-12 | **FAIL** by its own formula (D2) |
| M12 | Stairs | Stairs | Flight geometry, loads | Waist slab As | One-way slab idealisation | ECP 203-2025 6-2-1-1-1..6-2-1-3 | Unverified |
| M13 | Reinforcement schedules & BOQ | Schedules, BOQ, Mix | All design sheets | Bar marks, steel mass, concrete volume | `SUMIF` by bar diameter; `D/(d^2/162.2*12)` per metre; waste and misc uplift | — | Unverified; BOQ row 31 silent (D5) |
| M14 | QA & verification | Engineering QA, QA Test Register, Formula Audit, Review | All sheets | PASS/FAIL rows | 3,682 formula cells on QA; 376 active tests claimed (D6 of the QA sheet) | — | Not independent validation (see D8) |

## Modules the workbook does **not** contain

The brief's Phase 5 list includes steel design and a general structural-analysis module. Neither exists in build280: there is no steel sheet, no AISC branch and no frame analysis beyond continuous-beam lines. `القطاعات Sections` and `أشكال الحديد Bars` draw concrete sections and bar shapes only. Anything the app needs for steel must be built from the code, not migrated.

## What a module must carry before the app calls it migrated

Input parameters with units and defaults; material properties; design assumptions; equations with variable definitions; intermediate values; final outputs; design limits; safety factors; code clause references; warnings; error conditions; and at least one reference case whose numbers were produced by the reference build and compared cell by cell. The workbook supplies the equations and the numbers; it does not supply verified clause citations for every step, which is why the app must return `REVIEW` where the clause is not verified.
