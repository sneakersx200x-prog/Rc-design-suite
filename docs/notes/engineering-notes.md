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
