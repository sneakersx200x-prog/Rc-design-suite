# Source workbook builds

The reference workbook is never modified. Every parity claim in this repository
names the build it was checked against, because the workbook moves and a parity
list against an old build is not a parity list.

## Current head

| Field | Value |
| --- | --- |
| Build | build311 |
| File | build311-1d4c9d8e.xlsx |
| sha256 | 28718e2cb740cd227f16c52ce693b3411db707fed2100665847ada485a4337fa |
| Size | 15,033,702 bytes |
| Received | 2026-12-20 |

Nothing in `apps/` has been re-calibrated against build311 yet. The engines and
tests below are still against build280 and are labelled as such.

## Superseded

| Field | Value |
| --- | --- |
| Build | build280 |
| File | build280-c9e52218.xlsx |
| sha256 | 7f22a1d0b4bed9aadcf4b0ff3caac11a08e3f8cd11e382c952e9cc7ab7513cc5 |
| Size | (recorded in docs/analysis/sha256.txt) |

The Milestone 1 inventory in `docs/analysis/` and every engine test in
`apps/mobile_app/test/` were built against build280. They are kept as the record
of what the app used to agree with, not as current parity.

## What moved between build280 and build311

Full cell diff: 5,248 value changes and 19,821 formula changes across 27 sheets.
Grouped by cause, which is what decides how a moved value is treated in a test:

**Stale cache repairs** (the file catching up with itself; safe as expected
values):

- Columns BP/BQ were transposed in build280's cached values on rows 18, 74, 75,
  130, 131 and 186. The formulas are identical in both builds. The correction
  moved CI/DI on two rows: row 74 (C9-G1) 0.619631 to 0.680817 and 0.459149 to
  0.472544, and row 130 (C16-G1) the same.
- Slabs I6 (max thickness required from spans) 134.528736 to 134.693878. The
  formula MAX(Slabs!U24:U59) is unchanged and the range's true maximum is
  134.693878 in both files, so build280's cache was stale. No panel row moved.
- Pile cap C197 (summary punching demand) 0.556342 to 0.472678, E197 0.428606
  to 0.364152.

**Clause-backed changes** (the file being corrected; follow and cite):

- Pile cap bar spacing now follows cl 7-3-7-1: clear spacing at least
  max(phi_b, 1.5 x max aggregate), no code maximum.
- Pile cap As,min computed from cl 6-7-1-2 (0.15% of Ac at fcu 30, floor
  5 phi12/m) = 2250 mm2/m; top steel from cl 6-7-1-3 = 1500 mm2/m, detailed as
  39 phi16 each way at 133 mm.
- Pile cap strut and tie: cl 4-2-7-2 is absent from this print and cl 6-7-4-4
  sets no stress limit, so the check stays REVIEW with a stated reason.
- Footings: per-face dowel block added (decompression moment per axis, face,
  required and available Ld, verdict). BC now records the compression route,
  640 mm of 750 available.
- Beams: torsion layout block added (side bars, 300 mm maximum). No existing
  beam number moved.
- Inputs: fire period 2 hours with 25 mm required cover; minimum eccentricity
  now REVIEW because e_min is zero.

**Choices and consequences** (ask, do not hard-code):

- Pile cap bar count 46 to 75 follows the crack requirement (23,491.52 mm2)
  overriding flexure (14,256 mm2), not a clause change.
- The cap's diameter selection block picks phi16 as the smallest diameter that
  satisfies both checks, while the cap is built with the manual phi_b of 20;
  the sheet labels that an override.

## Known defect in build311

Cell C240's verdict sentence prints the top shrinkage steel as "phi16 each way
at 0.0 mm spacing". The real spacing is 133 mm (E241, E242). The string is
built from an empty cell, so it must not be copied into the app.
