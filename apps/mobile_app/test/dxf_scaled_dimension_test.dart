import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/dxf/column_dxf.dart' show DxfLayers, addElementLayers;
import 'package:astruct/dxf/dxf_document.dart';

import 'dxf_guard.dart';

// A dimension on a drawing that is placed at another scale must print the
// member's own length, not the length it was drawn at. The bug this holds: a
// beam of 6113 mm on a detail drawn at 1:10 printed "611.3", and a man reading
// the sheet would have built it a tenth of its size.
void main() {
  test('a scaled drawing prints the length it measures, not the drawn one', () {
    final element = DxfDocument(title: 'element');
    addElementLayers(element);
    element.dimension(
      a: const DxfPoint(0, 0),
      b: const DxfPoint(6113, 0),
      axis: DxfDimAxis.x,
      lineAtMm: -400,
      layer: DxfLayers.dims,
    );

    final sheet = DxfDocument(title: 'sheet');
    addElementLayers(sheet);
    sheet.addDrawing(element, dx: 1000, dy: 2000, scale: 0.1);

    // The words on the sheet, read the way a reader reads them: every string
    // the file prints, not the raw bytes (the measurement field itself is the
    // drawn length, and AutoCAD never prints it when the text is set).
    final words = readDxf(sheet.toDxf()).texts.map((t) => t.text).toList();
    expect(words, contains('6113'), reason: 'the member is 6113 mm');
    expect(
      words,
      isNot(contains('611.3')),
      reason: 'the drawn length is not the member',
    );
  });

  test('a dimension that already says what it means keeps its words', () {
    final element = DxfDocument(title: 'element');
    addElementLayers(element);
    element.dimension(
      a: const DxfPoint(0, 0),
      b: const DxfPoint(2500, 0),
      axis: DxfDimAxis.x,
      lineAtMm: -400,
      layer: DxfLayers.dims,
      textOverride: 'TYP 2500',
    );
    final sheet = DxfDocument(title: 'sheet');
    addElementLayers(sheet);
    sheet.addDrawing(element, scale: 0.25);
    expect(sheet.toDxf(), contains('TYP 2500'));
  });
}
