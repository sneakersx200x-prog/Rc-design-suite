// The rule a section is held to: the number in the call is the number of bars
// the section draws.
//
// A section that prints 7T12 and draws four dots is worse than one that prints
// nothing: the reader counts the dots, finds four, and trusts the call. These
// tests read the same geometry the painter draws from, so a layer that loses its
// dots, or a call that stops matching them, fails here rather than on a sheet.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/painters.dart';

void main() {
  const sheet = Size(340, 200);

  test('the beam call names the bars the section draws', () {
    for (final (n, d) in [(1, 20.0), (3, 16.0), (7, 12.0), (12, 10.0)]) {
      final g = beamSectionGeometry(sheet, bottom: BarLayer(count: n, diaMm: d));
      expect(
        g.bottomDots.length,
        n,
        reason: '${g.bottom.call} must draw $n dots, drew ${g.bottomDots.length}',
      );
      expect(g.bottom.call, '${n}T${d.toStringAsFixed(0)}');
    }
  });

  test('a beam layer the design has not given is a dash and no dots', () {
    final g = beamSectionGeometry(sheet);
    expect(g.dots, isEmpty);
    expect(g.bottom.call, '—');
    expect(g.top.call, '—');
  });

  test('the column call names the bars the cage draws', () {
    for (final (nb, nh) in [(2, 2), (3, 3), (4, 5), (2, 6)]) {
      final g = columnSectionGeometry(
        sheet,
        barsPerFaceB: nb,
        barsPerFaceH: nh,
        barDiaMm: 16,
      );
      final called = int.parse(g.call.split('T').first);
      expect(
        g.dots.length,
        called,
        reason: '$nb x $nh per face: the call says $called, the cage draws '
            '${g.dots.length}',
      );
    }
  });

  test('a column with no cage is a dash and no dots', () {
    final g = columnSectionGeometry(sheet);
    expect(g.dots, isEmpty);
    expect(g.call, '—');
  });

  test('the link call names the link, and a missing link is a dash', () {
    expect(
      const BeamSectionPainter(linkDiaMm: 10, linkSpacingMm: 150).linkCall,
      'T10@150',
    );
    expect(const BeamSectionPainter(linkDiaMm: 10).linkCall, 'T10');
    expect(const BeamSectionPainter().linkCall, '—');
    expect(
      const ColumnSectionPainter(linkDiaMm: 8, linkSpacingMm: 200).linkCall,
      'T8@200',
    );
    expect(const ColumnSectionPainter().linkCall, '—');
  });
}
