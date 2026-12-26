// The printed palette, in one place, for every drawing this app writes into a
// PDF.
//
// A DXF carries its colours on layers, so a new line takes the right colour
// without being told. A PDF drawing has no layers: every line is painted where
// it is drawn. The nearest thing to a layer here is this file, and the rule is
// that a drawing takes its colours from it rather than choosing its own.
//
// The palette is the same one the shop drawings print in:
//   black   the outline, the dimensions, the text
//   red     the main steel, bottom and top
//   blue    the links and stirrups
//   green   the secondary steel and the mesh
//   orange  the notes
//   mustard a warning, and a conflict shown as an area
//
// Yellow is not in it. A printed sheet is read on white paper, and yellow on
// white paper is nearly invisible.

import 'package:pdf/pdf.dart';

import 'drawing_scales.dart';

class DrawingPalette {
  /// The outline, the dimensions and the text.
  static const ink = PdfColor.fromInt(0xFF11161C);

  static const mainSteel = PdfColor.fromInt(0xFFC62828);
  static const links = PdfColor.fromInt(0xFF1565C0);
  static const mesh = PdfColor.fromInt(0xFF2E7D32);
  static const notes = PdfColor.fromInt(0xFFEF6C00);

  /// The mustard of a warning: the same 0x806400 the DXF writes as true colour,
  /// so the two sets of drawings print the same shade.
  static const warning = PdfColor.fromInt(0xFF806400);

  // Line widths in points, the same printed millimetres the DXF uses. A
  // monochrome printer has no colour, so the widths carry the order on their
  // own: main steel over links over mesh over outline over dimension. The unit
  // lives in drawing_scales.dart, once.
  static const double strokeMain = 0.50 * kDraftingPtPerMm;
  static const double strokeLinks = 0.35 * kDraftingPtPerMm;
  static const double strokeMesh = 0.30 * kDraftingPtPerMm;
  static const double strokeOutline = 0.25 * kDraftingPtPerMm;
  static const double strokeDim = 0.18 * kDraftingPtPerMm;

  /// What the colours mean, printed on every report page: a drawing whose
  /// colours are not explained is a drawing that asks the reader to guess.
  static const String legend =
      'Drawing colours: black = outline, dimensions, text - red = main steel - '
      'blue = links - green = secondary steel and mesh - orange = notes - '
      'mustard = warning. Line widths follow the same order.';

  /// Every colour a drawing may use.
  static const List<PdfColor> all = [
    ink,
    mainSteel,
    links,
    mesh,
    notes,
    warning,
  ];
}
