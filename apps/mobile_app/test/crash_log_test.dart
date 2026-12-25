// "There are faults" - so there is a record of them.
//
// A failure that closes the app leaves nothing behind, and a `catch` that
// swallows one leaves a screen that says nothing. The app writes both down.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/diagnostics/crash_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-faults');
    CrashLog.overridePath = '${tmp.path}/faults.txt';
    await CrashLog.clear();
  });

  tearDown(() async {
    CrashLog.overridePath = null;
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test('a failure is written down and read back', () async {
    CrashLog.record(
      StateError('a project with nothing behind it'),
      StackTrace.current,
      kind: 'build',
      where: 'beams',
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));

    final lines = await CrashLog.read();
    expect(lines, hasLength(1));
    expect(lines.single, contains('build beams'));
    expect(lines.single, contains('a project with nothing behind it'));
  });

  test('the record keeps the newest failures and drops the oldest', () async {
    for (var i = 0; i < CrashLog.keep + 5; i++) {
      CrashLog.record('failure $i', StackTrace.current);
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));

    final lines = await CrashLog.read();
    expect(lines.length, lessThanOrEqualTo(CrashLog.keep));
    expect(lines.last, contains('failure ${CrashLog.keep + 4}'));
    expect(lines.first, isNot(contains('failure 0 ')));
  });

  test('clearing empties the record', () async {
    CrashLog.record('one', StackTrace.current);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(await CrashLog.read(), isNotEmpty);

    await CrashLog.clear();
    expect(await CrashLog.read(), isEmpty);
    expect(CrashLog.recent, isEmpty);
  });

  test('a record that cannot be written is not a second failure', () async {
    CrashLog.overridePath = '/proc/definitely-not-writable/faults.txt';
    expect(() => CrashLog.record('boom', StackTrace.current), returnsNormally);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(await CrashLog.read(), isEmpty);
  });

  test('the session keeps the failures a screen can show', () {
    CrashLog.record('shown on the screen', StackTrace.current, where: 'slabs');
    expect(CrashLog.recent.single.where, 'slabs');
    expect(CrashLog.recent.single.message, contains('shown on the screen'));
  });
}
