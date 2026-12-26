@Tags(['golden'])
library;

// The levels screen as it is drawn at 360 dp: the benchmark field, the readings
// and the section at its foot, all from one survey he entered.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/levels_screen.dart';

import 'app_frame.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

Directory _shots() => Directory('${Directory.current.path}/test/goldens');

void _filled() {
  AppState.instance.project = null;
  final p = AppState.instance.startProjectIfNone('levels shot');
  void set(String k, Object v) => p.setValue('levels', k, v);
  set('bmLabel', 'BM1');
  set('bmLevel', 12.5);
  set('backsight', 1.234);
  set('nglReading', 1.9);
  set('fflReading', 0.4);
  set('foundingDepth', 1.8);
  set('slopeX', 0.0);
  set('slopeY', 0.0);
  AppState.instance.valueRevision.value++;
}

void main() {
  setUp(_loadFonts);

  Future<void> shoot(WidgetTester t, String name, {double scroll = 0}) async {
    t.view.physicalSize = const Size(1080, 2232);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(appFrame(const LevelsScreen(), language: 'ar'));
    await t.pumpAndSettle();
    if (scroll > 0) {
      await t.drag(find.byType(Scrollable).first, Offset(0, -scroll));
      await t.pumpAndSettle();
    }
    await expectLater(
      find.byType(LevelsScreen),
      matchesGoldenFile('${_shots().path}/$name.png'),
    );
    await t.pump(const Duration(seconds: 2));
  }

  testWidgets('the survey, filled', (t) async {
    _filled();
    await shoot(t, 'levels_filled_top');
  });

  testWidgets('the schedule and the section', (t) async {
    _filled();
    await shoot(t, 'levels_filled_section', scroll: 1200);
  });
}
