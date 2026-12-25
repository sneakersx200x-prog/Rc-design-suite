@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/force_line_screen.dart';
import 'package:astruct/tools_screen.dart';
import 'package:astruct/influence/influence_screen.dart';

import 'app_frame.dart';

Future<void> shoot(
  WidgetTester t,
  String name, {
  Brightness brightness = Brightness.dark,
  double height = 3400,
}) async {
  t.view.physicalSize = Size(1080, height * 3);
  t.view.devicePixelRatio = 3.0;
  addTearDown(t.view.reset);
  await t.pump(const Duration(seconds: 1));
  await expectLater(
    find.byType(Scaffold).first,
    matchesGoldenFile('goldens/$name.png'),
  );
  await t.pump(const Duration(seconds: 2));
}

void main() {
  testWidgets('beam with the support strip, dark', (t) async {
    await t.pumpWidget(appFrame(const InfluenceScreen()));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('three spans').first);
    await t.pump(const Duration(seconds: 1));
    await shoot(t, 'zz_beam_dark');
  });

  testWidgets('beam with the support strip, light', (t) async {
    await t.pumpWidget(
      appFrame(const InfluenceScreen(), brightness: Brightness.light),
    );
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('three spans').first);
    await t.pump(const Duration(seconds: 1));
    await shoot(t, 'zz_beam_light', brightness: Brightness.light);
  });

  testWidgets('beam with the support strip, Arabic', (t) async {
    AppState.instance.setLanguage('ar');
    await t.pumpWidget(appFrame(const InfluenceScreen()));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('٣ بحور').first);
    await t.pump(const Duration(seconds: 1));
    await shoot(t, 'zz_beam_ar', height: 5200);
    AppState.instance.setLanguage('en');
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('the trolley card', (t) async {
    await t.pumpWidget(appFrame(const InfluenceScreen()));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('three spans').first);
    await t.pump(const Duration(seconds: 1));
    for (var i = 0; i < 8; i++) {
      await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await t.pump(const Duration(milliseconds: 200));
    }
    await t.pump(const Duration(seconds: 1));
    await shoot(t, 'zz_trolley', height: 2400);
  });

  testWidgets('the frame tab, Arabic', (t) async {
    AppState.instance.setLanguage('ar');
    await t.pumpWidget(appFrame(const InfluenceScreen()));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('إطار').first);
    await t.pump(const Duration(seconds: 2));
    await shoot(t, 'zz_frame_ar', height: 2600);
    AppState.instance.setLanguage('en');
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('the frame tab, English', (t) async {
    await t.pumpWidget(appFrame(const InfluenceScreen()));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('frame').first);
    await t.pump(const Duration(seconds: 2));
    await shoot(t, 'zz_frame_en', height: 2600);
  });

  testWidgets('the force screen header', (t) async {
    await t.pumpWidget(appFrame(const ForceLineScreen()));
    await t.pump(const Duration(seconds: 2));
    await shoot(t, 'zz_force_header', height: 2400);
  });

  testWidgets('the tools section with the frame door', (t) async {
    await t.pumpWidget(appFrame(const ToolsScreen()));
    await t.pump(const Duration(seconds: 1));
    await shoot(t, 'zz_tools_frame_door', height: 2000);
  });
}
