import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/feedback/feedback_capture.dart';
import 'package:astruct/feedback/feedback_entry.dart';
import 'package:astruct/feedback/feedback_store.dart';

// A defect report has one job: carry what the screen showed, from a named
// build, to whoever fixes it. So the tests are about the file, not the button:
// the same keys every time, a report that survives a round trip through JSON,
// and no secret in it.
class _MemoryFiles implements FeedbackFiles {
  final Map<String, String> files = {};

  @override
  String get folderName => 'memory';

  @override
  Future<List<String>> names() async => files.keys.toList()..sort();

  @override
  Future<String?> read(String name) async => files[name];

  @override
  Future<void> write(String name, String data) async => files[name] = data;

  @override
  Future<void> remove(String name) async => files.remove(name);
}

FeedbackEntry _entry({
  String id = 'r1',
  String? note,
  String? shot,
  DateTime? at,
}) => FeedbackEntry(
  id: id,
  at: at ?? DateTime(2026, 12, 25, 14, 30),
  screen: 'Beams',
  subtitle: 'BEAMS / DESIGN',
  language: 'ar',
  theme: 'dark',
  version: '1.18.3',
  build: 34,
  commit: 'b2b77cf',
  shown: const ['عرض الكمرة', '250', 'التحقق: القص'],
  log: const ['14:29:01 flutter: a message'],
  note: note,
  shot: shot,
);

void main() {
  test('a report keeps its shape through JSON', () {
    final back = FeedbackEntry.fromJson(
      jsonDecode(jsonEncode(_entry(note: 'الشاشة فضيت').toJson()))
          as Map<String, Object?>,
    );
    expect(back.screen, 'Beams');
    expect(back.build, 34);
    expect(back.version, '1.18.3');
    expect(back.note, 'الشاشة فضيت');
    expect(back.shown, contains('250'));
    expect(back.log, hasLength(1));
  });

  test('the keys a reader depends on are all present', () {
    final j = _entry().toJson();
    for (final key in [
      'schema',
      'id',
      'at',
      'screen',
      'app',
      'device',
      'shown',
      'log',
    ]) {
      expect(j.containsKey(key), isTrue, reason: 'missing $key');
    }
    expect(j['schema'], kFeedbackSchema);
    final app = j['app']! as Map<String, Object?>;
    expect(app['version'], isNotNull);
    expect(app['build'], isNotNull);
    expect(app['commit'], isNotNull);
  });

  test('the text version is the one a person reads', () {
    final text = _entry(note: 'الكمرة ما ظهرتش').toText();
    expect(text, startsWith(kFeedbackSchema));
    expect(text, contains('Beams'));
    expect(text, contains('v1.18.3 (build 34)'));
    expect(text, contains('الكمرة ما ظهرتش'));
    expect(text, contains('WHAT THE SCREEN SHOWED'));
  });

  test('a batch is one document with every report in it', () {
    final json = FeedbackEntry.batchJson([_entry(), _entry(id: 'r2')]);
    final decoded = jsonDecode(json) as Map<String, Object?>;
    expect(decoded['schema'], kFeedbackSchema);
    expect(decoded['count'], 2);
    expect((decoded['reports']! as List), hasLength(2));

    final text = FeedbackEntry.batchText([_entry(), _entry(id: 'r2')]);
    expect(text, contains('reports: 2'));
    expect('r1'.allMatches(text).isNotEmpty, isTrue);
  });

  test('the store keeps, lists newest first, and forgets', () async {
    final files = _MemoryFiles();
    final store = FeedbackStore(files: files);
    await store.add(_entry(id: 'old', at: DateTime(2026, 12, 24)));
    await store.add(_entry(id: 'new', at: DateTime(2026, 12, 25)));
    final all = await store.all();
    expect([for (final e in all) e.id], ['new', 'old']);
    await store.remove(all.first);
    final left = await store.all();
    expect([for (final e in left) e.id], ['old']);
    await store.clear();
    expect(await store.all(), isEmpty);
  });

  test('one unreadable report does not hide the others', () async {
    final files = _MemoryFiles();
    final store = FeedbackStore(files: files);
    await store.add(_entry(id: 'good'));
    await files.write('broken.json', '{not json');
    final all = await store.all();
    expect([for (final e in all) e.id], ['good']);
  });

  test('a picture is stored beside the report and found again', () async {
    final files = _MemoryFiles();
    final store = FeedbackStore(files: files);
    await store.add(_entry(shot: 'shot-1.b64'), shotBase64: 'iVBORw0KGgo=');
    final one = (await store.all()).single;
    expect(one.shot, 'shot-1.b64');
    expect(await store.shotOf(one), 'iVBORw0KGgo=');
  });

  test('a key in a log line never reaches the report', () {
    expect(
      redact('Authorization: Bearer sk-abcdefghijklmnopqrstuvwxyz012345'),
      isNot(contains('abcdefghijklmnopqrstuvwxyz012345')),
    );
    expect(
      redact('key=sk-proj-ABCDEFGHIJKLMNOP1234'),
      isNot(contains('ABCDEFGHIJKLMNOP1234')),
    );
    expect(
      redact('token AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'),
      isNot(contains('AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA')),
    );
    // Ordinary engineering text is left alone: a report nobody can read is a
    // report nobody fixes anything from.
    expect(redact('عرض الكمرة 250 مم'), 'عرض الكمرة 250 مم');
    expect(redact('M = 91.71 kNm'), 'M = 91.71 kNm');
  });
}
