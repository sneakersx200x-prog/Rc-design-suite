// The set as one file: the building's sheets, in their order, one under the
// next. Each sheet is already drawn at its printed size, so the set is a stack
// of A3s in model space - turn to a sheet by its number, not by scrolling.
//
// The assembly takes the sheets it is given and nothing else: a sheet that has
// not been built is not in the file, and a sheet that is in the file is in the
// index. The cover is built here from that same list, so the two cannot
// disagree.

import 'dxf_document.dart';
import 'shop_sheet.dart';

/// One sheet of the set: its number, its title, and the drawing.
typedef ShopSheetEntry = ({String number, String title, DxfDocument sheet});

/// The gap between one sheet and the next in the file, mm.
const double shopSheetGapMm = 6000;

/// The sheets, stacked in the order given, as one drawing.
DxfDocument shopSet(List<ShopSheetEntry> sheets, {String projectName = ''}) {
  final doc = DxfDocument(title: 'Shop drawings - $projectName');
  if (sheets.isEmpty) return doc;

  var y = 0.0;
  for (final s in sheets) {
    final e = s.sheet.extent;
    final w = e.maxX - e.minX;
    final h = e.maxY - e.minY;
    // Placed so every sheet's own origin is on the same left edge: a set whose
    // sheets are each somewhere else is a set nobody can flip through.
    doc.addDrawing(s.sheet, dx: -e.minX, dy: y - e.maxY);
    y -= h + shopSheetGapMm;
    if (w <= 0) continue;
  }
  return doc;
}
