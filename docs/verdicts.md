# Hand-built verdicts: audit

Rule, from the portal frame defect (26 Dec 2026): a verdict sentence composed by
hand, whose default branch means success, is a defect. A verdict's default must
be unknown or review. Any `default`/`else` that returns a pass is a design
fault, not a missing line.

## Fixed

**lib/portal_frame_screen.dart — `_verdictAr`.** Branches for the joint, the
column, the confinement, the cover, the support end and the anchorage; no
branch for the frame's joint checks and none for the beam. A frame the engine
failed printed «كل الفحوصات عدّت: القص، والعمود، والوصلة، والتمكين».
Now: joint checks (first, in the engine's order), joint, column, beam flexure,
beam shear, confinement, cover, support end, anchorage. Every branch of
`portal_frame_engine.dart`'s chain has a twin here. The beam sentences name the
frame through `PortalFrameInput.name`.

## Checked and sound

- **lib/slab_engine.dart — `verdict(t)`**: PASS/FAIL from `passes(t)`. No branch
  chain, no default.
- **lib/stair_space.dart — `_verdict`**: the default path is the failure path,
  and it prints the first refusal's own message.
- **lib/cover_inputs.dart — `verdictLine`**: every fall-through refuses ("no
  fire verdict is claimed"), and the last branch is a fail. This is the pattern
  the rule asks for.
- **lib/column_seismic_detail.dart — `verdictWord`**: FAIL, then NOT READ, then
  PASS; an empty block is NOT READ.
- **lib/pile_cap_engine.dart — `overall`**: FAIL, then REVIEW while anything is
  uncomputed, then PASS. The best example in the tree; the comment says why.
- **lib/wind_gates.dart — `line`**: PASS/FAIL from a boolean.
- **lib/l10n.dart — `statusText`**: a dictionary lookup, and an unknown word
  falls through to the word itself, never to PASS.

## At risk — the owner's call, not changed here

- **lib/family_verdict.dart — `columnGroupStatus`**: the last return is
  `'PASS on the arithmetic; the column model is not verified against a code
  clause'`. Every branch before it checks a failure or a fire cover, but there
  is no branch for a group whose demand was never computed, and that would land
  on the PASS. By the rule, that default belongs to REVIEW.
- **lib/report/wall_pdf.dart — `wallSheetStatus`**: FAIL and REVIEW are found by
  `startsWith` on three check strings, and anything else falls to
  `'PASS on both routes'`. A check string that is empty — a check that never
  ran — starts with neither, and reads as PASS.

## The rule, as it came out of this audit

The rule is code, not a comment: `lib/verdict_order.dart` holds it once, and its
last gate refuses to return a pass for a line that is neither a pass nor a
verdict. A rule written in a comment and not in code drifts — footing's
`_statusOf` carried the rule in its own doc comment and returned PASS anyway.


A verdict that takes a **subset** of the checks, plus a default that means
success, is a pass that lies. The fix is not to add the missing checks to each
copy — it is to put the verdict in **one place** and have every copy call it.

`lib/verdict_order.dart` / `worstVerdict` is that place: FAIL, then REVIEW
(including anything uncomputed or unreadable), then PASS only when every line is
a pass. Four copies were found reading three checks out of eight:

1. `report/wall_pdf.wallSheetStatus`
2. `walls_screen._statusOf` — the copy the engineer actually reads in the wall list
3. `report/wall_pdf._verdict` — the badge on the same sheet, so the sheet could
   contradict itself: REVIEW in the line, PASS in the badge
4. `footing_screen._statusOf` — PASS on bearing with settlement never checked,
   while the comment above the function states the opposite rule

All four now reduce through `worstVerdict` or through a single REVIEW word.

## Checked and sound, second pass

- **lib/verification/element_checks.dart — `verdictFromSentence`**: FAIL, then
  OK, then REVIEW (split into not-computed when it asks for an input), and an
  unrecognised sentence returns **review**, not pass. The default is the
  conservative one, which is what the rule asks for.

## Pattern to watch

A comment that states a rule while the function under it breaks it — footing's
`_statusOf` carried the rule in its own doc comment and returned PASS anyway.
