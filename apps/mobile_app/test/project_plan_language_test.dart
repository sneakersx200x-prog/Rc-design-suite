import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_route.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/language_scope.dart';
import 'package:astruct/design/module_drawer.dart';
import 'package:astruct/design/rectangle_plan.dart';
import 'package:astruct/design/sheet_scaffold.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

void main() {
  testWidgets(
    'a real plan sheet mirrors its table, chip and drawer without mirroring the plan',
    (t) async {
      t.view.physicalSize = const Size(360, 1500);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      AppState.instance.setLanguage('en');
      AppState.instance.project = Project(
        name: 'Language fixture',
        modules: {
          'model': {
            'xSpans': [3.0, 6.0],
            'ySpans': [4.0, 5.0],
            'stair': [0, 1],
            'floors': 3,
          },
        },
      );
      addTearDown(() => AppState.instance.project = null);
      final nav = GlobalKey<NavigatorState>();
      await t.pumpWidget(
        ValueListenableBuilder<int>(
          valueListenable: AppState.instance.revision,
          builder: (context, _, child) {
            final lang = AppState.instance.language;
            return MaterialApp(
              navigatorKey: nav,
              builder: (context, subtree) => appSheetScope(
                context,
                LanguageScope(
                  code: lang,
                  child: Directionality(
                    textDirection: lang == 'ar'
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    child: subtree ?? const SizedBox.shrink(),
                  ),
                ),
              ),
              home: const SizedBox.shrink(),
            );
          },
        ),
      );
      nav.currentState!.push(appRoute<void>((_) => const PlanScreen()));
      await t.pumpAndSettle();
      final route = t.state<PlanScreenState>(find.byType(PlanScreen));
      final plan = find
          .descendant(
            of: find.byType(RectanglePlan),
            matching: find.byType(CustomPaint),
          )
          .first;
      final col = find.byKey(const ValueKey('plan-column-id-C1')).first;
      final base = find.byKey(const ValueKey('plan-column-base-C1')).first;
      final chip = find.byType(StateChip).first;
      final drawer = find.byType(ModuleDrawerPanel);
      final toggle = find.byKey(const ValueKey('sheet-drawer-button'));
      final unit = t.widget<Text>(base).data;
      final box = t.getSize(plan);
      final ltrChip = t.getCenter(chip).dx;
      expect(t.getCenter(col).dx, lessThan(t.getCenter(base).dx));
      expect(find.text('9 COLUMNS'), findsOneWidget);
      await t.tap(toggle);
      await t.pumpAndSettle();
      expect(t.getTopLeft(drawer).dx, 0);
      // Keep the drawer open while switching so routing and side both stay live.
      Future<Uint8List> pixels() async {
        final paint = t.widget<CustomPaint>(plan).painter!;
        final data = await t.runAsync(() async {
          final rec = ui.PictureRecorder();
          final canvas = Canvas(rec);
          paint.paint(canvas, box);
          final pic = rec.endRecording();
          final image = await pic.toImage(box.width.ceil(), box.height.ceil());
          final bytes = await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          image.dispose();
          pic.dispose();
          return bytes!.buffer.asUint8List();
        });
        return data!;
      }

      final plain = await pixels();
      AppState.instance.setLanguage('ar');
      await t.pumpAndSettle();
      await t.pump();
      expect(t.state<PlanScreenState>(find.byType(PlanScreen)), same(route));
      expect(t.getTopRight(drawer).dx, 360);
      expect(t.getCenter(chip).dx, lessThan(ltrChip));
      expect(t.getCenter(col).dx, greaterThan(t.getCenter(base).dx));
      expect(find.text('الأعمدة 9'), findsOneWidget);
      expect(t.widget<Text>(base).data, unit);
      expect(t.widget<Text>(base).textDirection, TextDirection.ltr);
      expect(unit, matches(RegExp(r'^[0-9]+\.[0-9]+$')));
      expect(t.getSize(plan), box);
      expect(
        listEquals(await pixels(), plain),
        isTrue,
        reason: 'the asymmetric plan must not be mirrored',
      );
    },
  );
}
