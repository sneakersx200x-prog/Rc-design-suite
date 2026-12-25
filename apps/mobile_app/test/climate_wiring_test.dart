// The place page answers the place, and the seismic page that designs with it
// opens on the answer instead of asking the same question again.
//
// The governorate is stored once, by the place page. This test proves the
// reader: the seismic page opens on the place table (8-2-b) names for it. The
// wind page takes the site the same way (soleWindSite in its initState), and its
// render is recorded by zz_climate_place_shot_test.dart instead of asserted
// here, because this harness's viewport overflows the wind sheet's rows.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/climate_project.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/seismic_screen.dart';

import 'app_frame.dart';

void main() {
  testWidgets('the seismic page opens on the governorate\'s place', (
    tester,
  ) async {
    final project = Project(name: 'render');
    project.modules['climate'] = {
      kClimateInputKey: encodeClimateInput(
        const ClimateInput(governorate: 'القاهرة'),
      ),
    };
    AppState.instance.project = project;

    tester.view.physicalSize = const Size(360, 4000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(appFrame(const SeismicScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('القاهرة'), findsWidgets);
  });
}
