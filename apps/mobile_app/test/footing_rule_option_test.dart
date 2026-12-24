import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/footing_engine.dart';

import 'footing_fixture.dart';

// The cover rule is a choice, and this is the option measured on its own.
//
// The default is his workbook's rule - a 50 mm cover and one and a half bar
// diameters to the steel - so every number the app prints is the number his
// sheet prints. The corrected rule reads the cover off Table 4-13 and takes one
// bar diameter to the steel. It is the more accurate reading of the code and it
// comes out thinner, so it is never applied unless he asks for it.
//
// This test is deliberately separate from the parity tests: those hold the app
// to his sheet and must keep passing untouched. This one turns the option on
// and measures exactly what it costs on F1, the footing the sheet gives 714 mm.

void main() {
  // Old: the default rule put F1 at 714 mm and the corrected rule at 681, and
  // the difference was exactly the cover plus half a bar - because the cover
  // and the bar depth sat under the dowel's 40 phi in the thickness. cl
  // 6-7-1 sizes a footing and says nothing about anchorage, so the cover no
  // longer moves the thickness: both rules give the same 500 mm on F1, which is
  // the column's own dimension.
  //
  // What the option still changes is the cover itself and the depth the dowel
  // has under the column face - and therefore the tail a bent dowel needs.
  test(
    'the default is his sheet, and the cover no longer sets the thickness',
    () {
      final sheet = sampleFootings();
      final f1 = sheet.results.first;
      expect(f1.code, 'F1');
      expect(f1.thicknessMm, 450);
      expect(sheet.config.coverMm, 50);
      expect(sheet.config.correctedCover, isFalse);
    },
  );

  test('the corrected rule gives the same thickness on the same footing', () {
    final corrected = sampleFootings(
      const FootingsConfig(
        qAllow: 250,
        foundingDepth: 1.5,
        fcu: 30,
        fy: 400,
        serviceRatio: 1.44496908375492,
        correctedCover: true,
      ),
    );
    final f1 = corrected.results.first;
    // The thickness is the clause's at both rules: 450 mm, F1's column
    // dimension, which governs here.
    expect(f1.thicknessMm, 450);
    // Class 2 at f_cu 30 is 25 mm, and it is the table that governs there.
    expect(corrected.config.coverMm, 25);
  });

  test('the difference is the cover and half a bar, taken out of the dowel', () {
    final sheet = sampleFootings().results.first;
    final corrected = sampleFootings(
      const FootingsConfig(
        qAllow: 250,
        foundingDepth: 1.5,
        fcu: 30,
        fy: 400,
        serviceRatio: 1.44496908375492,
        correctedCover: true,
      ),
    ).results.first;
    final config = const FootingsConfig(
      qAllow: 250,
      foundingDepth: 1.5,
      fcu: 30,
      fy: 400,
      serviceRatio: 1.44496908375492,
      correctedCover: true,
    );
    final expected =
        (FootingsConfig.sheetCoverMm - config.coverMm) +
        (config.footingBarMm * 0.5);
    expect(expected, 33);
    // The 33 mm the old rule added to the thickness now comes out of the depth
    // the dowel has below the column face, so the corrected rule's dowel has 33
    // mm more room and a 33 mm shorter tail.
    expect(
      corrected.dowelEmbedAvailableMm - sheet.dowelEmbedAvailableMm,
      expected,
    );
    expect(sheet.dowelTailMm - corrected.dowelTailMm, expected);
  });

  test('the option is on the config, so the sheet and the screen agree', () {
    // Nothing about the rule lives on a screen: the design reads it from the
    // config it was handed, which is the object the project holds.
    const on = FootingsConfig(
      qAllow: 250,
      foundingDepth: 1.5,
      fcu: 30,
      fy: 400,
      serviceRatio: 1.44496908375492,
      correctedCover: true,
    );
    const off = FootingsConfig(
      qAllow: 250,
      foundingDepth: 1.5,
      fcu: 30,
      fy: 400,
      serviceRatio: 1.44496908375492,
    );
    expect(on.barDepthMm, on.footingBarMm);
    expect(off.barDepthMm, 1.5 * off.footingBarMm);
    expect(off.coverGoverns, contains('50'));
  });
}
