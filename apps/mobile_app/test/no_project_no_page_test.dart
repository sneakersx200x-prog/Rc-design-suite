import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/dxf/dxf_action.dart';
import 'package:astruct/report/report_action.dart';
import 'package:astruct/report/set_for_app.dart';

// With no project open there is nothing to report. The app used to print the
// demo building: forty-five sheets whose only warning was a 7 pt line in the
// title block saying "demo model, not a project of his". A page like that is
// signed by mistake, so the page is not made at all.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => AppState.instance.project = null);
  tearDown(() => AppState.instance.project = null);

  test('a report is refused with no project, and no file is written', () async {
    final tmp = Directory.systemTemp.createTempSync('no-project');
    addTearDown(() => tmp.deleteSync(recursive: true));
    Object? thrown;
    try {
      await ReportAction.save(
        fileName: 'Design report - Default model (demo).pdf',
        directory: tmp,
        share: false,
        build: () async => [1, 2, 3],
      );
    } catch (e) {
      thrown = e;
    }
    expect(thrown, isA<ReportFailure>());
    expect('$thrown', contains('No project is open'));
    expect(tmp.listSync(), isEmpty, reason: 'nothing was written');
  });

  test(
    'a DXF drawing is refused with no project, and no file is written',
    () async {
      final tmp = Directory.systemTemp.createTempSync('no-project-dxf');
      addTearDown(() => tmp.deleteSync(recursive: true));
      Object? thrown;
      try {
        await DxfAction.save(
          fileName: 'Column C1 - Default model (demo).dxf',
          directory: tmp,
          share: false,
          build: () async => [1, 2, 3],
        );
      } catch (e) {
        thrown = e;
      }
      expect(thrown, isNotNull);
      expect('$thrown'.toLowerCase(), contains('no project'));
      expect(tmp.listSync(), isEmpty);
    },
  );

  test('the page a project-less set would print is the one that is refused', () async {
    // The evidence, kept as a test: with no project the set names the project
    // "Default model (demo)" and carries 45 sheets. That is why it is refused.
    final set = appSet(date: DateTime(2026, 12, 23));
    expect(set.projectName, 'Default model (demo)');
    expect(set.isDemo, isTrue);
    expect(set.members, isNotEmpty);
  });
}
