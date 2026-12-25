# The verification and site-test tab, per element

What it is: every module carries a tab called «الاختبارات والتحقق» with two
sections.

1. **التحقق** - every check the element's engine actually makes, with this
   project's number, the limit it was compared with, the verdict, and the clause
   and printed page it stands on.
2. **اختبارات الموقع** - the tests chapters 8 and 9 require for the work, each
   with its clause, its page, its frequency and its acceptance rule.

The verdict is a word, never a colour alone, and it has five states because "no"
is five different answers:

| state | word | means |
| --- | --- | --- |
| `pass` | PASS / عدّى | compared and inside the limit |
| `fail` | FAIL / فشل | compared and outside it - the only state that is a verdict on the element |
| `notComputed` | NOT COMPUTED / مش محسوب | an input the comparison needs is missing, so nothing was computed |
| `review` | REVIEW / مراجعة | computed, with a question the engineer has to answer |
| `silent` | CODE SILENT / الكود ساكت | the code has no clause for this |

A row never computes an engineering number. It reads one the engine already
produced, so the module's results tab and its verification tab cannot disagree.

## Files

- `lib/verification/verification_check.dart` - the types: `CheckVerdict`,
  `VerificationCheck`, `SiteTest`, `ElementVerification`.
- `lib/verification/verification_tab.dart` - the widget that draws both
  sections.
- `lib/verification/element_checks.dart` - one builder per element, reading that
  element's engine object.
- `lib/verification/site_tests.dart` - the 28 chapter-8 and chapter-9 rows, with
  their clauses and pages, and the note that says what the list is and is not.

## Wired so far

| module | builder | rows |
| --- | --- | --- |
| slabs | `slabVerification(SlabInputs)` | minimum steel, fire cover, durability cover, cover verdict - read off the engine's own `results` rows, state included |
| beams | `beamVerification(BeamDesign)` | flexure sagging, flexure hogging, shear stress, shear ceiling, buildable stirrup spacing, lateral restraint, bearing, fire cover |
| columns | `columnVerification(ColumnGroupResult, lambdaLimit:)` | axial capacity, bending X, bending Y, steel ratio, slenderness |
| footings | `footingVerification(FootingResult)` | soil pressure, full contact, thickness against the depth required, dowel anchorage |
| walls | `wallVerification(WallDesign)` | slenderness, axial capacity, moment path, maximum vertical steel, bar arrangement |
| stairs | `stairVerification(StairResult)` | thickness against the minimum, flexural steel, minimum steel, bar spacing |
| combined footings | `combinedFootingVerification(CombinedFootingDesign)` | soil pressure, rigidity, shear both ways, punching, flexural steel |
| pile caps | `pileCapVerification(PileCapResult, PileCapInput)` | punching at the column and at the pile, one-way shear, flexure both ways, crack width, bearing, anchorage, pile load, clear spacing - **built, not wired: see below** |

**Beams open on the governing line** - the worst verdict, and among equals the
line that needs the most steel - with a pick beside it for any other line. A
reader looks at the governing one first every time; he walks to a particular
line only when something on it looks wrong. Walls open on the wall the list has
already selected, which is the worst one.

