@Tags(['golden'])
library;

// The tools section, recorded as it is drawn: the page itself in both themes
// and in Arabic, and four of its entries opened. The pictures are the evidence,
// so they are taken from the screens and not from a description of them.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/analysis_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/charts_screen.dart';
import 'package:astruct/influence/influence_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/punching_screen.dart';
import 'package:astruct/tools_screen.dart';
import 'package:astruct/wind_screen.dart';

import 'app_frame.dart';

Directory _shots() {
  final dir = Directory('${Directory.current.path}/test/goldens');
  return dir.existsSync()
      ? dir
      : Directory.systemTemp.createTempSync('tools-shots');
}

Future<void> _shoot(
  WidgetTester tester,
  Finder what,
  String name, {
  double height = 1960,
  Brightness brightness = Brightness.dark,
}) async {
  tester.view.physicalSize = Size(1080, height * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpAndSettle();
  await expectLater(what, matchesGoldenFile('${_shots().path}/$name.png'));
  // The screens debounce their saves; the timer has to run out before the test
  // ends or the binding reports a pending timer instead of a picture.
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  setUp(() async {
    final tmp = await Directory.systemTemp.createTemp('tools-shot');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = await AppState.instance.store.create('tools');
    enterSurvey();
    enterCover();
    enterLoads();
  });

  testWidgets('the section, on navy', (tester) async {
    await tester.pumpWidget(appFrame(const ToolsScreen()));
    await _shoot(tester, find.byType(ToolsScreen), 'tools_dark');
  });

  testWidgets('the section, on paper', (tester) async {
    await tester.pumpWidget(
      appFrame(const ToolsScreen(), brightness: Brightness.light),
    );
    await _shoot(
      tester,
      find.byType(ToolsScreen),
      'tools_light',
      brightness: Brightness.light,
    );
  });

  testWidgets('the section, in Arabic', (tester) async {
    AppState.instance.setLanguage('ar');
    await tester.pumpWidget(appFrame(const ToolsScreen()));
    await _shoot(tester, find.byType(ToolsScreen), 'tools_ar');
    AppState.instance.setLanguage('en');
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('entry: analysis', (tester) async {
    await tester.pumpWidget(appFrame(const AnalysisScreen()));
    await _shoot(tester, find.byType(AnalysisScreen), 'tools_analysis');
  });

  testWidgets('entry: influence lines', (tester) async {
    await tester.pumpWidget(appFrame(const InfluenceScreen()));
    await _shoot(tester, find.byType(InfluenceScreen), 'tools_influence');
  });

  testWidgets('entry: wind', (tester) async {
    await tester.pumpWidget(appFrame(const WindScreen()));
    await _shoot(tester, find.byType(WindScreen), 'tools_wind');
  });

  testWidgets('entry: punching', (tester) async {
    await tester.pumpWidget(appFrame(const PunchingScreen()));
    await _shoot(tester, find.byType(PunchingScreen), 'tools_punching');
  });

  testWidgets('entry: charts', (tester) async {
    await tester.pumpWidget(appFrame(const ChartsScreen()));
    await _shoot(tester, find.byType(ChartsScreen), 'tools_charts');
  });
}
