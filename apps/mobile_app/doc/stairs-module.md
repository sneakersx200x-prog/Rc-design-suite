# Stairs: what the module is, before any code

Read from his Stairs sheet, cell by cell, and from the code clauses it cites.
Nothing here is invented: where the sheet gives a number, the number is its own;
where a clause is named, it is the clause the sheet names.

## The element

One flight, a waist slab spanning one way, with a landing at each end. The
sheet's own header: «رحلة سلم كبلاطة مصمتة باتجاه واحد». Its stated reference:
6-2-1-1-1, 6-2-1-2 and 6-2-1-3, printed pages 6-3 onwards.

## Inputs (his sheet's own list, with the units it uses)

going (mm), riser (mm), goings per flight, flight width (m), waist thickness t
(mm), bearing at each end (mm), centreline spacing (mm), end restraint (1
simply supported / 2 continuous one side / 3 the other), loading (1 static / 2
dynamic or moving), finishes (kN/m²), live load (kN/m²), fcu, fy, main bar
diameter, cover.

The sheet states where two of these come from: the live load is from the loads
code and not from ECP 203, and the restraint and loading switches are
6-2-1-2-1 items 2 and 3.

## What it computes, in the sheet's own order

Angle of the flight and the inclined-length factor; clear span from the goings;
effective span as the greater of (Lc + t) and 1.05 Lc, capped at the centreline
spacing, with the governing branch named rather than assumed; minimum thickness
L/30, L/35 or L/40 by restraint, and the absolute 80 mm for static loading or
120 mm for dynamic, whichever governs; self weight on the inclined length plus
half a rise; total dead; the factored load 1.4 D + 1.6 L; the coefficient route
allowed only while live load does not exceed dead and there is at least one
going; the sagging moment wu L²/8; d from t, cover and half the bar; As by the
rectangular stress block with fcd = fcu/1.5 and fyd = fy/1.15; As,min by
6-2-1-3 item 1 with the 0.15/0.18 percent band interpolated between fcu 30 and
40; spacing from As, rounded up to 25 mm and capped at 200 by item 4; top mesh
only above t = 160 by item 9; distribution steel by item 7 (a fifth of the main
steel and four bars per metre); bottom steel over the supports by item 5 (a
third of the midspan).

## The one thing to say out loud on the screen

His sheet says it himself in a note: there is no design clause for stairs in
this edition, and the flight is designed as a one-way solid slab under the slab
clauses. So the screen cites 6-2-1-1-1, 6-2-1-2 and 6-2-1-3 for what they say,
and says plainly that the stair itself has no clause of its own in the 2025
print.

## How it will be checked

Against his sheet, cell by cell, on at least two of his own cases: one flight
with a landing, one without, and one where the coefficient route is refused so
the refusal itself is checked. Every engine output that has a sheet cell is
compared to that cell; an engine that produces a different number from his
sheet is worse than no module.

## What the module is now (Dec 23)

The flight is laid out from the space it is built in, not from a waist typed
first. `stair_space.dart` takes the opening, the floor-to-floor height and the
units on the floor, and returns the riser, the going, the flights and the
landing, or a refusal that names the limit and the number it failed on. The
limits come from the building code (executive regulations of law 119/2008,
article 100) and the comfort relation 2R + T, which is practice and is labelled
practice wherever it prints.

`stair_detailing.dart` turns that geometry and the slab design into bar marks:
S1 the main bars cranked at both kinks, S2 the steel over each support at the
top face (the moment there is negative), S3 the distribution steel, S4 the
landing's own bars. Every mark carries the rule that put it there.

`stair_drawings.dart` builds the four views as geometry in millimetres: plan,
side view, elevation, section. The direction of travel is a value on each view,
so a test can fail a set of drawings whose plan and elevation disagree.

The stair is stored in the project under `stairs` and read back when the
project opens. The cap and the combined footing still live in statics.
