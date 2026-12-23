import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/dxf/dxf_document.dart';
import 'package:astruct/report/arabic_shape.dart';

// What an Arabic word does when it is written into a DXF. This test does not
// assert that it looks right, because that is the question, not the answer: it
// writes the three ways a word can be put in a file, so the result can be
// opened and looked at.
void main() {
  test('the three ways of writing Arabic into a DXF', () {
    const word = 'عمود C1';
    final doc = DxfDocument(title: 'Arabic test');
    doc.layer('TEXT', 2);
    doc.layer('DIMS', 4);
    doc.rect(0, -1200, 3000, 1400, layer: 'DIMS');
    doc.text('1: $word', x: 100, y: 1000, heightMm: 180, layer: 'TEXT');
    doc.text(
      '2: ${shapeArabic(word)}',
      x: 100,
      y: 600,
      heightMm: 180,
      layer: 'TEXT',
    );
    doc.text(
      '3: ${word.runes.map((r) => '\\U+${r.toRadixString(16).padLeft(4, '0').toUpperCase()}').join()}',
      x: 100,
      y: 200,
      heightMm: 180,
      layer: 'TEXT',
    );
    doc.text('4: COLUMN C1', x: 100, y: -200, heightMm: 180, layer: 'TEXT');
    doc.text('5: 450 x 450 mm', x: 100, y: -600, heightMm: 180, layer: 'TEXT');

    final out = Directory('/tmp/astruct-dxf');
    if (!out.existsSync()) out.createSync(recursive: true);
    File('${out.path}/arabic-test.dxf').writeAsStringSync(doc.toDxf());
    expect(doc.toDxf().contains('عمود'), isTrue);
  });
}
