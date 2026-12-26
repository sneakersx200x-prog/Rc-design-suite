/// The smallest scale each drawing may print at, and the room it keeps around
/// itself.
///
/// One place, because a floor and the drawing it protects are one statement:
/// the floor says "this drawing needs at least this much height", and the
/// drawing computes the scale it can reach from the height it was given, less
/// the pad it keeps for its own labels. When the pad below changed and the
/// floor above did not, the floor stopped being true - and nothing failed, the
/// page just printed a drawing smaller than the sheet promised.
///
/// So each writer's `minDrawingHeight` reads the same constants its paint
/// method reads. The values and the measurement behind every one of them are
/// in `tool/report-constants.tsv`.
library;

/// Points per millimetre, at 72 pt to the inch. A floor converts the member's
/// millimetres with this, and the drawing converts them back, so the two agree
/// on what a millimetre is on paper.
const double kPtPerMm = 2.834645669;

/// The drafting convention's rounded figure for the same unit: 2.835 pt to the
/// millimetre, the number pen widths are named against in a drawing schedule.
/// It is not a second measurement of a millimetre - [kPtPerMm] is the exact
/// one - it is the figure a pen weight is rounded to, so a 0.50 mm pen is the
/// 2.835 x 0.50 the DXF's line weights were written against.
const double kDraftingPtPerMm = 2.835;

// ---------------------------------------------------------------------------
// The smallest scale each drawing may print at.
//
// Measured against what the set actually prints, not chosen: a floor finer than
// the real scale would refuse pages that print today.
// ---------------------------------------------------------------------------

/// The column section: 1:25 is a shop scale - the bar, the link and the cover
/// are still readable on paper at it.
const double kColumnSmallestScale = 1 / 25;

/// The column detail on its own phone-width sheet: the same 1:25, with the
/// dimension band the section does not carry.
const double kColumnDrawingSmallestScale = 1 / 25;

/// The beam section. The set prints beams at 1:43 to 1:73, so 1:80 is the
/// coarsest the sheet may print at, not the scale it prints at.
const double kBeamSmallestScale = 1 / 80;

/// The wall elevation. The set prints W1 at 1:123 and W2 at 1:155, so 1:160 is
/// the coarsest it may print at.
const double kWallSmallestScale = 1 / 160;

/// The punching plan: the column plus its critical perimeter at 1:50.
const double kPunchSmallestScale = 1 / 50;

// ---------------------------------------------------------------------------
// The room each drawing keeps, in points.
//
// These are the drawing's own padding: its paint method subtracts them from the
// height it was given before it works out the scale, and its floor adds them
// back. Change one here and both sides of the statement move together.
// ---------------------------------------------------------------------------

/// Above and below the column section, each side: room for the scale label.
const double kColumnPad = 16.0;

/// Above the column detail: its title.
const double kColumnDrawingPadTop = 26.0;

/// Below the column detail: two dimension rows and their text.
const double kColumnDrawingPadBottom = 62.0;

/// Left of the column detail: the column of dimension text.
const double kColumnDrawingPadLeft = 54.0;

/// Right of the column detail: air.
const double kColumnDrawingPadRight = 16.0;

/// Above and below the beam section, each side: its title and its dimension.
const double kBeamPad = 40.0;

/// Above and below the wall elevation, each side.
const double kWallPad = 30.0;

/// Above and below the punching plan, each side: keeps its dimension off the
/// perimeter.
const double kPunchPad = 22.0;
