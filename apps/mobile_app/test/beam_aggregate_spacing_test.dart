// cl 7-3-3-1 and the beam's bar row.
//
// The beam counted the bars in a row on a flat 25 mm clear between them, and
// the clause has no flat 25 mm: the clear spacing is max(bar diameter, 1.5 x
// the nominal maximum aggregate), which aggregate_engine.spacingRequirement
// already implemented for the aggregate screen. The beam never called it, so
// aggregateSizeMm was a value the workbook had and the beams did not read.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/aggregate_engine.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/project_store.dart';

late Directory tmp;

void main() {
  tearDown(() {
    AppState.instance.store.dispose();
    AppState.instance.project = null;
  });

  test('the clause wants 30 mm clear at a 16 mm bar and a 20 mm aggregate, and '
      'the flat 25 mm was 5 mm short', () {
    final req = spacingRequirement(barDiaMm: 16, nominalMaxAggMm: 20);
    expect(req.byBarMm, 16);
    expect(req.byAggregateMm, 30);
    expect(req.requiredMm, 30);
    expect(req.governing, contains('20'));
  });

  test('the count in a row follows the clause, not 25 mm', () {
    // 184 mm clear: at 30 mm it holds four Ø16 ((4-1)x30 + 4x16 = 154) and not
    // the five the flat 25 mm allowed ((5-1)x25 + 5x16 = 180 would be 4 mm over
    // with the fifth bar in). At a 10 mm aggregate the aggregate stops
    // governing and the bar does: max(16, 15) = 16, and the row holds six.
    expect(barsPerRow(clearMm: 184, diameterMm: 16, nominalMaxAggMm: 20), 4);
    expect(barsPerRow(clearMm: 184, diameterMm: 16, nominalMaxAggMm: 10), 6);
  });

  test('a row with no aggregate entered is refused, not counted on 25 mm', () {
    final row = beamBarLayout(
      nominalMaxAggMm: 0,
      requiredMm2: 515,
      widthMm: 250,
      coverMm: 25,
      sheetMm: const [16],
    );
    expect(row.counted, isFalse);
    expect(row.cannotCount, contains('nominal maximum aggregate size'));
    expect(row.cannotCount, contains('7-3-3-1'));
  });

  test('the project value is what the beam reads, and the demo states 20', () async {
    AppState.instance.project = null;
    expect(nominalMaxAggFromAppState(), 20);

    tmp = await Directory.systemTemp.createTemp('aggregate');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = await AppState.instance.store.create('a');
    // A project that has not entered a size: the beam has nothing to read and
    // the row says so rather than taking the demo's 20.
    expect(nominalMaxAggFromAppState(), isNull);
    AppState.instance.project!.setValue('aggregate', 'nominalMaxMm', 25);
    expect(nominalMaxAggFromAppState(), 25);
  });
}
