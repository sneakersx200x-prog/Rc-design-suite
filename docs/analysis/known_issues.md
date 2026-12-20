# Known issues — verified against build280-c9e52218.xlsx

File under test: `build280-c9e52218.xlsx`, sha256 `7f22a1d0b4bed9aadcf4b0ff3caac11a08e3f8cd11e382c952e9cc7ab7513cc5`, 14,981,621 bytes, 29 sheets, 609,449 formulas, 835,578 cell records.

Method: the workbook was never opened for editing. Every cell value below was read from the worksheet XML (cached value, formula text, and the `t=` attribute). "CONFIRMED" means the defect is visible in this file with the evidence quoted. "UNCONFIRMED" means it could not be reproduced here.

| ID | Issue | Status in build280 | Evidence |
|---|---|---|---|
| D1 | Inputs durability/fire chain holds empty string caches while its inputs are numeric | **CONFIRMED** | `C1882` formula `IF(ISNUMBER($C$1877),$C$1877,"")`, `C1877=2` numeric, cell is `t="str"` with an empty `<v>`. Same shape on `C1884`, `C1885`, `C1886`, `C1896`, `C1897`, `C1898`. `C1886` (required cover) reads blank, so the slab cover verdict cannot show its reason. |
| D2 | Pile cap crack width 0.458 mm against a 0.20 mm limit; module in FAIL by its own formula | **CONFIRMED** | `C188 = 0.457910365695295`, formula `1.7*C184*C187`; `C180 = 0.2` from `LOOKUP($C44,{1,2,3,4},{0.3,0.2,0.15,0.1})`; `C189 = 2.28955182847648`; `C190 = "OVER LIMIT"`; `F205 = "OVER LIMIT"`; `C207 = 1`; `B208 = "OVERALL — FAIL: 1 check(s) over limit — NOT VERIFIED - DO NOT USE FOR FINAL DESIGN"`. |
| D3 | Cached `#N/A` values on IFERROR formulas | **CONFIRMED, wider than reported** | 848 `#N/A` cells on `Engineering Formula Library`, **plus 3,584 on `تحليل Calc` and 89 on `Chart`** — 4,521 in total. |
| D4 | Combined Footing flexible-branch block references 38 blank cells | **CONFIRMED, exactly 38** | 38 formulas on `قاعدة مشتركة Combined Footing` reference a blank cell: `R396..R432` (odd rows) read the blank `N` column (`R396 = (N396-(T396*S395+S396*R395))/Q395`), `T397..T433` (odd rows) read the blank `P` column (`T397 = P397/Q394`). Rows 396–433. The rigid branch is the one that governs (reported, not re-verified here). |
| D5 | BOQ row 31 silent instead of REVIEW when the row does not apply | **CONFIRMED** | `D31 = IF(sys_i=3,IF(ISNUMBER('جداول التسليح Schedules'!$J$65),'جداول التسليح Schedules'!$J$65,""),0)`; `sys_i = Inputs!C133 = 1`, so `D31 = 0` and `E31 = 0` with `A31`, `B31`, `C31`, `F31` empty — the row shows nothing at all. |
| D6 | Beams silently switches between two Calc passes on one flag | **CONFIRMED** | `Beams!AF8 = IF(G8=1,IF(redist_on,'تحليل Calc'!$B$14697,'تحليل Calc'!$B$48),0)`; the second pass lives at Calc rows 14697–14702, the first at rows 45–48. 345 formulas on Beams reference `redist_on` (`Inputs!C448`, value 1). Nothing in the output says which pass produced the number. |
| D7 | `ld_tens` has no branch for a 500 grade | **CONFIRMED** | Name definition: `IF(fy<=280, INDEX({38,36,35,35,35,35},MATCH(MAX(20,fcu),{20,25,30,35,40,45},1)), INDEX({60,55,50,45,42,40},...))` — two branches, keyed on fcu, no fy=500 row. 88 formulas consume `ld_tens`: 84 on Beams, 3 on Sections, 1 on QA Test Register. Beams `FL` guards `fy>420` with a REVIEW string, so the defect is latent there; on Sections it is not guarded. |
| D8 | Formula Audit empty, Review effectively empty | **CONFIRMED** | `Formula Audit`: 50,607 cell records, **0 formulas**. `مراجعة Review`: 610 cell records, **1 formula**. |
| D9 | BOQ item name carries a working note | **UNCONFIRMED in build280** | `A30` holds the numeric item number 23; the item name is `B30`. No working note was found in the item-name column at row 30 in this build. Treat as unconfirmed until it is pointed at a cell. |
| D10 | Three formulas read empty Inputs cells | **UNCONFIRMED as stated** | No specific three cells were identified. What was found instead: **89** cells whose cached value is an empty string while the formula contains no `""` literal and therefore cannot legitimately return text (60 on Slabs, 28 on Formula Library, 1 on Combined Footing). That is the class worth chasing, not three named cells. |

