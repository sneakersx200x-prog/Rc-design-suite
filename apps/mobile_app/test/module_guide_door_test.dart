import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/guide_registry.dart';
import 'package:astruct/design/module_drawer.dart';
import 'package:astruct/design/module_nav.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:astruct/design/usage_guide_screen.dart';
import 'package:astruct/guide_steps.dart';

// A guide that exists has a door from its module.
//
// The slab guide was generated and wired to nothing: its steps sat in
// slab_guide.dart and no screen imported them, so "the design guide for every
// element" was true for walls and beams and false for slabs. The registry is
// what decides which modules carry a guide.
//
// Two kinds of guide sit behind the same door: the step guide (steps, clauses,
// pages) and the usage guide (the flow, then what to touch). The registry says
// which kind each module has, and the door opens that one.
//
// The door used to be the book on the modules page's card. That page came off
// the bar, so the book moved to the drawer's row: the list every screen shows,
// and the only list a module is named on now.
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

  // Every module id in the registry is a row in the catalogue, so the door is
  // on a row a reader can actually reach.
  test('every door belongs to a module the drawer draws', () {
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

  testWidgets('the slab row opens the slab step guide', (t) async {
    await _pumpDrawer(t);
    final door = find.byKey(const ValueKey('module-guide-slabs'));
    expect(door, findsOneWidget);
    await t.tap(door);
    await t.pumpAndSettle();
    expect(find.byType(GuideStepsScreen), findsOneWidget);
    expect(find.textContaining('${slabGuideStepData().length}'), findsWidgets);
  });

  testWidgets('the loads row opens its usage guide', (t) async {
    await _pumpDrawer(t);
    final door = find.byKey(const ValueKey('module-guide-loads'));
    expect(door, findsOneWidget);
    await t.tap(door);
    await t.pumpAndSettle();
    expect(find.byType(UsageGuideScreen), findsOneWidget);
  });

  // The hollow block reads two elements, so its door asks which guide before it
  // opens one. A door that quietly opened the ribbed slab and never mentioned
  // the waffle would hide twenty cards of the code.
  testWidgets('the hollow block row offers both its guides', (t) async {
    await _pumpDrawer(t);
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
    expect(find.textContaining('${waffleGuideStepData().length}'), findsWidgets);
  });

  // The book is on the row, and the row is still the module's door: a reader
  // who taps the name opens the screen, and one who taps the book opens the
  // guide. Neither swallows the other.
  testWidgets('the book sits on the row without taking the row', (t) async {
    await _pumpDrawer(t, onPick: (entry) => picked.add(entry.id));
    await t.tap(find.byKey(const ValueKey('drawer-slabs')));
    await t.pumpAndSettle();
    expect(picked, ['slabs']);
    expect(find.byType(GuideStepsScreen), findsNothing);
  });
}

/// The ids the drawer handed back to its shell, so a row's tap can be read
/// without a screen behind it.
final List<String> picked = <String>[];

Future<void> _pumpDrawer(
  WidgetTester t, {
  ValueChanged<NavEntry>? onPick,
}) async {
  picked.clear();
  // Tall enough that every row is built: the panel is one ListView, and a row
  // that is not laid out cannot be tapped.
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
      home: Scaffold(
        body: ModuleDrawerPanel(onPick: onPick ?? (_) {}),
      ),
    ),
  );
  await t.pump(const Duration(milliseconds: 400));
}
