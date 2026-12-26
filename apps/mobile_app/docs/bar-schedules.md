# Bar schedules: one schedule per repeated element

The set prints one schedule for every element the app designs, in the same six
columns: mark, bar, shape, cut, No., weight. Two elements that are the same
element repeated share one schedule, because a mark follows the shape and the
steel, not the position on the plan.

## The rule

Two elements are one element when every row matches: the same role, the same
diameter, the same spacing, the same shape, the same cut length, the same count,
and the same bar call once the element's code is taken off the mark. Anything
different anywhere keeps them apart.

It is not a size comparison. Two panels of the same size with different steel stay
two schedules, and so do two columns whose sections agree but whose bars do not.

The merged element keeps the first code, multiplies every count by how many
elements it covers, and names every code in its note. Nothing is absorbed
silently, and the merged mark's counts are the count for one element times the
number of them.

## What it did, by family

| family   | elements before | after | steel     |
| -------- | --------------: | ----: | --------: |
| slabs    |               6 |     1 | 2,241.3 kg |
| beams    |              17 |     4 | 1,657 kg   |
| columns  |              24 |     6 | 3,820 kg   |
| footings |              12 |     4 | 1,786 kg   |
| the set  |              67 |    28 | 10,865.9 kg |

The set's total is the same before and after. That is the check that the merge is
a consolidation and not a deletion: if a family's total had moved, the merge would
have been wrong for that family and would have been reverted.

## Guards

- `test/bar_schedule_chain_test.dart`: every element equals the sum of its rows
  exactly, the elements add to the building total, and a row that prints an
  engine's steel carries that engine's own count and diameter.
- `test/bar_schedule_total_test.dart`: the printed rows add up to the printed
  total at the precision they are printed to, and no row calls a number
  "proposed".
- `test/l10n_schedule_notes_test.dart`: every sentence the page can print has an
  Arabic key, walked from the page's own element list.

## What the schedule does not do

- The waste allowance is an element of its own, from `Tables!C81` (8% steel) and
  `Tables!C82` (3% concrete). It is stated beside the element rows and never
  folded into a cut length, because a factor folded into a length is invisible.
- A row that cannot carry a count says why, in one of four kinds: NOT BUILT YET,
  NOT IN EITHER, NO BAR CALL, SAMPLE INPUT.
- The strap limb on a beam row is a gap until the engine exposes per-span
  moments: the section where a bar is no longer required cannot be taken from
  another section.
- A column row covers the floors its design group covers (1–3, 4–5). The model
  carries no per-floor section, so a per-floor schedule would need that input
  first, not a schedule change.

## A reduction that belongs to an anchorage, and never to a lap

The As(required)/As(provided) reduction of p.4-51 item z (cl. 4-2-5-3-a, p.4-54)
is applied to an anchorage length and never to a lap: p.4-57 defines a lap as
equal to Ld, so discounting both takes the same credit twice for one bar. In
`lib/beam_line_screen.dart` the reduction sits on `ldM`, the anchorage length in
metres, and it is applied only when the bar is over-provided
(`requiredMm2 > 0 && areaMm2 > requiredMm2`), so the length can only shorten and
a zero required area cannot divide.
