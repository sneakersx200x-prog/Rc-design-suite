import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/assistant/assistant_action.dart';
import 'package:astruct/design/sheet_scaffold.dart';
import 'package:astruct/design/tokens.dart' as palette;
import 'package:astruct/feedback/feedback_action.dart';
import 'package:astruct/inputs_screen.dart';
import 'package:astruct/slab_screen.dart';

import 'app_frame.dart';

// The assistant and the flag are in the chrome, not on thirty screens, so the
// guard is that the chrome really carries them: a sheet with a top bar and no
// way to ask what a field means, or no way to report that it broke, is the
// screen he is standing on when he has nothing to tap.
Future<void> _pump(WidgetTester t, Widget screen) async {
  AppState.instance.project = null;
  final p = AppState.instance.startProjectIfNone('chrome test');
  p.setValue('slab', 'fcu', 30.0);
  p.setValue('slab', 'fy', 400.0);
  AppState.instance.setLanguage('en');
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
      home: screen,
    ),
  );
  await t.pump(const Duration(milliseconds: 400));
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  testWidgets('every sheet carries the assistant and the flag', (t) async {
    for (final screen in <Widget>[const InputsScreen(), const SlabScreen()]) {
      await _pump(t, screen);
      expect(
        find.byType(AssistantAction),
        findsOneWidget,
        reason: '${screen.runtimeType} has no way to ask the assistant',
      );
      expect(
        find.byType(FeedbackAction),
        findsOneWidget,
        reason: '${screen.runtimeType} has no way to report a problem',
      );
    }
  });

  testWidgets('the flag knows which screen it is on', (t) async {
    await _pump(t, const InputsScreen());
    final action = t.widget<FeedbackAction>(find.byType(FeedbackAction));
    // The report names the screen it came from, in the app's own words, so a
    // batch of reports does not arrive as "somewhere in the app".
    expect(action.screen.trim(), isNotEmpty);
  });

  testWidgets('a field carries its own what-is-this', (t) async {
    final controller = TextEditingController(text: '140');
    addTearDown(controller.dispose);
    await t.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        builder: (context, child) => palette.SheetScope(
          palette: palette.SheetPalette.light,
          child: child ?? const SizedBox.shrink(),
        ),
        home: Scaffold(
          body: SheetField(
            label: 'Slab thickness',
            unit: 'mm',
            controller: controller,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await t.pump();
    // The question arrives while he is looking at the field, so the door is
    // beside the field's own name rather than only in the bar.
    expect(find.byIcon(Icons.help_outline), findsOneWidget);
  });
}
