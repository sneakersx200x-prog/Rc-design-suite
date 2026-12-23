import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/report/report_action.dart';
import 'package:astruct/report/set_for_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the button path writes the set where it says and the file opens', () async {
    AppState.instance.project = Project(name: 'مشروع التقرير');
    final tmp = Directory.systemTemp.createTempSync('astruct-save');
    final saved = await ReportAction.save(
        // Skips the no-project gate on purpose: this test builds the page itself.
        requireProject: false,
      fileName: appSetFileName(),
      build: () => appSet(date: DateTime(2026, 12, 23)).build(),
      share: false,
      directory: tmp,
    );
    final f = File(saved.path);
    // ignore: avoid_print
    print('PATH ${saved.path} EXISTS ${f.existsSync()} SIZE ${f.lengthSync()}');
    final head = String.fromCharCodes(f.readAsBytesSync().take(5));
    // ignore: avoid_print
    print('HEAD $head');
    expect(f.existsSync(), isTrue);
    expect(head, '%PDF-');
    tmp.deleteSync(recursive: true);
  });
}
