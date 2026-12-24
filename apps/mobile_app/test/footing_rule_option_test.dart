import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/footing_engine.dart';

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
  test('the default is his sheet, and F1 comes out at 714', () {
    final sheet = sampleFootings();
    final f1 = sheet.results.first;
    expect(f1.code, 'F1');
    expect(f1.thicknessMm, 714);
    expect(sheet.config.coverMm, 50);
    expect(sheet.config.correctedCover, isFalse);
  });

  test('the corrected rule comes out at 681 on the same footing', () {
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
    expect(f1.thicknessMm, 681);
    // Class 2 at f_cu 30 is 25 mm, and it is the table that governs there.
    expect(corrected.config.coverMm, 25);
  });

  test('the difference is exactly the cover and half a bar', () {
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
    expect(sheet.thicknessMm - corrected.thicknessMm, expected);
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
