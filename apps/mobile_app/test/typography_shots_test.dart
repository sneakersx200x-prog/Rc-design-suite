// The Arabic type, as pictures, at a real phone size.
//
// Two screens that carry the app's own Arabic beside its numbers: the modules
// page (cards, names, one-line descriptions) and the results board (section
// labels, values, units). Written to /downloads/typo/<tag>/ so a before and an
// after can be put side by side.
//   TYPO_TAG=before flutter test test/typography_shots_test.dart
@Tags(['golden'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/design/dashboard_screen.dart';
import 'package:astruct/design/modules_page.dart';
import 'package:astruct/materials/project_materials.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

void main() {
  final tag = Platform.environment['TYPO_TAG'] ?? 'shot';

  Future<void> pump(WidgetTester t, Widget home, {Brightness brightness = Brightness.dark}) async {
    t.view.physicalSize = const Size(1080, 2700);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      RepaintBoundary(key: const ValueKey('page'), child: appFrame(home, language: 'ar', brightness: brightness)),
    );
    await t.pumpAndSettle();
  }

  Future<void> shot(WidgetTester t, String name) async {
    final boundary = t.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('page')),
    );
    final image = await boundary.toImage(pixelRatio: 3.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('/downloads/typo/$tag')..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  }

  Widget dashboard() => DashboardScreen(
    concreteM3: 41.2,
    steelKg: 3860,
    formworkM2: 210,
    footings: 12,
    checks: [],
    materials: projectMaterialsFor(
      project: null,
      rcConcreteM3: 289.5,
      pileCapM3: 62.7,
      perimeterM: 54,
      planAreaM2: 180,
      floors: 5,
      beamSoffitAreaM2: 432.2,
    ),
    plan: PlanDoc.empty,
    projectLabel: 'Riverside',
    floors: 4,
    widthM: 12.4,
    depthM: 9.1,
    steelByElement: {},
    concreteByElement: {},
  );

  setUp(() {
    // A project, so the page draws its cards and not the empty state.
    AppState.instance.project = Project(
      name: 'Riverside',
      modules: {
        'app': {'language': 'ar'},
        'layout': {'floors': 5, 'thickness': 140.0},
      },
    );
  });

  testWidgets('modules page dark', (t) async {
    await pump(t, const ModulesPage(), brightness: Brightness.dark);
    await shot(t, 'modules-dark');
  });

  testWidgets('modules page light', (t) async {
    await pump(t, const ModulesPage(), brightness: Brightness.light);
    await shot(t, 'modules-light');
  });


}
