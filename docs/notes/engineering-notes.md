# Engineering notes

Short records of defects found and the rules they produced. One entry per lesson, newest last.

## EN-1 Section width must never be hard-coded (build 9)

**Defect.** The flexure helper that computes required steel took the compression-strip width from a
constant of 1000 mm. That is correct for a one-way slab strip and wrong for a beam, and it was wrong
for every beam section in the app.

**How it hid.** The slab module agreed with the workbook to the last decimal, because for a slab the
constant is the right answer. The beam's positive-steel branch also agreed, because that branch runs
through a different code path. The error only surfaced when the negative-steel branches were compared
cell by cell with BA8 and BF8: 431.9 and 593.6 in the workbook against numbers that were roughly 40
percent off on screen. A parity check against the wrong row, or against the slab only, would have
missed it for as long as the module lived.

**Rule.** A section width is an argument, never a constant. Every function that sizes or checks
reinforcement takes b (and h, d, d') from its caller. No engine may carry a default that happens to
equal a slab strip.

**Rule.** Each engine gets at least one test case whose width is not 1000 mm, and the expected value
comes from the workbook cell, not from the engine's own previous output.

**Rule.** Parity is per cell against the row that owns the quantity. A module is not "matching" because
the total, the section or the drawing looks right; it is matching when each printed number equals the
cell it came from.

## EN-2 Anchorage of a column dowel is per face, not per member (footings)

**Question.** The Footings sheet sizes the footing thickness on a 40 phi dowel factor and then
checks embedment against 50 phi, which flags four of the twelve footings as REVIEW. Is the 50 phi
check right, or is the sheet applying the tension value to a compression dowel?

**What the code says.** Clause 4-2-5-1 (أ), page 4-50, sets the development length by the force in
the bar at that section, not by the member. Table 4-9 at grade 30 with deformed fy 400 gives
tension 50 phi and compression 40 phi, and the 40 phi / 300 mm figure in 4-2-5-1 (ج) is a floor for
both. A column section under moment has bars in tension on one face (clause 4-2-1-3, page 4-11), so
on a footing whose base moment exceeds the decompression moment those bars do need 50 phi.

**Rule.** Never state one anchorage number for a footing dowel. State both, per face: compression
face 40 phi, tension face 50 phi, against the available embedment, and say which faces of that
footing are in tension. A blanket check in either direction is wrong, and so is declaring the
sheet wrong before the per-face split is computed.

**Numbers on build280.** Available embedment is the cantilever less cover, 750 mm on the 2.05 m
footings. Compression needs 640 mm and is met everywhere: 640 mm required against 750 mm
available. Tension needs 800 mm and would fail on four of the twelve.

**Settled by the workbook owner.** No footing in build280 has a tension face at its base, so the
four REVIEWs the tension route produced were spurious. The governing route is compression, 640 mm
against 750 mm available, on all twelve. The app therefore states one governing number per footing
and keeps the per-face explanation on screen in one line, with the tension route shown as a note on
the module rather than against every row. If a future workbook does put a base in tension, the
per-face split above still applies.
## EN-3 A bay is bounded by the slab at that bay's own aspect ratio (site layout)

**Rule.** The largest bay a column grid may use is the short span a solid slab of the chosen
thickness carries, and the aspect ratio enters that number: the workbook's expression
`t = s (0.85 + fy/1600) / (15 + 25/(L/S) + 10 beta_p)` gives 5.09 m for a square 140 mm panel and
3.50 m at 2:1. Sizing the grid on the square-panel figure alone would pass a 5.0 x 7.5 m bay whose
slab needs 200 mm, so the bay search is run per candidate bay count, at that count's own ratio.

**Why it is not a guess.** The expression is the one `lib/slab_two_way.dart` designs with
(workbook Slabs!U with beta_p from ECP 203-2025 Eq 4-82). `layout_engine_test.dart` asserts the two
produce the same required thickness on four continuity cases, so a bay the layout calls acceptable is
one the slab engine also accepts; if that ever stops being true the test fails rather than a drawing
being issued.

**Rule.** `beta_p = 0` (an interior panel, continuous on all four edges) is the bound the grid is
planned against, because it is the thickest requirement any panel in a grid can have. A plot that
fits in one bay each way has no interior panel, so the bound is recomputed once at `beta_p = 1`.

**Rule.** A panel cut by the plot boundary is checked on its bounding box, which is conservative,
and is not called a one-way panel: a triangle cut out of a square bay is not a 2:1 panel. Only a
panel that fills its box can trip the 2:1 limit, which is where the one-way route (Table 4-10,
p.4-65) takes over and the two-way expression above no longer applies.
