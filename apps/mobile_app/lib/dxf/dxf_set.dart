import 'dart:math' as math;

// A set: every element drawing the project has, laid out on one sheet, so the
// office gets a file it can open and plot rather than fifteen files it has to
// sort.
//
// The layout is a grid of cells, each cell the size of the largest drawing in
// the set plus a gap, so no drawing is ever cropped and every drawing keeps its
// own scale. Each drawing keeps its own title strip; the set adds the frame and
// the sheet number, because a sheet of a set is numbered by the set.

import 'dxf_document.dart';
import '../app_identity.dart';

/// One drawing in the set, with the name it is filed under.
class DxfSetMember {
  const DxfSetMember(this.name, this.drawing);

  final String name;
  final DxfDocument drawing;
}

/// The set: members, and the sheet they are laid out on.
class DxfSet {
  DxfSet({required this.projectName, this.columns = 2, this.gapMm = 2500});

  final String projectName;

  /// How many drawings across. Two is what an A3 at 1:50 holds without the
  /// drawings becoming unreadable. A whole building is more than an A3 holds,
  /// so zero asks for a block as square as the drawings allow: fifty-three
  /// sheets in two columns made a strip 45 m wide and 342 m tall, which is not
  /// a sheet anybody can look at, let alone print.
  final int columns;

  /// The space between one drawing's box and the next, mm.
  final double gapMm;

  final List<DxfSetMember> members = [];

  void add(String name, DxfDocument drawing) =>
      members.add(DxfSetMember(name, drawing));

  /// The column count that makes the block closest to square, given the cell
  /// the drawings need.
  int _squareColumns(double cellW, double cellH) {
    if (cellW <= 0 || cellH <= 0) return 1;
    final n = members.length;
    final ideal = math.sqrt(n * cellH / cellW);
    final cols = ideal.round();
    return cols < 1 ? 1 : cols;
  }

  /// The sheet that lists the rest: number, name, and the count, in columns so
  /// the sheet is used rather than a thin column down its left edge. A set of
  /// forty-seven frames with no index is a hunt; an index that leaves ninety
  /// per cent of the sheet empty is a list.
  DxfDocument indexSheet({double? widthMm}) {
    final doc = DxfDocument(title: 'Index - $projectName');
    doc.layer('TITLE', kDxfBlack, lineWeightMm: 0.35);
    doc.layer('TEXT', kDxfBlack, lineWeightMm: 0.25);
    final n = members.length;
    final cols = n > 36 ? 4 : (n > 24 ? 3 : (n > 8 ? 2 : 1));
    final perCol = (n / cols).ceil();
    const rowPitch = 330.0;
    // The columns are spread across the sheet's own width, so the index reads
    // as a page rather than as a column down one edge with the rest left empty.
    final colPitch = widthMm == null || widthMm <= 0 ? 4600.0 : widthMm / cols;
    const textH = 150.0;

    doc.text('SHEET INDEX', x: 0, y: 0, heightMm: 400, layer: 'TITLE');
    doc.text(
      '$projectName   -   $n drawings',
      x: 0,
      y: -700,
      heightMm: 200,
      layer: 'TEXT',
    );

    for (var i = 0; i < n; i++) {
      final col = i ~/ perCol;
      final row = i % perCol;
      doc.text(
        '${i + 1}.   ${members[i].name}',
        x: col * colPitch,
        y: -1300 - row * rowPitch,
        heightMm: textH,
        layer: 'TEXT',
      );
    }
    return doc;
  }

  /// The whole set as one drawing.
  DxfDocument build({
    DateTime? date,
    String revision = 'A',
    bool isDemo = true,
  }) {
    final sheet = DxfDocument(title: 'Set - $projectName');
    if (members.isEmpty) return sheet;

    // The cell is the largest drawing's box: one size for every cell keeps the
    // sheet regular, and a drawing smaller than its cell simply has more white
    // around it.
    var cellW = 0.0, cellH = 0.0;
    final boxes = <({double w, double h})>[];
    for (final m in members) {
      final e = m.drawing.extent;
      final w = e.maxX - e.minX, h = e.maxY - e.minY;
      boxes.add((w: w, h: h));
      if (w > cellW) cellW = w;
      if (h > cellH) cellH = h;
    }
    final cols = columns <= 0 ? _squareColumns(cellW, cellH) : columns;

    // The index is a sheet of the set: it sits above the grid, in a strip of
    // its own, so it is not squeezed into a cell sized for a drawing and the
    // drawings are not stretched to fit its height.
    final index = indexSheet(widthMm: cols * (cellW + gapMm));
    final idx = index.extent;
    final idxH = idx.maxY - idx.minY;
    final gridTop = -(idxH + gapMm * 2);

    for (var i = 0; i < members.length; i++) {
      final m = members[i];
      final e = m.drawing.extent;
      final col = i % cols;
      final row = i ~/ cols;
      // The cell's top-left corner, with the drawing placed against it.
      final cellX = col * (cellW + gapMm);
      final cellY = gridTop - row * (cellH + gapMm);
      final dx = cellX - e.minX;
      final dy = cellY - e.maxY;
      sheet.addDrawing(m.drawing, dx: dx, dy: dy);

      // The cell's own frame and the drawing's name above it: a set is read by
      // turning to a sheet, and a sheet without a name is a hunt.
      final w = e.maxX - e.minX, h = e.maxY - e.minY;
      sheet.rect(
        cellX - 300,
        cellY - h - 300,
        w + 600,
        h + 600,
        layer: 'TITLE',
      );
      sheet.text(
        '${i + 1}. ${m.name}',
        x: cellX,
        y: cellY + 120,
        heightMm: 220,
        layer: 'TITLE',
      );
    }

    // The index itself, drawn in its own strip at the top of the sheet.
    sheet.addDrawing(index, dx: -idx.minX, dy: -idx.maxY);
    sheet.rect(
      -300,
      -idxH - 300,
      (idx.maxX - idx.minX) + 600,
      idxH + 600,
      layer: 'TITLE',
    );

    // The sheet's own strip: what the file is, and whose project.
    final rows = (members.length / cols).ceil();
    final footY = gridTop - rows * (cellH + gapMm) - 1200;
    final width = cols * (cellW + gapMm);
    sheet.line(0, footY, width, footY, layer: 'TITLE');
    sheet.text(
      'SHOP DRAWINGS   $projectName',
      x: 0,
      y: footY - 400,
      heightMm: 300,
      layer: 'TITLE',
    );
    final d = date;
    final stamp = d == null
        ? ''
        : '${d.year}-${d.month.toString().padLeft(2, '0')}-'
              '${d.day.toString().padLeft(2, '0')}';
    sheet.text(
      'Rev $revision   $stamp   '
      '${members.length} drawings   + index',
      x: 0,
      y: footY - 800,
      heightMm: 180,
      layer: 'TITLE',
    );
    sheet.text(
      'ECP 203-2025   $kAppName   (mm)',
      x: 0,
      y: footY - 1100,
      heightMm: 180,
      layer: 'TITLE',
    );
    return sheet;
  }
}
