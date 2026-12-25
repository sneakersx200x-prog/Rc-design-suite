import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/loads_engine.dart';
import 'package:astruct/punching_engine.dart';
import 'package:astruct/report/report_fonts.dart';
import 'package:astruct/report/set_from_model.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';

import 'wall_fixture.dart';

// The same floor, made twice: once for a reader of English and once for a reader
// of Arabic. Both are written to /tmp so the pages can be read back and looked
// at; the checks on what leaked are the next test, not this one.
void main() {
  // One shared footing project: a value left behind is a footing
  // the next test did not enter.
  setUp(() {
    FootingsProject.resetShared();
  });

  TestWidgetsFlutterBinding.ensureInitialized();

  test('the set is made in both languages', () async {
    ReportFonts.preload(
      ByteData.sublistView(
        File('assets/fonts/Manrope-w400.ttf').readAsBytesSync(),
      ),
      ByteData.sublistView(
        File('assets/fonts/NotoSansArabic-Regular.ttf').readAsBytesSync(),
      ),
      ByteData.sublistView(
        File('assets/fonts/Manrope-w700.ttf').readAsBytesSync(),
      ),
    );
    final model = BuildingModel();
    const punch = PunchInput(
      columnType: 1,
      aMm: 300,
      bMm: 500,
      dMm: 200,
      qupKn: 400,
      qKn: 300,
      momentKnm: 50,
    );
    FootingsProject.shared
      ..setMaterials(fcu: 30, fy: 400)
      ..setServiceRatio(
        const ServiceRatio(
          ratio: 1.44496908375492,
          raw: 1.44496908375492,
          capped: false,
        ),
      )
      ..setAllowableBearing(250)
      ..setFoundingDepth(1.5);
    final out = Directory('/tmp/report-language')..createSync(recursive: true);
    for (final lang in ['en', 'ar']) {
      final set = setForModel(
        model,
        lang: lang,
        projectName: 'Test project',
        revision: 'A',
        date: DateTime(2026, 12, 24),
        isDemo: true,
        walls: designWalls(demoWalls, demoWallConfig),
        schedule: scheduleForModel(model),
        punching: punch.design(const PunchConfig(fcu: 30))!,
        slab: const SlabSettings(fcu: 30, fy: 400, cover: 20, barDiameter: 10),
      );
      final bytes = await set.build();
      File('${out.path}/set_$lang.pdf').writeAsBytesSync(bytes);
      expect(bytes.length, greaterThan(1000));
    }
  });
}
