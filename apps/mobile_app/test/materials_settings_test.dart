import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/materials/material_inputs.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/settings_screen.dart';

// The materials block on the settings screen. The cards on the project page
// are computed, so the numbers behind them have to be visible somewhere and
// his workbook's values have to be the starting point: a project that has
// never been edited reads the sheet, and the button beside the block puts the
// project back on it. This records that the block is on the screen with the
// sheet's numbers in it; the storing and the restore are exercised against a
// real project in materials_project_test.dart.

Future<Project> _open() async {
  AppState.instance.project = Project(
    name: 'probe',
    modules: {
      'app': {'theme': 'dark', 'language': 'en'},
    },
  );
  AppState.instance.revision.value++;
  return AppState.instance.project!;
}

Future<void> _pumpSettings(WidgetTester t) async {
  await t.pumpWidget(MaterialApp(home: SettingsScreen()));
  await t.pump();
  await t.pump(const Duration(milliseconds: 100));
  // The notifications probe asks Android and gives up after three seconds.
  await t.pump(const Duration(seconds: 4));
}

void main() {
  testWidgets('the block opens on his workbook values', (t) async {
    final p = await _open();
    await _pumpSettings(t);

    expect(MaterialInputs.of(p).isSheetValues, isTrue);

    final openings = find.byKey(
      ValueKey('settings-material-${MaterialInputs.openingsKey}'),
    );
    await t.scrollUntilVisible(
      openings,
      260,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pump();

    expect(openings, findsOneWidget);
    expect(
      (t.widget<TextField>(openings).controller?.text) ?? '',
      '20',
      reason: 'the openings percentage starts on C83 of his sheet',
    );

    final restore = find.byKey(const ValueKey('settings-materials-restore'));
    await t.scrollUntilVisible(
      restore,
      260,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pump();
    expect(restore, findsOneWidget);
    expect(find.text('Restore sheet values'), findsOneWidget);
    expect(
      find.text('These are the values your workbook holds.'),
      findsOneWidget,
    );

    // Scrolling built the notifications notice, which asks Android and gives
    // up after three seconds; wait it out so no timer outlives the test.
    await t.pump(const Duration(seconds: 4));
    AppState.instance.project = null;
  });
}
