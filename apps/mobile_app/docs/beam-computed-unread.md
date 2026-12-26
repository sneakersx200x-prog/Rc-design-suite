# The beam: numbers the engine computes, and who reads them

The class of defect this lists: a value is computed, a decision is taken
nearby, and the decision does not read the value. The element then reports a
state that is not the state of its own arithmetic. Two answers for one element,
and the one that travels is the one on the strip.

The beam's verdict is `beamVerdictOf` (`lib/beam_verdict.dart:53`). It reads:
`qUmaxMPa`/`qMPa`, `governing` (as a sentence), `covers.beamWidthOk`,
`firePeriodHours`, `shearOk` (the 75 mm buildability floor),
`reliesOnCompressionSteel`, and `deflectionComputed` through
`beamElementStatus`.

What it does not read:

| value | computed at | readers outside the engine | verdict reads it |
| --- | --- | --- | --- |
| `flexureOk` (muLim vs the moment) | `beam_design.dart:400` | `slab_engine`, `slab_two_way`, `panel_screen`, `pile_cap_engine`, `portal_frame_engine`, `stair_detailing`, `report/slab_pdf`, `report/slab_report`, `beam_guide` - every element except the beam | no |
| `torsion` (`TorsionDesign.verdict`, `.refused`, `.ignored`) | `torsion_engine.dart` via `beam_engine` | `beam_line_screen` (display), `bar_schedule(s)`, `verification/element_checks` | no |
| `asMinTotalMm2` (minimum steel) | `beam_engine.dart` | schedules, `verification/element_checks` (beam `steel_min` row), dxf | no |
| `seismicStirrups` | `beam_engine.dart` | `beam_line_screen` (display) | no |
| `sideBarsPerFace`, `sideBarDiaMm` | `beam_engine.dart:1486-1490` (bars on the side faces when the depth is over 600 mm) | none | no |
| `flangeConditions` | `beam_engine.dart` | none | no |
| `unbracedNote` | `beam_engine.dart` | none | no |
| `qBoundary`, `asBoundary`, `sMax`, `asvReq`, `muLimTop` | `beam_engine.dart` / `beam_design.dart` | inside the design only | no |

The last four rows are the purest form: `sideBarsPerFace`, `sideBarDiaMm`,
`flangeConditions` and `unbracedNote` have no reader at all. They are computed
and dropped, so the app knows something it never says - and a drawing that
should show side-face bars does not.

`flexureOk` is the one to be careful with. It is not simply "the verdict forgot
a check": the section is sized for its moment, so flexure passes by
construction, and the case where it does not is the doubly reinforced one, which
the verdict already turns into REVIEW through `reliesOnCompressionSteel`
(cl. 4-2-1-2-4-د, p.4-8). Adding it as a FAIL would fail a design the clause
allows. What it needs is the case where the section was held or overridden and
the moment is over the limit without compression steel - that is a FAIL, and
nothing says it today.

`torsion` is the clearest gap: `TorsionDesign.refused` and `.ignored` are
computed, and a beam whose torsion was refused reports PASS.
