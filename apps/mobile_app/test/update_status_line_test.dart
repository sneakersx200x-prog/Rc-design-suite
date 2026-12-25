import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_settings.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_version.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/settings_screen.dart';
import 'package:astruct/update/check_log.dart';
import 'package:astruct/update/release_check.dart';

// The two answers that used to be a blank screen: there is nothing newer, and
// the release is not there. Both are now one line under About, in his words,
// with the build he is running and the clock. A check that says nothing is the
// failure this exists to stop - he cannot tell "no update" from "the app did not
// look".

Future<void> _settings(WidgetTester t, LastCheck? last) async {
  // The language is the app's setting, not the project's: a project no longer
  // carries one, so the fixture sets the setting the screen actually reads.
  AppSettings.instance.set('language', 'ar');
  AppState.instance.adoptStoredLanguage();
  AppState.instance.project = Project(
    name: 'probe',
    modules: {
      'app': {'theme': 'dark'},
    },
  );
  AppState.instance.revision.value++;
  await t.pumpWidget(
    MaterialApp(home: SettingsScreen(readLastCheck: () async => last)),
  );
  await t.pump();
  await t.pump(const Duration(milliseconds: 100));
  // The notifications probe on the same screen asks Android and gives up after
  // three seconds; the test waits it out rather than leaving a timer behind.
  await t.pump(const Duration(seconds: 4));
  // The line under About sits 2130 points down a 600-point page, and a list
  // does not build what is off its screen: the phrase was not there because
  // the row was not built, not because the screen said nothing. The test
  // scrolls to the end of the settings the way a man does.
  await t.drag(find.byType(Scrollable).first, const Offset(0, -2400));
  await t.pumpAndSettle();
  // Scrolling builds the notifications notice, and that asks Android and gives
  // up after three seconds: the clock runs again so it does not outlive the
  // test.
  await t.pump(const Duration(seconds: 4));
}

void main() {
  testWidgets('nothing newer says so, with the build he is running', (t) async {
    await _settings(
      t,
      LastCheck(
        at: DateTime(2026, 12, 24, 2, 10),
        ok: true,
        version: kAppVersion,
        source: 'app',
      ),
    );
    expect(find.textContaining('أنت على أحدث إصدار'), findsOneWidget);
    expect(find.textContaining(installedStamp), findsWidgets);
    expect(find.textContaining('02:10'), findsOneWidget);
  });

  testWidgets('a published release newer than this build says there is one', (
    t,
  ) async {
    await _settings(
      t,
      LastCheck(
        at: DateTime(2026, 12, 24, 2, 10),
        ok: true,
        version: '99.0.0',
        source: 'app',
      ),
    );
    expect(find.textContaining('فيه إصدار جديد'), findsOneWidget);
    expect(find.textContaining('v99.0.0'), findsOneWidget);
  });

  testWidgets('a release that is not there says so, and why', (t) async {
    await _settings(
      t,
      LastCheck(
        at: DateTime(2026, 12, 24, 2, 10),
        ok: false,
        failure: CheckFailure.notFound,
        source: 'bg',
      ),
    );
    expect(find.textContaining('فحص التحديث: فشل'), findsOneWidget);
    expect(find.textContaining('الإصدار مش موجود'), findsOneWidget);
  });

  testWidgets('every failure reason has words, never a bare failure', (
    t,
  ) async {
    for (final reason in <String>[
      CheckFailure.noNetwork,
      CheckFailure.timeout,
      CheckFailure.notFound,
      CheckFailure.server,
      CheckFailure.malformed,
      CheckFailure.unsupported,
      CheckFailure.noVersion,
    ]) {
      await _settings(
        t,
        LastCheck(
          at: DateTime(2026, 12, 24, 2, 10),
          ok: false,
          failure: reason,
          source: 'app',
        ),
      );
      expect(
        find.textContaining('سبب غير معروف'),
        findsNothing,
        reason: '$reason has no words of its own',
      );
      expect(
        find.textContaining('فحص التحديث: فشل'),
        findsOneWidget,
        reason: reason,
      );
    }
  });

  testWidgets('after he installs the release, the line names the build he now '
      'runs, not the number the check wrote down', (t) async {
    // The release he just installed is now the version in the binary, so the
    // check's answer and the build agree - and the line still has to print the
    // build, because that is the thing that says the install landed. The log
    // carries a version and no build number, so a line that went back to reading
    // the log would lose "(build N)" and this fails.
    await _settings(
      t,
      LastCheck(
        at: DateTime(2026, 12, 24, 2, 10),
        ok: true,
        version: kAppVersion,
        source: 'bg',
      ),
    );
    expect(find.textContaining('أنت على أحدث إصدار'), findsOneWidget);
    expect(find.textContaining(installedStamp), findsWidgets);
    expect(
      installedStamp,
      'v$kAppVersion (build $kAppBuild)',
      reason: 'the line and the footer print this one expression',
    );
  });

  testWidgets('before any check the line says so instead of going blank', (
    t,
  ) async {
    await _settings(t, null);
    expect(find.textContaining('لسه ما اتعملش'), findsOneWidget);
  });
}
