# The printed palette

Every shop drawing the app writes is read on white paper, usually on a printer
with one colour in it. Colour on these sheets is therefore not decoration: it
says what a line **is**. A new sheet takes the palette from `addElementLayers`
and never picks a colour of its own.

| Layer | Index | True colour | What it is |
| --- | --- | --- | --- |
| `CONCRETE` | 7 | - | outlines, sections, the solid the steel sits in |
| `REBAR` | 1 | - | main bars, bottom and top |
| `LINKS` | 5 | `0x008CFF` | links and stirrups |
| `MESH` | 3 | - | secondary steel and the mesh mats |
| `DIM` | 7 | - | dimensions and their lines |
| `TEXT`, `TITLE`, `SHEET`, `COLUMN`, `HIDDEN` | 7 | - | words, frame, setting-out, dashed edges |
| `NOTES` | 30 | - | the sheet's notes |
| `WARN` | 30 | `0x806400` | a warning, and a conflict shown as an area |

Black carries the geometry. Red, blue and green are the steel. Orange is what
the sheet says in words. Olive is the one thing that is not a drawing.

## Rules

1. **No yellow.** Index 2 is AutoCAD's default model-space colour and is nearly
   invisible on white paper; index 50 is the same yellow under another number.
   Both are banned, and `test/dxf_palette_test.dart` fails the build on either.
2. **Colour lives on the layer, never on the entity.** Every entity is BYLAYER,
   so a new line takes the right colour without being told.
3. **The warning and the links are true colour, not an index.** There is no
   olive in AutoCAD's index table - index 50 is (255,255,0), plain yellow - so
   `WARN` writes `420 = 0x806400` beside `62 = 30`. `LINKS` writes
   `420 = 0x008CFF` beside `62 = 5`, so a greyscale plot still prints the links
   lighter than the main bars. A reader whose software ignores true colour still
   sees a colour from the palette.
4. **Line width carries the meaning when colour cannot.** A monochrome copy has
   no red and no blue, so the widths are ordered: main bars 0.50 mm, links
   0.35 mm, mesh 0.30 mm, concrete 0.25 mm, dimensions 0.18 mm.
5. **The warning is never a hairline.** It is drawn at 0.35 mm or heavier: the
   olive is the faintest shade in the palette and a thin line of it disappears
   on white.

## What a greyscale plot does to it

Measured on `test/zz_shade_probe.dart`'s comparison sheet, printing each colour
as its own luminance:

| Layer | RGB | Grey |
| --- | --- | --- |
| `REBAR` | 255,0,0 | 76 |
| `LINKS` | 0,140,255 | 111 |
| `MESH` | 0,255,0 | 150 |
| `NOTES` | 255,127,0 | 151 |
| `WARN` | 128,100,0 | 97 |

Nothing disappears, and the warning lands as a middle grey. The order is the
one a fixer reads: main bars 76, links 111, mesh 150. Index 5 would have put the
links at 29, darker than the bars they hold, which is why the links carry a true
colour.
