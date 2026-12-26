// The reader never sees an exception.
//
// A screen that fails to read shows one sentence in his language and tells him
// what to do; the exception goes to the log. What he saw instead was the
// plugin's own error - MissingPluginException, the channel name, a file path,
// four times over - printed on the projects screen. It reads as an app that
// broke, in a language he did not choose, with nothing he can act on.
//
// This is an app-level guard, not a guard on that one screen: every screen is
// rendered and every word it prints is looked at. In this environment
// path_provider has no implementation, so the read path that produced the text
// runs here for real.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_fonts.dart' hide loadAppFonts;
import 'app_frame.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/beams_screen.dart';
import 'package:astruct/building_screen.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/combined_footing_screen.dart';
import 'package:astruct/design/home_premium.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/pile_cap_screen.dart';
import 'package:astruct/plan_screen.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/projects_screen.dart';
import 'package:astruct/slab_screen.dart';
import 'package:astruct/walls_screen.dart';

/// The words that only ever come from an exception, never from the app.
const _forbidden = [
  'Exception',
  'No implementation',
  '.dart:',
  'plugins.flutter.io',
  'StorageFailure',
  'MissingPlugin',
  'Unhandled',
];

final _screens = <String, Widget Function()>{
  'home': () => const HomePremium(),
  'projects': () => const ProjectsScreen(initial: []),
  'plan': () => const PlanScreen(),
  'building': () => const BuildingScreen(),
  'slabs': () => const SlabScreen(),
  'beams': () => const BeamsScreen(),
  'columns': () => const ColumnScreen(),
  'walls': () => const WallsScreen(),
  'footings': () => const FootingScreen(),
  'cap': () => const PileCapScreen(),
  'combined': () => const CombinedFootingScreen(),
};

/// A store whose list throws, so the failure branch is exercised instead of
/// hoped for. The guard's whole point is what the screen says when a read
/// fails, and a read that succeeds in the test environment never says it.
class _FailingStore extends ProjectStore {
  @override
  Future<List<Project>> list() async => throw const FileSystemException(
    'the projects folder cannot be read',
    '/projects',
  );
}

void main() {
  setUpAll(loadAppFonts);

  for (final entry in _screens.entries) {
    testWidgets('${entry.key}: no exception text reaches the screen', (
      t,
    ) async {
      t.view.physicalSize = const Size(360, 780);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(appFrame(entry.value()));
      // The screens read the store on a later turn; a real turn lets a failing
      // read finish and paint whatever it decided to say.
      for (var i = 0; i < 3; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await t.pumpAndSettle();
      }
      // The store reads carry a deadline, and a deadline is a pending timer
      // until it either fires or is cancelled. A read that never answers in
      // this environment leaves the timer standing, and the test framework
      // calls that a failure - so the clock is moved past it here. That is the
      // same thing the reader sees: the wait ends.
      await t.pump(AppState.storeTimeout + const Duration(seconds: 1));
      await t.pumpAndSettle();

      final shown = t
          .widgetList<Text>(find.byType(Text))
          .map((w) => w.data ?? '')
          .join('\n');
      for (final bad in _forbidden) {
        expect(
          shown.contains(bad),
          isFalse,
          reason:
              '${entry.key} printed "$bad" on the screen. An exception is for '
              'the log; the reader gets a sentence he can act on.',
        );
      }
      AppState.instance.store.dispose();
    });
  }

  testWidgets('a failed read ends in a sentence, not in the exception', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      appFrame(ProjectsScreen(initial: const [], store: _FailingStore())),
    );
    for (var i = 0; i < 3; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await t.pumpAndSettle();
    }
    // The list could not be read in this environment, so the sentence is there
    // and it is the only thing said about the failure.
    //
    // The wording is this tree's, not the branch's the guard was written on:
    // projects_screen already says "We could not read the projects folder."
    // beside a "Try again" button, and that sentence is in the Arabic
    // dictionary. What the guard is for is the rule, not the copy - a failed
    // read ends in words a reader can act on, and the exception stays in the
    // log. Changing the copy to match a test written elsewhere would have been
    // the test editing the screen.
    expect(
      find.text(tr('We could not read the projects folder.')),
      findsWidgets,
    );
    expect(find.text(tr('Try again')), findsWidgets);
    AppState.instance.store.dispose();
  });
}
