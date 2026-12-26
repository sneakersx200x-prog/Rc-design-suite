import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/guide_registry.dart';
import 'package:astruct/design/module_nav.dart';
import 'package:astruct/design/modules_page.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:astruct/design/usage_guide_screen.dart';
import 'package:astruct/guide_steps.dart';

// A guide that exists has a door from its module.
//
// The slab guide was generated and wired to nothing: its steps sat in
// slab_guide.dart and no screen imported them, so "the design guide for every
// element" was true for walls and beams and false for slabs. The card carries
// the book now, and the registry is what decides which cards carry it.
//
// Two kinds of guide sit behind the same door: the step guide (steps, clauses,
// pages) and the usage guide (the flow, then what to touch). The registry says
// which kind each module has, and the door opens that one.
void main() {
  setUp(() {
    AppState.instance.project = null;
    AppState.instance.setLanguage('en');
  });

  test('every registered guide has a name and at least one line', () {
    expect(kModuleGuides, isNotEmpty);
    for (final e in kModuleGuides.entries) {
      expect(e.value.title, isNotEmpty, reason: e.key);
      expect(e.value.subtitle, isNotEmpty, reason: e.key);
      expect(e.value.count, greaterThan(0), reason: e.key);
      if (e.value.isSteps) {
        expect(e.value.steps(), isNotEmpty, reason: e.key);
      } else {
        expect(e.value.usage, isNotNull, reason: e.key);
        expect(e.value.usage!.steps, isNotEmpty, reason: e.key);
      }
    }
  });

  // Every module id in the registry is a card on the page, so the door is on a
  // card a reader can actually reach.
  test('every door belongs to a module the page draws', () {
    final ids = {for (final e in kNavCatalogue) e.id};
    for (final id in kModuleGuides.keys) {
      expect(ids, contains(id), reason: id);
    }
  });

  test('a module with no guide has no door', () {
    expect(guideForModule('charts'), isNull);
    expect(guideForModule('no-such-module'), isNull);
    expect(guideForModule('slabs'), isNotNull);
  });

  testWidgets('the slab card opens the slab step guide', (t) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        builder: (context, child) => palette.SheetScope(
          palette: palette.SheetPalette.light,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const ModulesPage(),
      ),
    );
    await t.pump(const Duration(milliseconds: 400));
    final door = find.byKey(const ValueKey('module-guide-slabs'));
    expect(door, findsOneWidget);
    await t.tap(door);
    await t.pumpAndSettle();
    expect(find.byType(GuideStepsScreen), findsOneWidget);
    expect(find.textContaining('${slabGuideStepData().length}'), findsWidgets);
  });

  testWidgets('the loads card opens its usage guide', (t) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        builder: (context, child) => palette.SheetScope(
          palette: palette.SheetPalette.light,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const ModulesPage(),
      ),
    );
    await t.pump(const Duration(milliseconds: 400));
    final door = find.byKey(const ValueKey('module-guide-loads'));
    expect(door, findsOneWidget);
    // The inputs group grew a row (the project-data sheet is first in it),
    // so the loads card sits lower than the 900 px viewport shows. Scroll to
    // it before tapping: a tap at an off-screen coordinate lands on
    // whatever is drawn there.
    await t.ensureVisible(door);
    await t.pumpAndSettle();
    await t.tap(door);
    await t.pumpAndSettle();
    expect(find.byType(UsageGuideScreen), findsOneWidget);
  });

  // The hollow block card reads two elements, so its door asks which guide
  // before it opens one. A door that quietly opened the ribbed slab and never
  // mentioned the waffle would hide twenty cards of the code.
  testWidgets('the hollow block card offers both its guides', (t) async {
    t.view.physicalSize = const Size(360, 1500);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        builder: (context, child) => palette.SheetScope(
          palette: palette.SheetPalette.light,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const ModulesPage(),
      ),
    );
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.byKey(const ValueKey('module-guide-ribbed')));
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('guide-choice-Hollow block guide')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('guide-choice-Waffle guide')),
      findsOneWidget,
    );
    await t.tap(find.byKey(const ValueKey('guide-choice-Waffle guide')));
    await t.pumpAndSettle();
    expect(find.byType(GuideStepsScreen), findsOneWidget);
    expect(
      find.textContaining('${waffleGuideStepData().length}'),
      findsWidgets,
    );
  });
}
