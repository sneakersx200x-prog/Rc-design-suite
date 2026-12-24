# Tank engine: proposal

Status: proposal only. Nothing here is implemented, and no drawing is produced
from it. The bar schedule prints `TK1` — "neither product designs a tank" —
until this engine exists and its numbers are the ones on the sheet.

## Why a proposal and not a drawing

A drawing is a reading of an engine's numbers. There is no tank engine, so
there are no numbers, so a tank sheet today would be either empty or invented.
The rule the rest of the app follows is the same here: a value that the engine
does not have is printed `—` or the drawing refuses, never a default.

## 1. Inputs

Geometry
- Plan: inside length and width, in mm. Rectangular, one cell, to start.
- Wall height from the top of the base slab to the top of the wall.
- Wall thickness per wall, or one thickness for all four, in mm.
- Base slab thickness, and whether the tank sits on grade or is buried.
- Freeboard above the water line.

Materials and exposure
- Concrete grade `f_cu`, steel grade `f_y`, nominal maximum aggregate size,
  cover to each face. All of these already exist as project inputs for the
  other members, and the tank must read the same values, not its own copy.
- Water-retaining exposure class, which is what sets the crack width limit.

Loading
- Water depth (design water level), water unit weight 9.81 kN/m3.
- If buried: soil unit weight, angle of internal friction, the water table
  level, and surcharge at grade.
- Seismic: the existing `tankLiquid` flag in `combination_engine.dart` already
  takes 1.40 E instead of 1.60 E for liquid confined in a tank. The tank engine
  reads that flag; it does not decide it again.

## 2. Hydrostatic load

Triangular, zero at the design water level, `gamma_w * h` at the base, applied
to each wall. For a buried tank the wall takes water from inside and soil plus
water table from outside: the engine designs each wall for the governing of the
two, and says which one governed.

## 3. Wall and corner moments

- Walls as slabs spanning vertically between base slab and roof or top beam,
  and horizontally between the corner walls.
- The corner fixity is the decision that matters: a corner is fixed, pinned or
  partly fixed, and the reinforcement at the corner follows from that choice.
  The engine states the assumption it used and the sheet prints it.
- A tank without a roof and with free top edges is a cantilever from the base:
  the engine has to know which case it is in, so that is an input, not a
  default.
- The base slab is designed for upward water pressure when the water table is
  above it, and for the wall's own moment at the perimeter.

## 4. Checks, each printed as PASS or FAIL with the number and the limit

- Wall flexure, per direction, top and bottom of each face.
- Shear at the base of the wall and at the corner.
- Crack width for water-retaining concrete. The limit and the clause are a
  decision to be taken from the code edition the project cites; the app already
  prints `—` rather than a default where a clause is missing, and the tank must
  do the same.
- Minimum reinforcement per face and per direction.
- Bar spacing against the aggregate size and the cover, the same clear-distance
  check the pile cap plan and section already print.
- Buoyancy and flotation for a buried tank with a high water table, with the
  factor it was checked against.
- Lap and anchorage at the corners, which is where a tank leaks.

## 5. Steel selection

Bars chosen by area required, then spacing rounded down to a buildable value,
then the provided area rechecked — the same order the stair and pile cap
engines use, so the call printed on the drawing is the area the section was
designed for. Corners get their own mark: an L-bar, a U-bar, or a lap, and the
engine says which.

## 6. What the sheet would carry, when it exists

Plan of the tank with wall thicknesses, bar marks in both directions on both
faces, and the cover dimensioned from the concrete face; a section through the
wall and base showing the same; a corner detail at a scale that makes a 20 mm
cover readable; a bar schedule with marks, lengths and weights; and notes that
name the clause behind every check.

## 7. Open decisions for the user

1. Rectangular single-cell only, or cells and a dividing wall?
2. Buried, on grade, or both, chosen per project?
3. Crack width limit and its clause: which edition does the project cite?
4. Corner assumption: fixed, pinned, or designed both ways and the governing
   one printed?
5. Roof: none, slab, or beams — and if none, the top edge is free and the wall
   is a cantilever.