A row whose verdict comes from the engine's own sentence reads the word the
engine wrote: OK, FAIL, or REVIEW. A REVIEW that asks for an input ("enter the
wall thickness") is NOT COMPUTED here, because nothing was computed.

## Still to wire

- **pile caps: a wiring decision, not a builder.** `pile_cap_screen` already has
  a whole tab called CHECKS, listing the cap engine's own `CapCheck` rows -
  demand, capacity, verdict, no clause and no page. Adding a second tab called
  CHECKS AND TESTS beside it would put two check lists on one screen. The right
  shape is for that existing tab to become the verification section: its rows
  gain the clause, the page and the evidence word, and the site tests sit under
  them. That is a change to a screen this task does not own, so it is reported
  rather than made.
- **ribbed (hollow block), waffle, panelled (flat slab)** - builders still to be
  written against `RibbedPanelDesign` and the panelled design object.
- **element-specific site tests** (piles, tanks, soil) are still being read.
  Chapter 8 and 9 are written for the work, so every cast element carries the
  same rows today; an element-specific row is added only with its own clause.

## The site tests

28 rows, all from chapters 8 and 9 of the 2025 print, read three times each and
carried with clause, printed page and the text as printed.

Three things the shape has to hold, and does:

- **The frequency is per pour, not per element.** Clause 8-2-ج asks for cubes
  every pour day, 6 for the first 50 m³ of a truck or one batch and 6 for every
  100 m³ more, and it triggers on a change of element as well as a change of
  grade.
- **Acceptance (8-8) is about a set of results**, not about one element: no
  result below 90 % of the characteristic strength, not more than 5 % below it,
  and a running mean of three not below it. So it is a requirement to satisfy on
  site, never a verdict the engine passes.
- **Two rows are the code being silent**, and say so: chapter 9 prints no cover
  number (9-8 refers out to 3-3-4-3-ب and tables 2-5 to 2-9), and no test is
  stated for welding or for a mechanical splice in chapters 4 and 9 or in table
  8-2-a.

Nothing is carried from the prestressed appendix. Its sampling frequency (one
sample per 100 m³, م-٢-٢-١) belongs to prestressed works, and putting it on
ordinary reinforced concrete would be a number with a real page behind it and
the wrong element in front of it.

## What is not read yet

- the curing duration as a number for elements other than those cured wet or by
  steam (9-6-5-a gives seven days from surface set - this is read)
- piles, tanks, soil testing
- page 7-7 is missing from the scan entirely, so anything the chapter-7 index
  puts on 7-7 cannot be shown as read.

## How a row was verified: three words, not one

Every row carries a badge that is a word, because the three are three different
claims and the app used to read them as one:

| badge | means |
| --- | --- |
| `CODE` / كود | held to a clause read off the 2025 print |
| `CALCULATION` / حساب | the app's own arithmetic, with no clause behind it |
| `LABORATORY` / معمل | a number that comes back from a cube, a core, a slump or a load test |

A verification row is `CODE` when its `SourceRef` is a printed clause and
`CALCULATION` when it is not - derived, never typed per row. A site-test row is
`LABORATORY`: the clause requiring it is the code's, and the result satisfying
it is not.

## Chapter 8

Chapter 8 is the quality-control chapter, and the site rows cite it: table 8-2-a
p.8-8 (materials), table 8-2-b p.8-9 (fresh concrete), table 8-2-c p.8-10
(hardened concrete), 8-7 p.8-10 (after casting) and 8-8 p.8-10 (acceptance).
Table 8-1 is printed twice in the print - p.8-3 and p.8-8 - and is cited once.

The chapter-8 clauses whose bodies have not been read are listed under the site
rows as «لسه ما اتقريتش»: number, page and title only, no verdict. They come off
the chapter-8 contents index (PDF 21), and a title is not a reading.

**The 8-13 conflict is settled.** Read off p.8-17 (PDF 348) verbatim:
«١١-٨ التسجيلات» · «١٢-٨ الاختبارات غير المتلفة» · «١٣-٨ اختبار القلب الخرساني».
So 8-13 is the core test and it is printed on p.8-17; the contents index was
right and the register's old note was wrong. The same old note also called
8-4-1-3 the core test: 8-4-1-3 is «مناولة العينات» on p.8-4, and the correction
is recorded in `tool/citations.txt` rather than overwritten.

8-13's body (frequency, acceptance) is still unread, so it has no row: what was
read is the heading on the page, and a heading is not a rule.

**The rule that came out of it**, and it is printed in the tab's own note: in a
TABLE title the letter is a SUFFIX - (8-2-a), (8-2-b) - and in a CLAUSE number
the letter is a PREFIX - ح-2-1-2-4. Converting one into the other without
knowing which you are looking at turns a letter into a level, and that is how
(8-2-a) became a clause about definitions.


