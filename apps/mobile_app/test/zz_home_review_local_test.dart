import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/climate_project.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/design/module_state.dart';
import 'package:astruct/project_store.dart';
import 'app_frame.dart';

const stage = String.fromEnvironment('SHOT_STAGE');
void main() {
  for (final brightness in Brightness.values) {
    testWidgets('home project and cards ${brightness.name}', (t) async {
      t.view.physicalSize = const Size(360, 840);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final p = Project(name: 'فيلا المعادي', modified: DateTime(2026, 12, 25), modules: {
        'model': {'xSpans': [4.0, 6.0, 2.75], 'ySpans': [4.0, 6.0], 'floors': 3},
        kClimateModule: {kClimateInputKey: encodeClimateInput(const ClimateInput(governorate: 'القاهرة'))},
      });
      AppState.instance.project = p;
      addTearDown(() => AppState.instance.project = null);
      await t.runAsync(loadModuleStates);
      final key = GlobalKey();
      await t.pumpWidget(RepaintBoundary(key: key, child: appFrame(const HomePremium(), brightness: brightness, language: 'ar')));
      await t.pump(const Duration(milliseconds: 650));
      Future<void> shot(String label) async {
        await t.runAsync(() async {
          final r = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await r.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('/downloads/shell/$stage-home-${brightness.name}-$label.png').writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      await shot('top');
      final input = find.byKey(const ValueKey('home-group-inputs'));
      final scroll = find.byType(Scrollable).first;
      await t.scrollUntilVisible(input, 165, scrollable: scroll, maxScrolls: 22);
      await Scrollable.ensureVisible(t.element(input), alignment: 0.10);
      await t.pump(const Duration(milliseconds: 500));
      await shot('inputs');
      final tool = find.byKey(const ValueKey('home-group-tools'));
      await t.scrollUntilVisible(tool, 165, scrollable: scroll, maxScrolls: 22);
      await Scrollable.ensureVisible(t.element(tool), alignment: 0.09);
      await t.pump(const Duration(milliseconds: 500));
      await shot('tools');
      if (stage == 'after' && brightness == Brightness.dark) {
        t.state<ScrollableState>(scroll).position.jumpTo(0);
        await t.pump(const Duration(milliseconds: 450));
        await t.tap(find.byKey(const ValueKey('home-open-project')));
        await t.pumpAndSettle();
        expect(find.byType(BuildingScreen), findsOneWidget);
        await shot('3d');
      }
    });
  }
}
