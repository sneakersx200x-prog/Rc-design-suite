import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/update/check_log.dart';
import 'package:astruct/update/release_check.dart';
import 'package:astruct/update/release_manifest.dart';

// The trail behind the notice. If the notice does not come, this file is the
// only thing that can say why, and it has to survive being read by a person:
// one line per check, the newest last, nothing that cannot be parsed.

ReleaseInfo _release(String version) => ReleaseInfo(
  version: version,
  downloadUrl: 'https://example.test/a.apk',
  sha256: List<String>.filled(64, 'b').join(),
  notes: '',
  pageUrl: 'https://example.test/r',
);

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('checklog');
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('nothing recorded reads as nothing', () async {
    expect(await CheckLog.read(intoPath: dir.path), isNull);
  });

  test('a successful check says which version it found', () async {
    await CheckLog.record(
      ReleaseCheck.ok(_release('1.15.0')),
      intoPath: dir.path,
    );
    final last = await CheckLog.read(intoPath: dir.path);
    expect(last, isNotNull);
    expect(last!.ok, isTrue);
    expect(last.version, '1.15.0');
    expect(last.failure, isNull);
    expect(last.source, 'app');
  });

  test('a failed check keeps the reason', () async {
    await CheckLog.record(
      const ReleaseCheck.failed(CheckFailure.timeout),
      source: 'bg',
      intoPath: dir.path,
    );
    final last = await CheckLog.read(intoPath: dir.path);
    expect(last!.ok, isFalse);
    expect(last.failure, CheckFailure.timeout);
    expect(last.version, isNull);
    expect(last.source, 'bg');
  });

  test('the newest line is the one read, and the file stays short', () async {
    for (var i = 0; i < 25; i++) {
      await CheckLog.record(
        ReleaseCheck.ok(_release('1.$i.0')),
        intoPath: dir.path,
      );
    }
    final last = await CheckLog.read(intoPath: dir.path);
    expect(last!.version, '1.24.0');
    final lines = await File(
      '${dir.path}/${CheckLog.fileName}',
    ).readAsLines();
    expect(lines.length, CheckLog.keep);
  });

  test('a line that is not a check is not read as one', () {
    expect(CheckLog.parse('garbage'), isNull);
    expect(CheckLog.parse(''), isNull);
    expect(CheckLog.parse('2026-12-23T18:55:04Z ok'), isNull);
    final ok = CheckLog.parse('2026-12-23T18:55:04.120Z ok 1.15.0 app');
    expect(ok!.version, '1.15.0');
    expect(ok.at.isUtc, isFalse);
  });
}