## QA truth

| Claim | Measured in build280 |
|---|---|
| "381 live QA rows" | The QA sheet's own total-active-tests cell (`D6`) reads **376.0**. The sheet carries 3,682 formula cells across 1,656 rows. |
| "only 65 re-derive the engine" | 635 QA formula cells reach an engine sheet (`Calc`, `Columns`, `Beams`, `Slabs`, `Footings`) by explicit cross-sheet reference. The rest compare against typed numbers. |
| "QA Test Register is largely a mirror (1,788 cells)" | 1,682 formula cells on `QA Test Register` reference the QA sheet. |

Conclusion unchanged and confirmed: a QA PASS is not independent validation. The QA sheet is a numerical re-derivation, and the register mirrors it.

## New findings from this inventory

| ID | Finding | Evidence |
|---|---|---|
| N1 | The workbook does **not** force recalculation on open. `calcPr` is `iterate="false" iterateCount="100" refMode="A1" iterateDelta="0.0001"` with **no `fullCalcOnLoad`**. It was last saved by LibreOffice 7.3.7.2. Every cached value in the file is therefore a LibreOffice-written cache, not an Excel recalc. | `xl/workbook.xml`, `docProps/app.xml` |
| N2 | **29,721** cells are typed `t="str"` with an empty cache. Most are intentional `""` results, but **89** of them have formulas that contain no `""` literal at all (see D10). This is the population to sweep for the D1 shape. | Cell scan, per-sheet counts in `formula_inventory.csv` |
| N3 | The Inputs validation column is itself stale. `K1880` caches `"⚠ 1 or 2"` while `C1880 = 1`, and the formula would return `"✓"`. `K1882` caches `"⚠ 1 to 4"` while `C1882` is empty. So the column that tells the engineer an input is valid is showing values from an older input state. | `Inputs!K1880`, `K1882` vs `C1880`, `C1882` |
| N4 | No shared-formula compression anywhere: 0 masters, 0 slaves. Every one of the 609,449 formulas is materialised as text. This is good news for migration — the full formula text is available without resolving `si` indices. | Sheet scan |
| N5 | No hidden and no very-hidden sheets exist; all 29 are `state="visible"`. The brief's "including hidden and very hidden ones" has nothing to cover. | `xl/workbook.xml` |
| N6 | No VBA project and no external links. The workbook is self-contained; nothing outside the file is needed to reproduce a number. | Package scan |
| N7 | 2,386 merged ranges and 87 hyperlinks (a 3-cell navigation strip per sheet). Merged ranges are a migration hazard for any automated cell reader, not for the engineering itself. | Sheet scan |
| N8 | 935 defined names (917 global, 18 sheet-scoped). The global names are the real coupling layer: they hide cell addresses inside formulas, so a formula reading `fcu` cannot be traced to `Inputs!C27` without the name table. Exported to `defined_names.csv`. | `xl/workbook.xml` |

## Cross-check against the build change log

The change log for the app reference records build281–284 changes and states build284 is current (`245bdcdaa4b83559495dc06c5544ee478e3e8fdc9f6b50f0257432d36f67cc29`, 609,454 formulas). Three consequences for this inventory:

1. **D1 and D5 are already claimed fixed after build280.** The log says build282 wrote the 29-cell durability/fire chain and build283 restored BOQ `D31` as a live formula with a `<not applicable>` branch. Build280 predates both, so their presence here is expected, not a new regression. What matters for the app: the values the app must reproduce are the **post-282** ones (`Inputs!C1886 = 25`), which this file does not contain.
2. **D2 is not a formula bug and must not be "fixed" as one.** The log states the pile cap FAIL is a design-method outcome, with the governing term being the phi/rho term at 75.36% of the crack width. The app must return the FAIL faithfully and let the user choose the design route.
3. **The log's own gate (GATECHECK PASS) does not prove caches are current.** Build280 carries `98 cached values refreshed` and a PASS, yet `C1886` is blank and `K1880` contradicts `C1880`. Whatever gate the app inherits must compare a recalculated value against the cache, not just the cache against itself.

**Unresolved and worth the user's attention**: if the Excel test of the durability chain was run on a build after 282 and `C1886` still read blank, the log's claim that 282 wrote it is wrong. That check needs to name the build it was run on. It cannot be settled from build280.
