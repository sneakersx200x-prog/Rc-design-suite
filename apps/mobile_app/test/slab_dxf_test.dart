import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/dxf/column_dxf.dart';
import 'package:astruct/dxf/slab_dxf.dart';
import 'package:astruct/slab_two_way.dart';

// The slab DXF against the design: the panel size is the design's spans, the
// thickness is the design's, and every bar call is the one chooseBar() makes
// for that As - the same function the screen and the PDF use.
void main() {
  test('the slab DXF carries the design it was drawn from', () {
    final design = designTwoWaySolid(
      shortSpan: 4.75,
      longSpan: 5.25,
      wuKnm2: 12.5,
      wDeadKnm2: 7.5,
      wLiveKnm2: 2.0,
      fcu: 30,
      fy: 400,
      coverMm: 20,
      barMm: 10,
      shortContinuity: 1,
      longContinuity: 1,
    )!;
    final doc = SlabDxf(
      design: design,
      coverMm: 20,
      panel: 'S1',
      projectName: 'Test project',
      date: DateTime(2026, 12, 23),
    ).build();
    final text = doc.toDxf();

    final out = Directory('/tmp/astruct-dxf');
    if (!out.existsSync()) out.createSync(recursive: true);
    File('${out.path}/slab-S1.dxf').writeAsStringSync(text);

    expect(text.contains(DxfLayers.concrete), isTrue);
    expect(text.contains(r'$INSUNITS'), isTrue);
    expect(text.contains((design.shortSpan * 1000).toStringAsFixed(0)), isTrue);
    expect(text.contains((design.longSpan * 1000).toStringAsFixed(0)), isTrue);
    expect(text.contains(design.thickness.toStringAsFixed(0)), isTrue);
    for (final as in [
      design.asPosShort,
      design.asNegShort,
      design.asPosLong,
      design.asNegLong,
    ]) {
      expect(
        text.contains(chooseBar(as).call),
        isTrue,
        reason: 'bar call for As $as',
      );
    }
  });
}
