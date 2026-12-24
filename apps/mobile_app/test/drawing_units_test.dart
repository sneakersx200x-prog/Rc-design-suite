// One value, three surfaces.
//
// The number a drawing prints is the number the screen shows while the line is
// drawn, and the number the PDF prints beside the same member. Three formatters
// for one length is how a plan reads 12000 on the sheet and 12.00 m on the
// screen, and the two agree until somebody edits one of them.

import 'dart:io';

import 'package:astruct/drawing_units.dart';
import 'package:astruct/dxf/dxf_document.dart';
import 'package:astruct/plan_editor/plan_geometry.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every TEXT value in a DXF file, in the order the file writes them.
List<String> _texts(String dxf) {
  final out = <String>[];
  final lines = dxf.split('\n');
  for (var i = 0; i + 1 < lines.length; i++) {
    if (lines[i].trim() == '1') out.add(lines[i + 1]);
  }
  return out;
}

void main() {
  // A whole metre value and one that is not: a formatter that rounds the second
  // into agreement with the first is a formatter that prints a length the
  // building does not have.
  for (final metres in [12.0, 12.345, 0.45, 1.0]) {
    test('${metres} m reads the same on the screen and on the sheet', () {
      final screen = lengthText(metres);

      final doc = DxfDocument()
        ..dimension(
          a: const DxfPoint(0, 0),
          b: DxfPoint(metres * 1000, 0),
          axis: DxfDimAxis.x,
          lineAtMm: -300,
          layer: 'DIMENSIONS',
        );
      final printed = _texts(doc.toDxf());

      expect(
        printed,
        contains(screen),
        reason: 'the DXF dimension prints "$printed", the screen "$screen"',
      );
      expect(screen, dimTextOfMetres(metres));
      // The drawing's unit is stated once, so the number carries none.
      expect(screen, isNot(contains('m')));
    });
  }

  test('the PDF dimension labels are the same function, not a second copy', () {
    // The PDF is a rendered page, and its dimension text is a private helper
    // argument; the guard is that it asks this file for the number instead of
    // formatting one of its own.
    final src = File('lib/report/column_drawing_pdf.dart').readAsStringSync();
    expect(src, contains('dimText('));
    expect(
      RegExp(r'bMm\.toStringAsFixed|hMm\.toStringAsFixed').hasMatch(src),
      isFalse,
      reason: 'a second spelling of the section size is a second number',
    );
    expect(dimText(500), '500');
    expect(dimText(499.96), '500');
    expect(dimText(499.4), '499.4');
  });
}
