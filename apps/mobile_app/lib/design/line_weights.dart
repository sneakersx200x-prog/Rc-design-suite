// One set of line weights for every drawing the app paints.
//
// The user's standard, in his words: «خلي خطوط الرسم بحجم و خطوط الحديد حجم
// تاني و خطوط الكتابه نفس خطوط اللوحات الهندسيه» - the drawing's lines one size,
// the reinforcement another, and the text in the engineering sheets' own
// typeface and sizes.
//
// Before this file the painters carried the weights per call site: 217
// strokeWidth sites with seven distinct values (0.8, 0.9, 1.0, 1.1, 1.2, 1.4,
// 2.0), and beam_diagram_drawing.dart gave a bar and a dimension line the same
// 0.9 - two things a reader must tell apart, separated by nothing when the page
// is monochrome.
//
// The hierarchy is by weight, not by colour, and the ratio is what has to match
// the shop sheets: 1.00 : 0.75 : 0.42 here, 1.00 : 0.71 : 0.37 at plot scale
// (0.35 / 0.25 / 0.13 mm). A screen that reads only in colour is a colour
// scheme; the greyscale renders are the check.
library;

/// Outline and geometry: the thickest class, and the one a reader's eye lands on
/// first.
const double kLineOutline = 1.2;

/// Reinforcement: one class thinner, so a bar separates from an edge by weight
/// and not only by its colour.
const double kLineReinforcement = 0.9;

/// Dimensions, leaders and hatching: the thinnest class.
const double kLineThin = 0.5;

/// A section cut, or a boundary that must read as a cut rather than an edge.
const double kLineEmphasis = 2.0;

/// Grid centre lines: one class below the thin one, and identified by their
/// pattern rather than their weight, which is how a centre line is recognised
/// on any drawing. Long dash, dot, long dash.
const double kLineCentre = 0.65;

/// The centre line's dash pattern, in logical pixels: drawn, gap, dot, gap.
const List<double> kLineCentreDash = [7, 3, 1, 3];

/// How far a centre line runs past the member it marks, and the radius of the
/// axis bubble at its end. A centre line with no bubble says there is an axis
/// but not which one, and the label is what lets a reader say "column C2 on
/// grid B-2" instead of describing where it is.
const double kCentreLineOverrun = 8;
const double kAxisBubbleRadius = 7;
