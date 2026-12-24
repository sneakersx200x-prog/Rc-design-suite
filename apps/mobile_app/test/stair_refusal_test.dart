import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/report/stair_pdf.dart';
import 'package:astruct/stair_space.dart';
import 'package:astruct/report/doc_l10n.dart';

StairSpaceResult spaceOf(StairSpaceInput i) => StairSpaceSolver.solve(i);

void main() {
  test('a stair the space refused is refused, not a crash', () {
    // The building's own storey height with the default opening: the parent's
    // case. Whatever the solver says about it, detailing it must answer.
    final space = spaceOf(
      const StairSpaceInput(floorHeightMm: 3100, openingLengthMm: 3600),
    );
    final d = StairDetailer.detail(
      spaceInput: const StairSpaceInput(
        floorHeightMm: 3100,
        openingLengthMm: 3600,
      ),
      base: const StairInput(fy: 400, fcu: 25, coverMm: 20),
      space: space,
    );
    // ignore: avoid_print
    print('fits=${space.fits} verdict=${space.verdict}');
    if (!space.fits) {
      expect(d.refused, isTrue);
      expect(d.marks, isEmpty);
      expect(d.flights, isEmpty);
      expect(d.refusal, contains('refused'));
      // The refusal names the number the opening has to reach.
      expect(space.verdict, contains('3.9'));
    } else {
      expect(d.refused, isFalse);
      expect(d.marks, isNotEmpty);
    }
  });

  test('every refused space answers instead of throwing', () {
    for (final height in [2400.0, 3100.0, 4000.0, 5200.0]) {
      for (final opening in [2400.0, 3000.0, 3600.0, 4800.0]) {
        final i = StairSpaceInput(
          floorHeightMm: height,
          openingLengthMm: opening,
        );
        final space = spaceOf(i);
        final d = StairDetailer.detail(
          spaceInput: i,
          base: const StairInput(fy: 400, fcu: 25, coverMm: 20),
          space: space,
        );
        expect(
          d.refused,
          !space.fits,
          reason: 'height $height opening $opening',
        );
        if (d.refused) expect(d.marks, isEmpty);
      }
    }
  });

  test('the engine prints its own Arabic, not the screen around it', () {
    // The sheet is built from the engine's words, so a translation wrapped
    // around the screen would leave the paper in English. The engine has to
    // speak Arabic itself.
    AppState.instance.project = Project(
      name: 'ar',
      modules: {
        'app': {'language': 'ar'},
      },
    );
    const i = StairSpaceInput(floorHeightMm: 3100, openingLengthMm: 3600);
    final space = spaceOf(i);
    final d = StairDetailer.detail(
      spaceInput: i,
      base: const StairInput(fy: 400, fcu: 25, coverMm: 20),
      space: space,
    );
    // ignore: avoid_print
    print('ar verdict=${space.verdict}');
    // ignore: avoid_print
    print('ar refusal=${d.refusal}');
    expect(space.verdict, contains('مش بيدخل'));
    expect(space.refusals.first.message, contains('الفتحة بتدي'));
    expect(d.refusal, contains('مش مفصّل'));
    AppState.instance.project = null;
  });

  // The sheet, not the design. A refused detail has no flights, and the builder
  // used to draw from it and kill the isolate: no exception, no message, the
  // run gone. It answers with the design's own sentence now, and this test
  // completing is itself the evidence that the isolate survived.
  test('a refused stair is a refused sheet, not a dead isolate', () async {
    const input = StairSpaceInput(
      openingLengthMm: 3000,
      openingWidthMm: 2000,
      floorHeightMm: 7000,
    );
    final space = spaceOf(input);
    final d = StairDetailer.detail(
      spaceInput: input,
      base: const StairInput(fy: 400, fcu: 25, coverMm: 20),
      space: space,
    );
    expect(d.refused, isTrue, reason: 'this opening is the refused case');
    expect(d.flights, isEmpty);

    Object? thrown;
    try {
      await StairPdfReport(
        lang: DocLang.english,
        detail: d,
        projectName: 'Test',
        date: DateTime(2026, 12, 24),
      ).build();
    } catch (e) {
      thrown = e;
    }
    expect(thrown, isA<StairSheetRefused>());
    // The words are the design's, not a second sentence invented here.
    expect('$thrown', d.refusal);
    expect('$thrown', contains('Does not fit'));
  });
}
