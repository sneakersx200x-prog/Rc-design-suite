import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/report/report_action.dart';
import 'package:astruct/report/set_for_app.dart';

// The Reports module's product: the whole set for the project that is open, as
// one document, from the app's own engines. This holds the assembly, the cover's
// count and the file.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-set');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
    AppState.instance.store = ProjectStore();
    AppState.instance.project = null;
  });

  int pageCount(List<int> bytes) {
    final text = String.fromCharCodes(bytes);
    return RegExp(r'/Type\s*/Page[^s]').allMatches(text).length;
  }

  test('the set carries every sheet, each with its verdict', () {
    final set = appSet(date: DateTime(2026, 12, 22));
    expect(set.members, isNotEmpty);
    for (final m in set.members) {
      expect(
        m.verdicts.length,
        m.count,
        reason: '${m.title}: ${m.count} sheets, ${m.verdicts.length} verdicts',
      );
    }
    expect(
      set.sheetCount,
      1 + set.members.fold<int>(0, (s, m) => s + m.count),
      reason: 'the cover plus every sheet',
    );
    // His building is not in the set any more: the comparison pages went with
    // the rest of his workbook data, so the cover cannot promise them.
    for (final m in set.members) {
      expect(
        m.title.toLowerCase(),
        isNot(contains('his building')),
        reason: 'the set must not carry his building: ${m.title}',
      );
    }
  });

  test('the file is a PDF with exactly the sheets the cover counts', () async {
    final set = appSet(date: DateTime(2026, 12, 22));
    final saved = await ReportAction.save(
        // Skips the no-project gate on purpose: this test builds the page itself.
        requireProject: false,
      fileName: appSetFileName(),
      directory: tmp,
      share: false,
      build: () => set.build(),
    );
    final bytes = File(saved.path).readAsBytesSync();
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(40000));
    expect(
      pageCount(bytes),
      set.sheetCount,
      reason: 'the file must carry the sheets the cover promises',
    );
    expect(saved.path, endsWith('.pdf'));
  });
}
