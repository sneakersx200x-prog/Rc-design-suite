# The column's axial: P or Q, measured on one building

Measured 27 Dec 2026 on `roof-own-load` (from `18c8f90d`). A probe built the
same building twice, changing only which of the two line loads the reaction is
taken at, and read the design the engine returns. Nothing in `lib/` changed.

Building: 3 bays of 5 m, 2 of 6 m, 5 storeys, 3.1 m, the project's own loads.
Lateral case 30 kN a storey along each axis. 12 columns, 24 groups.

## The question

`beam_loads.dart:414-419` defines two line loads for one line:

```
designLoadKNm: slab.momentKNm.first + model.deadFactor * (wall + self),
frameLoadKNm:  slab.shearKNm.first  + model.deadFactor * (wall + self),
```

and the comment above `designLoadKNm` says the frame and the columns take
`frameLoadKNm`, the Q one. The frame does (`frame3_for_model.dart:207` reads
`design.frameLoadKNm`). The column engine does not: `column_engine.dart:1944`
computes its reaction envelope at `designLoadKNm`, the P one.

So the same building's frame moments are solved on one load and its columns'
axial is computed from another.

## The measurement

| | axial P kN | axial Q kN | P/Q |
|---|---|---|---|
| C1, corner | 170.5 | 168.3 | 1.013 |
| C2, edge | 328.8 | 351.6 | 0.935 |
| C3, edge | 326.4 | 168.3 | 1.939 |
| C4, edge | 313.9 | 290.1 | 1.082 |
| C5, interior | 501.2 | 484.1 | 1.035 |
| C6, interior | 494.8 | 290.1 | 1.706 |
| C9, interior | 494.8 | 290.1 | 1.706 |
| C12, edge | 326.4 | 168.3 | 1.939 |

The ratio is not one number. It runs from 0.935 to 1.939: on C2 the Q load is
the larger, on C3 and C12 it is little more than half the P load. A single
"P/Q = 1.333" from the 5 x 6 panel's P and Q does not describe what reaches a
column, because a column sits at a support of two lines and each line's
reaction envelope peaks at a different support.

Column steel, both designs run through the engine's own path with only the
reaction replaced:

| | steel kg |
|---|---|
| axial on P (today) | 4292.9 |
| axial on Q | 4069.2 |

**-5.21%**, not -33%. The sections step, so the saving does not follow the
axial ratio, and two groups come out heavier under Q than under P: C5-G1 goes
from 500 x 500 with 2011 mm2 to 450 x 450 with 2413 mm2, 242.4 kg to 293.6 kg,
because a smaller section with more steel carries the same load once the
slenderness and the moment are re-read.

## What this settles and what it does not

Settled: the comment and the code disagree, and the cost of that disagreement
is about 5% of the column steel on this building, not a third. The direction
is not uniform either, so it cannot be called "conservative" as a whole.

Not settled: which load a column should carry. Neither P nor Q is the
geometric tributary - on a 5 x 5 panel that is 59.0 kN/m against P 39.333 and
Q 29.5 - so the question is not "pick the bigger", it is which equivalent
load the code's slab-to-beam reduction is defined to give the support. That
needs the clause, not another run of this probe.

Until it is settled, the roof's own load (worth 11.0% of a roof beam's steel,
in the direction that depends on the project) does not depend on the answer:
it is about which storey gets which areal load, not about how a line's share
is computed. The two can be measured and fixed independently.
