// The states that break a screen: no project, an empty one, and the numbers a
// phone keyboard can produce.
//
// Every screen in the catalogue is built with nothing behind it - no project
// open, then a project with no values - and every failure is recorded instead of
// thrown away, so the list of what breaks is a list and not a guess.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_settings.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/module_nav.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

final _log = File('/tmp/hard_cases.log');

void _say(String line) {
  _log.writeAsStringSync(
    '${DateTime.now().toIso8601String()} $line\n',
    mode: FileMode.append,
    flush: true,
  );
}

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-hard');
    AppSettings.instance.resetForTest();
    AppSettings.instance.overrideDir = tmp;
    await AppSettings.instance.load();
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    AppSettings.instance.resetForTest();
    AppState.instance.project = null;
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  testWidgets('every screen builds with no project open', (tester) async {
    AppState.instance.project = null;
    final failures = <String>[];

    for (final entry in kNavCatalogue) {
      final builder = entry.builder;
      if (builder == null) continue;
      await tester.pumpWidget(const SizedBox.shrink());
      try {
        await tester.pumpWidget(appFrame(Builder(builder: builder)));
        await tester.pump();
      } catch (e) {
        failures.add('${entry.id}: ${e.toString().split('\n').first}');
      }
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 30));
    for (final f in failures) {
      _say('no-project $f');
    }
    _say('no-project done failures=${failures.length}');
    expect(failures, isEmpty, reason: failures.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 10)));

  testWidgets('every screen builds on a project with nothing entered', (
    tester,
  ) async {
    final p = await tester.runAsync(
      () => AppState.instance.store.create('فاضي'),
    );
    AppState.instance.project = p;
    final failures = <String>[];

    for (final entry in kNavCatalogue) {
      final builder = entry.builder;
      if (builder == null) continue;
      await tester.pumpWidget(const SizedBox.shrink());
      try {
        await tester.pumpWidget(appFrame(Builder(builder: builder)));
        await tester.pump();
      } catch (e) {
        failures.add('${entry.id}: ${e.toString().split('\n').first}');
      }
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 30));
    for (final f in failures) {
      _say('empty-project $f');
    }
    _say('empty-project done failures=${failures.length}');
    expect(failures, isEmpty, reason: failures.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 10)));

  testWidgets('a screen survives being built twice and torn down', (
    tester,
  ) async {
    final p = await tester.runAsync(
      () => AppState.instance.store.create('فاضي'),
    );
    AppState.instance.project = p;
    final failures = <String>[];

    for (final entry in kNavCatalogue) {
      final builder = entry.builder;
      if (builder == null) continue;
      try {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(appFrame(Builder(builder: builder)));
        await tester.pump();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(appFrame(Builder(builder: builder)));
        await tester.pump();
      } catch (e) {
        failures.add('${entry.id}: ${e.toString().split('\n').first}');
      }
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 30));
    for (final f in failures) {
      _say('twice $f');
    }
    _say('twice done failures=${failures.length}');
    expect(failures, isEmpty, reason: failures.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
