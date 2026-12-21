import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/slab_pdf.dart';
import 'package:astruct/slab_engine.dart';
import 'package:astruct/slab_two_way.dart';

// Where the footer is drawn, not whether its words are in the file. A page once
// shipped with his credit line present in the content stream and printed
// outside the page box, and every check that only looked for the string passed
// it. This test reads the drawing operators and asserts the position.

class _Matrix {
  const _Matrix(this.a, this.b, this.c, this.d, this.e, this.f);
  final double a, b, c, d, e, f;
  static const identity = _Matrix(1, 0, 0, 1, 0, 0);

  _Matrix times(_Matrix m) => _Matrix(
        a * m.a + b * m.c,
        a * m.b + b * m.d,
        c * m.a + d * m.c,
        c * m.b + d * m.d,
        e * m.a + f * m.c + m.e,
        e * m.b + f * m.d + m.f,
      );

  (double, double) apply(double x, double y) => (a * x + c * y + e, b * x + d * y + f);
}

/// Every text origin in the page's content stream, in points from the page's
/// bottom-left corner.
List<(double, double)> textOrigins(List<int> pdfBytes) {
  final bytes = Uint8List.fromList(pdfBytes);
  final out = <(double, double)>[];
  final text = StringBuffer();
  var from = 0;
  while (true) {
    final i = _indexOf(bytes, 'stream'.codeUnits, from);
    if (i < 0) break;
    var start = i + 6;
    if (start < bytes.length && bytes[start] == 13) start++;
    if (start < bytes.length && bytes[start] == 10) start++;
    final end = _indexOf(bytes, 'endstream'.codeUnits, start);
    if (end < 0) break;
    try {
      text.write(String.fromCharCodes(ZLibDecoder().convert(bytes.sublist(start, end))));
      text.write(' ');
    } on FormatException {
      // An uncompressed or non-text stream: nothing to read here.
    }
    from = end + 9;
  }
  final tokens = text.toString().split(RegExp(r'\s+'));
  final stack = <_Matrix>[];
  var ctm = _Matrix.identity;
  final nums = <double>[];
  for (final t in tokens) {
    if (t.isEmpty) continue;
    final n = double.tryParse(t);
    if (n != null) {
      nums.add(n);
      continue;
    }
    switch (t) {
      case 'q':
        stack.add(ctm);
      case 'Q':
        if (stack.isNotEmpty) ctm = stack.removeLast();
      case 'cm':
        if (nums.length >= 6) {
          final m = nums.sublist(nums.length - 6);
          ctm = _Matrix(m[0], m[1], m[2], m[3], m[4], m[5]).times(ctm);
        }
      case 'Td':
        if (nums.length >= 2) {
          out.add(ctm.apply(nums[nums.length - 2], nums[nums.length - 1]));
        }
      case 'Tm':
        if (nums.length >= 6) {
          final m = nums.sublist(nums.length - 6);
          final p = ctm.apply(m[4], m[5]);
          out.add(p);
        }
    }
    nums.clear();
  }
  return out;
}

int _indexOf(List<int> hay, List<int> needle, int from) {
  outer:
  for (var i = from; i <= hay.length - needle.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (hay[i + j] != needle[j]) continue outer;
    }
    return i;
  }
  return -1;
}

void main() {
  test('every word is drawn inside the page, and the footer is drawn at the bottom', () async {
    const inputs = SlabInputs(fcu: 30, fy: 400, cover: 20, barDiameter: 10, thickness: 140);
    final d = designTwoWaySolid(
      shortSpan: 5.0,
      longSpan: 6.0,
      wuKnm2: 15.5,
      wDeadKnm2: 9.4,
      wLiveKnm2: 2.0,
      fcu: inputs.fcu,
      fy: inputs.fy,
      coverMm: inputs.cover,
      barMm: inputs.barDiameter,
      shortContinuity: 1,
      longContinuity: 1,
      thicknessOverrideMm: 140,
    );
    final bytes = await SlabPdfReport(
      projectName: 'Default model (demo)',
      revision: 'A',
      date: DateTime(2026, 12, 21),
      inputs: inputs,
      design: d,
    ).build();

    const pageHeight = 841.89;
    const pageWidth = 595.276;
    final origins = textOrigins(bytes);
    expect(origins.length, greaterThan(60), reason: 'the page has text at all');

    final lowest = origins.map((o) => o.$2).reduce((a, b) => a < b ? a : b);
    final highest = origins.map((o) => o.$2).reduce((a, b) => a > b ? a : b);
    // Nothing is drawn below the bottom margin or above the top margin.
    expect(lowest, greaterThanOrEqualTo(SlabPdfReport.bottomMargin - 0.6),
        reason: 'text drawn below the page margin, at y=$lowest');
    expect(highest, lessThanOrEqualTo(pageHeight - 32 + 0.6),
        reason: 'text drawn above the top margin, at y=$highest');

    // And the footer's own lines are inside the page, in the bottom band.
    final footerBand = origins.where((o) => o.$2 <= SlabPdfReport.footerBottomY + 40).toList();
    expect(footerBand.length, greaterThanOrEqualTo(2),
        reason: 'the credit lines must be drawn in the footer band, found ${footerBand.length}');
    for (final o in footerBand) {
      expect(o.$1, greaterThanOrEqualTo(0));
      expect(o.$1, lessThanOrEqualTo(pageWidth));
    }
  });
}
