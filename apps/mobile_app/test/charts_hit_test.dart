// The controls on the charts room have to be reachable by a thumb.
//
// A button that is in the tree with a live onPressed is not the same as a
// button a finger can hit: at 360x640, at large text, the card can be pushed
// past the viewport and the widget is still built. These pump the room at the
// three text sizes and ask the finder that a finger would use.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/charts_design_iso.dart';
import 'package:astruct/charts_screen.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

import 'schedule_materials_fixture.dart';

Future<void> _loadManrope() async {
  final file = File('assets/fonts/Manrope.ttf');
  if (!file.existsSync()) return;
  final loader = FontLoader('Manrope');
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

void main() {
  setUpAll(_loadManrope);

  setUp(() async {
    // ده بيشتغل inline لأن ساعة الويدجت مش بتشغّل isolate، فالتيست بيغطي
    // الترتيب والتلمّس، مش مسار الـisolate.
    // It runs inline because a widget test's clock does not run an isolate, so
    // this file covers the order of the controls and whether a finger can reach
    // them - not the isolate path. charts_screen_test is the guard for that one.
    chartsDesignInline = true;
    resetChartsDesignCacheForTest();
    final tmp = await Directory.systemTemp.createTemp('charts-hit');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = await AppState.instance.store.create('charts');
    // The seven loads his workbook holds: the chart draws the column the
    // project designs, and a project with no loads designs nothing.
    putHisLoads(AppState.instance.project!);
    // The grades as well as the loads. The column engine refuses a building
    // whose grade is not entered - there is no fallback to the app's own 30/400
    // any more, on purpose - so a project with the loads and no grade draws a
    // refusal card where the curve should be, and every finder below is empty.
    AppState.instance.project!
      ..setValue('slab', 'fcu', 30)
      ..setValue('slab', 'fy', 400);
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('every control is reachable at 360x640, text $scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: ChartsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> reachable(Finder f, String what) async {
        expect(f, findsWidgets, reason: '$what is not in the tree at $scale');
        await tester.ensureVisible(f.first);
        await tester.pumpAndSettle();
        expect(
          f.hitTestable(),
          findsWidgets,
          reason: '$what is built but no finger can reach it at $scale',
        );
      }

      await reachable(find.text('WHAT-IF'), 'the WHAT-IF chip');
      await tester.tap(find.text('WHAT-IF').hitTestable().first);
      await tester.pumpAndSettle();

      await reachable(find.text('−'), 'the minus button');
      await reachable(find.text('+'), 'the plus button');
      await reachable(find.text('Back to the row'), 'the way back');

      // And the diagram still answers a finger at this size.
      final chart = find.byKey(const ValueKey('mn-chart'));
      expect(chart, findsOneWidget);
      await tester.ensureVisible(chart);
      await tester.pumpAndSettle();
      // At large text the diagram is taller than the viewport, so its middle
      // can sit under the bottom edge. The finger goes on the part of it that
      // is on the screen, which is the part he can see and touch.
      final screen =
          Offset.zero &
          (tester.view.physicalSize / tester.view.devicePixelRatio);
      final visible = tester.getRect(chart).intersect(screen);
      expect(
        visible.height,
        greaterThan(20),
        reason: 'no part of the diagram is on the screen at $scale',
      );
      await tester.tapAt(visible.center);
      await tester.pumpAndSettle();
      // The label is translated, so the test asks for the same word the screen
      // prints rather than for the English key.
      expect(find.textContaining('${tr('probe')}:'), findsOneWidget);
    });
  }
}
