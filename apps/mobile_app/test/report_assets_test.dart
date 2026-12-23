// The report draws with two faces it must be able to read on the phone. It used
// to read them as files on disk, which worked in a test run and threw
// PathNotFoundException inside the APK, so the PDF button never made a file.
// This test asks for them the way the phone does: through the asset bundle.

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/report_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'both faces are in the app bundle, not only on the developer machine',
    () async {
      for (final asset in [ReportFonts.latinAsset, ReportFonts.arabicAsset]) {
        final data = await rootBundle.load(asset);
        expect(
          data.lengthInBytes,
          greaterThan(10000),
          reason: '$asset is a real face, not a stub',
        );
      }
    },
  );

  test('the writer loads them once and hands out the same bytes', () async {
    final a = await ReportFonts.load();
    final b = await ReportFonts.load();
    expect(identical(a, b), isTrue);
    expect(a.latinBytes.lengthInBytes, greaterThan(10000));
  });
}
