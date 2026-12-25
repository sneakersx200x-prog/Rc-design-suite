import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/guide_registry.dart';
import 'package:astruct/design/modules_page.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:astruct/guide_steps.dart';

// A guide that exists has a door from its module.
//
// The slab guide was generated and wired to nothing: its steps sat in
// slab_guide.dart and no screen imported them, so "the design guide for every
// element" was true for walls and beams and false for slabs. The card carries
// the book now, and the registry is what decides which cards carry it.
void main() {
  setUp(() {
    AppState.instance.project = null;
    AppState.instance.setLanguage('en');
  });

  test('every registered guide has steps and a name', () {
    expect(kModuleGuides, isNotEmpty);
    for (final e in kModuleGuides.entries) {
      expect(e.value.title, isNotEmpty, reason: e.key);
      expect(e.value.steps(), isNotEmpty, reason: e.key);
    }
  });

  test('a module with no guide has no door', () {
    expect(guideForModule('beams'), isNull);
    expect(guideForModule('no-such-module'), isNull);
    expect(guideForModule('slabs'), isNotNull);
  });

  testWidgets('the slab card opens the slab guide', (t) async {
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
    expect(
      find.textContaining('${slabGuideStepData().length}'),
      findsWidgets,
    );
  });
}
