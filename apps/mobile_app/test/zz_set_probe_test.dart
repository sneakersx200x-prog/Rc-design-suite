import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/report/set_for_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the whole set builds from an open project and lands as a PDF',
    () async {
      AppState.instance.project = Project(name: 'مشروع التقرير');
      final doc = appSet(date: DateTime(2026, 12, 23));
      final bytes = await doc.build();
      final f = File('/tmp/astruct-set.pdf');
      f.writeAsBytesSync(bytes);
      // ignore: avoid_print
      print('BYTES ${bytes.length} NAME ${appSetFileName()}');
      expect(bytes.length, greaterThan(10000));
    },
  );
}
