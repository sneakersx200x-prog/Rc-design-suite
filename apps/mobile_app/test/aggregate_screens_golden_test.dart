// The aggregate screen as the user sees it: the picker open, a choice made, and
// the clear spacing in both states.
//
// These are goldens, so they record the real screen through the app's own root
// (appFrame), not a harness. They are tagged `golden` and the suite runs with
// --exclude-tags golden; to record or refresh them:
//
//   flutter test --update-goldens test/aggregate_screens_golden_test.dart
//
// A golden that has never been recorded fails until that command is run once,
// which is the point: the pictures come from the screen, not from a drawing.
@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'dart:convert';

import 'package:astruct/aggregate_screen.dart';
import 'package:astruct/geotech_screen.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

Future<void> _loadManrope() async {
  final file = File('assets/fonts/Manrope.ttf');
  if (!file.existsSync()) return;
  final loader = FontLoader('Manrope');
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

Future<void> _openProject() async {
  final tmp = await Directory.systemTemp.createTemp('aggregate-golden');
  AppState.instance.store.dispose();
  AppState.instance.store = ProjectStore(root: tmp);
  AppState.instance.project = await AppState.instance.store.create('aggregate');
}

/// Writes the aggregate inputs the screen reads, so a case is set up without
/// reaching into the widgets.
void _setAggregate({
  required double sizeMm,
  required double clearMm,
  required double barMm,
  String market = 'crushedStone',
  String kind = 'carbonate',
}) {
  final a = AppState.instance;
  a.touch('aggregate', 'nominalMaxMm', sizeMm);
  a.touch('aggregate', 'clearSpacing', clearMm);
  a.touch('aggregate', 'largestBar', barMm);
  a.touch('aggregate', 'market', market);
  a.touch('aggregate', 'kind', kind);
  a.touch('aggregate', 'member', 'beam');
  a.touch('aggregate', 'sizeConfirmed', 'true');
  a.touch('aggregate', 'kindConfirmed', 'true');
  a.flush();
}

void main() {
  setUpAll(_loadManrope);
  setUp(_openProject);

  testWidgets('the picker, open', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    _setAggregate(sizeMm: 20, clearMm: 30, barMm: 16);
    await tester.pumpWidget(appFrame(const AggregateScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('open-iso-picker')));
    await tester.pumpAndSettle();

    // The picture is there, and it is the drawing, not a placeholder.
    expect(find.text('الركام — الشكل والمقاس'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/aggregate-1-picker-open.png'),
    );
  });

  testWidgets('a choice made: 30 mm gravel', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    _setAggregate(sizeMm: 20, clearMm: 30, barMm: 16);
    await tester.pumpWidget(appFrame(const AggregateScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('open-iso-picker')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('iso-size')), '30');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('iso-market-gravel')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('iso-commit')));
    await tester.pumpAndSettle();

    // The choice reached the project, not just the sheet.
    expect(AppState.instance.number('aggregate', 'nominalMaxMm', 0), 30);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/aggregate-2-chosen-30-gravel.png'),
    );
  });

  testWidgets('clear spacing passes at 20 mm', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1400));
    _setAggregate(sizeMm: 20, clearMm: 30, barMm: 16);
    await tester.pumpWidget(appFrame(const AggregateScreen()));
    await tester.pumpAndSettle();

    expect(find.textContaining('مطابق'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/aggregate-3-spacing-pass.png'),
    );
  });

  testWidgets('clear spacing fails at 30 mm', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1400));
    _setAggregate(sizeMm: 30, clearMm: 30, barMm: 16);
    await tester.pumpWidget(appFrame(const AggregateScreen()));
    await tester.pumpAndSettle();

    expect(find.textContaining('مرفوض'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/aggregate-4-spacing-fail.png'),
    );
  });

  testWidgets('the pile count and length from a total load', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1600));
    // A borehole and a load, written the way the screen writes them.
    AppState.instance.touch(
      'geotech',
      'state',
      jsonEncode({
        'holes': [
          {
            'id': 'BH-1',
            'x': 0,
            'y': 0,
            'gwt': 4,
            'groundLevel': 12.5,
            'layers': [
              {'from': 0, 'to': 1.5, 'kind': 6, 'spt': 3},
              {
                'from': 1.5,
                'to': 6,
                'kind': 3,
                'spt': 6,
                'cu': 75,
                'gamma': 18,
              },
              {
                'from': 6,
                'to': 20,
                'kind': 1,
                'spt': 22,
                'phi': 32,
                'gamma': 19,
              },
            ],
          },
        ],
        'founding': 2,
        'qAll': 0,
        'load': 0,
        'plan': 0,
        'spacing': 0,
        'columns': 0,
        'pileType': 0,
        'pileDiameterMm': 600,
        'pileLengthM': 15,
        'pileAlpha': 0,
        'pileK': 0,
        'pileFs': 2.5,
        'pileNq': 30,
        'pileQbCap': 0,
        'pileTouched': true,
        'pileTotalLoad': 4000,
      }),
    );
    AppState.instance.flush();
    await tester.pumpWidget(appFrame(const GeotechScreen()));
    await tester.pumpAndSettle();

    expect(find.textContaining('من الحمل للعدد والطول'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/aggregate-5-pile-count.png'),
    );
  });
}
