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
