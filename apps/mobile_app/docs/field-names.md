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
| `asMin` | `asMinTotalMm2` | `beam_engine.dart`, `column_engine.dart`, `wall_engine.dart`, `walls_engine.dart` | mm² over the whole section |
| `asMin` | `asMinPerMetreMm2` | `stair_engine.dart` | mm² per metre of width |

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

How each was decided, so the next one can be decided the same way: read the
expression that builds the field, not the places that use it. `beam_engine`
multiplies by `width * d`, `column_engine` by the section area, `wall_engine` by
`0.005 * areq`, `walls_engine` by the section area - all totals. `slab_engine`,
`slab_two_way` and `stair_engine` multiply by `1000 * thickness`, i.e. by a metre
of width - per metre. Where two of them met in one file, the compiler was the
arbiter.

Rules that came out of the audit:

- **A rename is done by the compiler or not at all.** A search-and-replace finds
  the string; only the compiler knows whether the site was the same field. One
  file here held both `PanelResult.asMin` and `TwoWayDesign.asMin`, and a blind
  replace of `.asMin` in it renamed the wrong type. Seven errors, and the
  compiler is what caught them. Rename the declaration first, then let
  `flutter analyze` list the sites, and fix each site by the type it names.

- A field that holds a number the code asks for, a number the engineer entered,
  or a number the app computed says which, in its name or in the row that prints
  it.
- A number that was not computed is `null`, never `0` and never a plausible
  default.
- When one row mixes a copied number with a computed one, the row prints both
  and says which is which.


## A number computed in the workbook is never carried as a constant

Fifth instance of the same defect, so it is a rule now.

`serviceRatio` was `1.44496908375492` in `footing_engine.dart`. That is not a
value anyone chose: it is `Footings!B9 = MIN(Tables!C101, Loads!C32 /
Loads!C35)` evaluated on one project - 12.853 / 8.895. The sheet computes it
from the dead and live loads every time; the app froze the result. It is right
until the dead/live split changes, and then it is silently wrong, and it looks
exactly like a value someone chose.

**The tell is the decimal places.** Four, five, six significant figures in a
source file is a number that came out of a division. A person decides 250, 1.4,
1.5, 0.6. Nobody decides 1.44496908375492.

Checked across the engines for the same shape, and the list is short because the
rest of the long literals are geometry:

| Constant | Where | Verdict |
|---|---|---|
| `1.44496908375492` | `footing_engine.dart` | was frozen, now computed by `serviceRatioOf(loads)` with `Tables!C101`'s 1.5 as the cap |
| `3.141592653589793` | bar areas, three files | pi. Mathematical, not project-derived |
| `0.8660254037844386` | `aggregate_iso_geometry.dart` | cos 30. Mathematical |
| `0.7071067811865476` | `influence/joint_detail_painter.dart` | cos 45. Mathematical |
| `35.264389682754654` | `design/building_3d.dart` | the isometric pitch of the 3D view. A presentation constant, not a design number |
| `0.223232` | `k_limits.dart` | `Loads!C17`, and it is already computed there as `ad_lim*(1-ad_lim/2)`, not typed |

Nothing else in the engines carries a project-derived number as a constant. When
one appears, the rule is: compute it where the inputs live, and if the reference
caps it, print that the cap bound.
