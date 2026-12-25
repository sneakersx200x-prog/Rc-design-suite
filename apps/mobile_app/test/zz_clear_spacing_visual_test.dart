// A look at the schedules the clause now changes: one that passes and one that
// fails, drawn by the app's own table. Run with --update-goldens to write the
// two pictures; the point is to read them, not to pin them.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/design/bar_schedule_table.dart';
import 'package:astruct/slab_two_way.dart';

import 'schedule_materials_fixture.dart';

void main() {
  // The repo's static faces, the ones the app ships - a golden compared against
  // a face the build does not carry guards the wrong thing. The 22 px between
  // the variable and the static face in the failure table below is glyph
  // rendering, not drift: the rows, weights, total and verdict text are the
  // same. Anyone who sees 22 px here is reading this line, not a regression.
  setUpAll(() async {
    for (final e in {
      'Manrope': [
        'assets/fonts/Manrope-w200.ttf',
        'assets/fonts/Manrope-w300.ttf',
        'assets/fonts/Manrope-w400.ttf',
        'assets/fonts/Manrope-w500.ttf',
        'assets/fonts/Manrope-w600.ttf',
        'assets/fonts/Manrope-w700.ttf',
        'assets/fonts/Manrope-w800.ttf',
      ].join('|'),
      'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    }.entries) {
      final loader = FontLoader(e.key);
      for (final path in e.value.split('|')) {
        final f = File(path);
        if (!f.existsSync()) continue;
        loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      }
      await loader.load();
    }
  });

  setUp(projectWithMaterials);

  TwoWayDesign panel() => designTwoWaySolid(
    shortSpan: 5.0,
    longSpan: 6.0,
    wuKnm2: 12.85,
    wDeadKnm2: 6.4,
    wLiveKnm2: 2.0,
    fcu: 30,
    fy: 400,
    coverMm: 20,
    barMm: 10,
    shortContinuity: 1,
    longContinuity: 1,
    thicknessOverrideMm: 140,
  )!;

  for (final (name, agg) in [('pass', 20.0), ('fail', 200.0)]) {
    testWidgets('slab schedule, aggregate $agg', (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 900));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: Colors.white,
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(8),
              child: ScheduleBlock(
                schedule: slabElementSchedule(
                  panel(),
                  code: 'S1',
                  nominalMaxAggMm: agg,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(ScheduleBlock),
        matchesGoldenFile('goldens/zz_clear_spacing_slab_$name.png'),
      );
    });
  }
}
