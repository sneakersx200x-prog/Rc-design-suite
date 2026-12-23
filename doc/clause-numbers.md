# Clause numbers in the print are reversed

The Egyptian code's print runs right to left, so a clause number read off a
page comes out backwards. The index of chapter four settles it: a printed
`2-2-2-4` is `4-2-2-2`, and a printed `3-2-2-4` is `4-2-2-3`.

**Rule: reverse the digits of any clause number taken from the page, then
check it against the chapter index before it goes into the code, a comment or
a screen. A wrong clause number in a comment is worse than no comment.**

## Chapter four, as the index has it

| Clause | Subject | Page | Printed as |
|---|---|---|---|
| 4-2-2-1 | beams, shear | 4-17 | 1-2-2-4 |
| 4-2-2-1-3 | nominal concrete shear | 4-19 | 3-1-2-2-4 |
| 4-2-2-1-4 | shear reinforcement resistance | 4-21 | 4-1-2-2-4 |
| 4-2-2-1-5 | shear reinforcement in beams | 4-21 | 5-1-2-2-4 |
| 4-2-2-1-6 | general requirements | 4-24 | 6-1-2-2-4 |
| 4-2-2-1-7 | D-regions | 4-25 | 7-1-2-2-4 |
| 4-2-2-2 | slabs and footings | 4-25 | 2-2-2-4 |
| 4-2-2-3 | punching shear | 4-25 | 3-2-2-4 |
| 4-2-2-4 | shear friction | 4-32 | 4-2-2-4 |
| 4-2-2-5 | short cantilevers | 4-33 | 5-2-2-4 |
| 4-2-3 | elements under bending moments | 4-37 | 3-2-4 |
| 4-2-4 | bearing at a support | 4-49 | 4-2-4 |
| 4-2-5 | critical sections for moments | 4-43 | 5-2-4 |
| 4-4 | serviceability limit states | 4-60 | 4-4 |

## Consequences already applied

- Punching shear is **4-2-2-3**, not 4-2-3-4. 4-2-3-4 exists and is the
  horizontal shear capacity in walls (p. 4-38); it has nothing to do with
  punching.
- Slabs and footings are **4-2-2-2**, not 4-2-2-4.
- 4-2-4-2 is the strut-and-tie reinforcement of deep beams (p. 4-42), not
  footings.
- 4-2-2-4 is shear friction (p. 4-32).

## Chapter six, as used in the app

- 6-2-1-2-2, p. 6-4: slab minimum thickness, one-way (L/30, L/35, L/40) and
  the absolute 80 mm static / 120 mm dynamic.
- 6-2-1-3-2, pp. 6-7 and 6-8: two-way minimum thickness, a/35 [6-6a], a/40
  [6-6b], a/45 [6-6c], with a the effective short span.
- 6-2-1-3-1: the two-way test, aspect ratio not more than 2 by Eq 6-1.
- 6-3-1-2, p. 6-34: the beam's effective span.
- 6-7: foundations.

## The one real code contradiction found so far

Eq 4-82's condition reads «بحور أقل من ٦ متر» while table 4-10 reads «≤ 6 m».
They are not the same statement, and the app treats 6.00 m as outside Eq 4-82
and inside the table. Recorded, not resolved.
