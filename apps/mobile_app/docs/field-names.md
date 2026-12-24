# Field names that do not say what the number is

A standing warning for whoever writes the next engine. Every entry is a field
whose name, read on its own, can be taken for something else: a load for a
pressure, a total for a rate, a percentage for a coefficient. A comment saying
so is read once; a name that says it is read every time.

Renamed so far (the compiler found every site):

| Was | Now | Where | Why |
|---|---|---|---|
| `qMax`, `qMin` | `pileLoadMaxKn`, `pileLoadMinKn` | `pile_cap_engine.dart` | a pile load in kN, not a soil pressure |
| `qMax`, `qMin` | `soilPressureMaxKnm2`, `soilPressureMinKnm2` | `footing_engine.dart` | a bearing pressure in kN/m², not a pile load |
| `asMin` | `asMinTotalMm2` | `footing_engine.dart` | mm² over the whole section |
| `asMin` | `asMinPerMetreMm2` | `slab_engine.dart`, `slab_two_way.dart` | mm² per metre of width |

Still to rename, in the order they are most likely to mislead:

| Field | Reads as | Is |
|---|---|---|
| `qAll` (`FootingsConfig`), `qAllow` | a load | the allowable soil stress, kN/m² |
| `serviceRatio` | a safety factor | Pu / Ps, 1.445 |
| `muMinPlain`, `muMinDeformed` | coefficients | percentages, 0.25 and 0.15 |
| `slabK` | a slab constant | 0.6, a slab formula used inside the footing engine |
| `betaInterior`, `betaEdge`, `betaCorner` | the plate coefficient `beta` | pressure factors 1.15 / 1.30 / 1.50 |
| `beta` (slab) | the same symbol | a moment coefficient; same name, different meaning |
| `d`, `d1`, `dActual`, `dPunch`, `dFlexure`, `dShort`, `dLong` | "the depth" | seven different depths across these engines |
| `thickness`, `thicknessRequired`, `thicknessOverrideMm` | "the thickness" | required, adopted and entered are three numbers |
| `slabType`, `aggregateType` | a description | numeric codes 1 and 2 selecting fire tables |
| `pileCapacityKn` | a capacity | the allowable (service) capacity, not the ultimate one |
| `asMin` (beam, column, wall, stair engines) | mm²/m or mm²? | not yet audited: check before using |

Rules that came out of the audit:

- A field that holds a number the code asks for, a number the engineer entered,
  or a number the app computed says which, in its name or in the row that prints
  it.
- A number that was not computed is `null`, never `0` and never a plausible
  default.
- When one row mixes a copied number with a computed one, the row prints both
  and says which is which.
