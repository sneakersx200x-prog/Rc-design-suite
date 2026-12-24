# Places where the app says it cannot do something it can

Read this before writing a refusal. The rule it exists for:

> "No input" is useful. "No capability" sends the engineer looking for another
> tool while the tool is in their hand.

A refusal that names a missing input is a to-do. A refusal that says the app has
no such design is a lie about the product, and it is worse than a missing
feature, because a missing feature is a gap the engineer works around and a
false absence is a gap the engineer believes in.

Found 24 Dec 2026, while turning the hollow-block row into a real schedule.

## Wrong: the capability exists and the text denies it

**1. `bar_schedules_screen.dart:817` — "the app has no hollow-block slab design yet"**
The engine is `lib/ribbed_slab.dart` (`RibbedDimensions`, `RibbedTwoWayBranch`,
`RibSteel`, `TransverseRibs`, `RibbedSpanCheck`) and the screen is
`lib/ribbed_screen.dart`, titled "Hollow block — RIBBED SLAB / 6-2-2". What is
missing is the schedule, not the design.

**2. `bar_schedules_screen.dart:825` — "the app has no waffle slab design yet"**
The same engine, the `RibbedKind.waffle` branch, with the 6-2-2-5 limits
written in it. Same missing piece: the schedule.

**3. `layout_engine.dart:1672` and `layout_screen.dart:593` — "this project has no beam widths yet"**
`BuildingModel.beamWidthM = 0.25` (`building_model.dart:287`) and
`beamWidthMmPerLine` (`:238`) both exist, and the beam schedule reads them.

**4. `building_model.dart:76` — "The model carries no size for walls yet, so BuildingModel.walls is null"**
`app_state.dart:176` fills it: `walls: modelWalls(projectWalls())`. The model
contradicted itself in its own comment.

**5. `bar_schedules.dart:1279` — "no stair opening is read from the project yet"**
`app_state.dart:302` reads `project.modules['stairs']`, and `StairsProject`
holds the room and the flight in the project file.
*Fixed 24 Dec 2026 (`3476a9c`+): the sentence now says both numbers are held in
the project file and the missing input is a room the stair fits, with its
Arabic key changed in the same commit.*

## Half right: the gap is real but the sentence overstates it

**6. `bar_schedules.dart:143` — "The app has no hook detail read yet"**
The bend table exists: `bendDiameterMm` (6φ, 8φ) and `hookBendMm`, from printed
4-52. What does not exist is the hook's own leg drawn as a detail. The sentence
should say both, not one.

**7. `bar_schedules.dart:638` — "the model has no column locations for footings yet"**
The model has columns and `footingsForModel(model)` reads them. The case that
prints this row is an empty design result, not missing columns. A wrong cause is
worse than a vague one: an engineer who reads it goes and checks the columns,
finds them fine, and stops trusting the row.

**8. `bar_schedules_screen.dart:691` — "the app has no slab panel design yet for this panel"**
Printed when `twoWayDesignFor` refuses the panel. The capability is there and
the panel was refused. Say the panel was refused, not that the app cannot.
*Fixed 24 Dec 2026 (`3476a9c`+): the row now says the panel was refused by the
two-way design and that the design says why, with its Arabic key.*

## Right: these name a gap that is real

**9. `bar_schedules.dart:655`, `:670`, `:687`** — no pile cap, no combined
footing, no walls in the project. Driven by `pileCapIsSet()`,
`combinedFootingIsSet()` and `projectWalls()`.

**10. `ribbed_slab.dart:380`, `:902`** — the panel was not designed because a
6-2-2 limit failed. A refusal with its limit named.

**11. `slab_engine.dart:264`** — "the load distribution and the moments are not
designed here": a module boundary, correctly stated.

## The test that keeps this honest

A row that refuses must name an input. `schedule_refuses_starters_test.dart`
holds the two halves of the same project — without the element, no steel row;
with it, the rows appear — and the same shape applies to every refusal added
from here on.
