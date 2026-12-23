import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/report/set_for_app.dart';

// A number can be right and still say the wrong thing. The contents page
// printed "p 4 to 3" for a group with no sheets: the first page was where the
// next group began, and the range ran backwards. It says nothing now.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AppState.instance.project = null);

  test('a group with no sheets prints no page range', () async {
    final p = Project(name: 'Villa');
    p.setValue('model', 'xSpans', <double>[6.4]);
    p.setValue('model', 'ySpans', <double>[5.3, 5.3]);
    p.setValue('model', 'floors', 7);
    p.setValue('model', 'storeyHeightM', 3.5);
    p.setValue('model', 'storeyHeights', <double>[
      3.5,
      3.5,
      3.5,
      3.5,
      3.5,
      3.5,
      3.5,
    ]);
    AppState.instance.project = p;

    final set = appSet(date: DateTime(2026, 12, 23));
    final bytes = await set.build();
    final dir = Directory.systemTemp.createTempSync('index');
    final file = File('${dir.path}/set.pdf')..writeAsBytesSync(bytes);
    final text = _pdfText(file.path);
    dir.deleteSync(recursive: true);
    if (text == null) {
      markTestSkipped('pdftotext is not here, so the page cannot be read');
      return;
    }

    // No range runs backwards, on any line.
    final ranges = RegExp(r'p (\d+) to (\d+)').allMatches(text);
    expect(ranges, isNotEmpty, reason: 'the contents page prints ranges');
    for (final m in ranges) {
      final from = int.parse(m.group(1)!);
      final to = int.parse(m.group(2)!);
      expect(
        to,
        greaterThanOrEqualTo(from),
        reason: 'backwards range: ${m[0]}',
      );
    }
  });
}

/// The runner has no pdftotext, and a test that dies on a missing tool reads as
/// a broken page. The check needs the text of the page, so without the tool it
/// says so and stops, the way the set export test does.
String? _pdfText(String path) {
  if (Process.runSync('which', ['pdftotext']).exitCode != 0) return null;
  final r = Process.runSync('pdftotext', [path, '-']);
  if (r.exitCode != 0) fail('pdftotext could not read the page: ${r.stderr}');
  return r.stdout as String;
}
