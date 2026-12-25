# ASTRUCT

**Integrated RC Design & Quantity Takeoff**
**تصميم المنشآت الخرسانية المسلحة وحصر الكميات**

A cross-platform structural design application for reinforced concrete, built
from the Egyptian code, ECP 203-2025, and from the author's own design workbook.
Every number on every screen is computed inside the application by its own
engines: it reads no spreadsheet and calls no service.

## What is in it

Slabs (solid one-way and two-way, with the plate tables his workbook designs
from), beams (flexure, shear, stirrups, live-load patterning), columns (axial and
biaxial, the moment taken from the frame, storey by storey, with the frame and
the design converged until the two agree), isolated, combined and pile-cap
foundations, loads and cover and fire inputs, and a 3D view of the building.

Each module carries its checks, its verdict and the reason for it. Where the code
is silent, or a table's source cannot be identified, the screen says so rather
than printing a number that looks certain.

## Zero is not a value

A value the analysis has not produced is `null`, never zero, and never a default
standing in for it. This is a rule for the whole repository, not for one module,
because the same defect keeps arriving in a new shape:

- a zero sentinel in a column override, which silently discarded every override
  a user typed;
- an empty case list, which designed every column on a gravity moment of zero;
- `fcuMpa = 30` on a frame builder, which gave a building the stiffness of a
  grade nobody entered and printed the result;
- a frame with no project behind it, which came back with `totalLoadKN` 0 and
  solved a problem with no load in it.

Each one looked like a result. A refusal by name is the answer: the engine
throws or returns `null`, the screen prints the sentence in the reader's
language, and nothing is designed on a number that does not exist.

The open question this leaves, written down so it is asked of the next reader
rather than rediscovered: how many callers take a total load or a reaction and
never check that the analysis it came from had a load in it? Today the answer is
one and none - `ModelFrame3.totalLoadKN` is printed on the analysis screen, and
`Frame3Result.reactions` is read nowhere in `lib` - and the space frame now
refuses before either can be zero. The next caller is the one this note is for.

## The repository is public on purpose

The app checks `https://api.github.com/repos/sneakersx200x-prog/Rc-design-suite/releases/latest`
on launch and when it comes back to the foreground, with no token, to tell him a
new version is published. **Making this repository private switches that check
off in silence**: an unauthenticated request to a private repository answers
404, the app treats every failure as "carry on as before", and the update notice
never appears again. Nothing breaks, nothing is reported, and nobody finds out
until a release is published and he does not get it.

If the repository has to be private, the release list has to move somewhere
public first. `lib/update/release_source.dart` carries the same warning where
someone changing it will read it.

## Identity

The mark is his: a hand-drawn A with a column section inside it and a dimension
line beneath.

## Authorship

© عبدالرحمن ممدوح — جميع الحقوق محفوظة
All rights reserved. Developed solely by Abdelrahman Mamdouh.
