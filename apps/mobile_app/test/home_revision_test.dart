import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/climate_project.dart';
import 'package:astruct/design/module_glyphs.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/design/module_nav.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/plan_editor/plan_canvas.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

Project _project({bool withPlan = true}) => Project(
  name: 'فيلا المعادي',
  modified: DateTime(2026, 12, 25),
  modules: {
    if (withPlan)
      'model': {
        'xSpans': [3.0, 6.0],
        'ySpans': [4.0, 5.0],
        'floors': 3,
      },
    kClimateModule: {
      kClimateInputKey: encodeClimateInput(
        const ClimateInput(governorate: 'القاهرة'),
      ),
    },
  },
);

void main() {
  tearDown(() => AppState.instance.project = null);

  Future<void> home(WidgetTester t, Brightness brightness) async {
    t.view.physicalSize = const Size(360, 846);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      appFrame(const HomePremium(), brightness: brightness, language: 'ar'),
    );
    await t.pumpAndSettle();
  }

  testWidgets('the saved plan and region open the current project in 3D', (
    t,
  ) async {
    final project = _project();
    AppState.instance.project = project;
    await home(t, Brightness.dark);
    expect(find.text('المنطقة: القاهرة'), findsOneWidget);
    final date = t.widget<Text>(find.text('2026-12-25'));
    expect(date.textDirection, TextDirection.ltr);
    final drawing = find.byKey(const ValueKey('home-project-plan-drawing'));
    final paint = t.widget<CustomPaint>(drawing).painter! as PlanPainter;
    expect(paint.thumbnail, isTrue);
    expect(paint.doc.columns.map((c) => c.at.dx).toSet(), {0, 3, 9});
    expect(paint.doc.columns.map((c) => c.at.dy).toSet(), {0, 4, 9});
    await t.tap(drawing);
    await t.pumpAndSettle();
    expect(find.byType(BuildingScreen), findsOneWidget);
    expect(AppState.instance.project, same(project));
    expect(AppState.instance.model.floors, 3);
    expect(find.byKey(const ValueKey('bar-project-data')), findsOneWidget);
  });

  testWidgets(
    'a named project without saved geometry does not get a demo plan',
    (t) async {
      AppState.instance.project = _project(withPlan: false);
      await home(t, Brightness.light);
      expect(find.text(tr('No saved plan')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home-project-plan-drawing')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'four cards and the same artwork ink in both themes, readable Arabic',
    (t) async {
      AppState.instance.project = _project();
      final topRects = <Brightness, List<Rect>>{};
      final topColours = <Brightness, List<Color>>{};
      for (final b in Brightness.values) {
        await home(t, b);
        final boxes = <Rect>[], colours = <Color>[];
        for (final entry in navEntriesIn(NavGroup.modules).take(4)) {
          final card = find.byKey(ValueKey('home-module-${entry.id}'));
          boxes.add(t.getRect(card));
          final icon = find.descendant(
            of: card,
            matching: find.byType(ModuleGlyph),
          );
          colours.add(t.widget<ModuleGlyph>(icon).accent!);
        }
        expect(boxes.map((b) => b.width).toSet(), hasLength(1));
        expect(boxes.first.width, greaterThan(100));
        expect(boxes[0].top, boxes[1].top, reason: 'two cards to a row');
        expect(
          boxes.first.left,
          greaterThan(boxes[1].left),
          reason: 'RTL catalogue starts at the right',
        );
        topRects[b] = boxes;
        topColours[b] = colours;
        final scroll = find.byType(Scrollable).first;
        for (final group in NavGroup.values) {
          final entries = navEntriesIn(group);
          final first = find.byKey(ValueKey('home-module-${entries.first.id}'));
          await t.scrollUntilVisible(
            first,
            200,
            scrollable: scroll,
            maxScrolls: 30,
          );
          for (final entry in entries) {
            final card = find.byKey(ValueKey('home-module-${entry.id}'));
            final title = find.descendant(
              of: card,
              matching: find.text(tr(entry.title)),
            );
            expect(title, findsOneWidget, reason: entry.id);
            final paragraph = t.renderObject<RenderParagraph>(title);
            expect(paragraph.didExceedMaxLines, isFalse, reason: entry.id);
          }
        }
        // Reset the scroll state before the next capture.
        await t.pumpWidget(const SizedBox.shrink());
      }
      expect(topRects[Brightness.light], topRects[Brightness.dark]);
      expect(topColours[Brightness.light], topColours[Brightness.dark]);
    },
  );
}
