# Migration priority

Ordering rule: a module can only be migrated after everything it reads from is either migrated or replaced by a fixed reference dataset. Ties are broken by risk — how expensive a wrong answer is to the engineer, and how much of the workbook depends on it.

| Tier | Modules | Why this order | Gate to leave the tier |
|---|---|---|---|
| 0 | M1 inputs & settings, M2 loads & materials, unit system, code tables | Everything reads them; the Tables sheet carries code coefficients that must become versioned data, not cells | Reference input set reproduced exactly (fcu, fy, sys_i, redist_on, cover, bar diameters) and unit round-trips proven by test |
| 1 | M4 structural analysis (Beam Loads + Calc), M3 grid | The analysis engine is the largest single block (87,367 formulas on Calc) and feeds every member design | Beam line cases match Calc!B48/B14697 family to a stated tolerance, including the redist_on=0 and redist_on=1 passes |
| 2 | M5 slabs, M6 beams | First design modules; slabs feed beam loads, beams feed columns | Design outputs match the workbook per element; the cover verdict and the 1.2 M0 check are reproduced with their three-state results |
| 3 | M7 columns (biaxial + second order), M9 isolated footings | Columns are the biggest exporter (6,988 cells) and the most expensive mutual dependency (Columns ⇄ Beams) | Interaction and second-order results match; verdict cells return PASS/FAIL/REVIEW/NOT APPLICABLE, never a bare binary |
| 4 | M10 combined footing, M11 pile cap, M12 stairs, M8 walls | Newer modules with less downstream coupling, but the highest known-issue density | Each ships with its open issue resolved or explicitly returned as REVIEW; pile cap must not ship a silent FAIL |
| 5 | M13 schedules, BOQ, mix | Pure consumers; they must be rebuilt only after the design outputs they read are frozen | Steel mass and concrete volume match the reference numbers exactly (net 20,766.5958123143 kg, gross 22,427.9234772994 kg, 22.4279234772994 t) |
| 6 | Warnings, Report, Sections, Bars, 3D, Chart | Presentation of numbers that already exist | Every figure on a report or drawing traces to a calculation result object |
| 7 | QA, Review, Formula Audit, QA Test Register, Formula Library | Not migration targets. QA must be rebuilt as real tests; Formula Audit is empty; the Formula Library is an experimental branch store to harvest equations from, not to port | A real test suite exists that re-derives each engine independently |

## Sequencing notes

- Tier 1 cannot start until the unit system is fixed, because Calc mixes millimetres and metres inside single formulas (`*1000`, `/1000000`).
- M7 (columns) and M6 (beams) are mutually dependent in the workbook. Migrating either alone is possible only by pinning the other side's outputs as a fixture; that is the recommended route, and it is also the reason the app must not inherit the sheet-to-sheet call graph.
- M11 (pile cap) moves up inside tier 4: it is the only module currently in FAIL, and the user's open decision (design for crack or report the FAIL) blocks its acceptance criteria.
- The QA sheet cannot be used as an acceptance gate. Of the QA cells, 635 re-derive engine values by cross-sheet reference while the rest compare against typed numbers, and the QA Test Register is largely a mirror of the QA sheet.

## Freeze note

This inventory is of **build280** (`7f22a1d0b4bed9aadcf4b0ff3caac11a08e3f8cd11e382c952e9cc7ab7513cc5`). The reference is a moving target: build284 exists (`245bdcdaa4b83559495dc06c5544ee478e3e8fdc9f6b50f0257432d36f67cc29`) and the change log records build281–284 changes on the pile cap clause label, the Inputs durability chain and BOQ D31. The app must be verified against a **frozen, gate-passing build** chosen at the start of Milestone 4, and no workbook value may be hard-coded before that freeze.
