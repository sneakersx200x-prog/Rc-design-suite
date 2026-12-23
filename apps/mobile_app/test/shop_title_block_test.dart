import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/dxf/column_dxf.dart' show DxfLayers, addElementLayers;
import 'package:astruct/dxf/dxf_document.dart';
import 'package:astruct/dxf/shop_sheet.dart';

// One title block for the whole set: the same function draws it on every sheet,
// so a sheet from another module can be made to match by calling it.
void main() {
  test('the title block carries the five things a sheet has to say', () {
    final doc = DxfDocument(title: 't');
    addElementLayers(doc);
    drawTitleBlock(
      doc,
      x: 0,
      y: 0,
      width: 10000,
      height: 4000,
      projectName: 'Test project',
      number: 'S-09',
      title: 'STAIR DETAILS',
      scale: 100,
      revision: 'B',
      date: DateTime(2026, 12, 23),
    );
    final text = doc.toDxf();
    expect(text, contains('Test project'));
    expect(text, contains('S-09   STAIR DETAILS'));
    expect(text, contains('SCALE 1:100'));
    expect(text, contains('Rev B'));
    expect(text, contains('2026-12-23'));
    expect(text, contains('ECP 203-2025'));
    // And the box itself, at the sheet's own scale.
    expect(text, contains('LWPOLYLINE'));
    expect(DxfLayers.title, 'TITLE');
  });
}
