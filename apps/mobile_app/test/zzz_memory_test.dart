// Memory, not milliseconds: what a project and his workbook cost when opened.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/project_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('memory', () async {
    final rss0 = ProcessInfo.currentRss;
    final tmp = await Directory.systemTemp.createTemp('astruct-mem');
    final store = ProjectStore(root: tmp);

    // A project the size of his: 22 modules, 1000 values, 2000 schedule rows.
    final p = await store.create('قياس');
    for (var m = 0; m < 20; m++) {
      for (var i = 0; i < 50; i++) {
        p.setValue('module$m', 'k$i', i * 1.5);
      }
    }
    p.setValue(
      'schedule',
      'rows',
      List.generate(2000, (i) => {'m': i, 'd': 16}),
    );
    await store.save(p);
    final bytes = File('${tmp.path}/${p.fileName}').lengthSync();
    final rss1 = ProcessInfo.currentRss;

    // Ten projects of that size, which is a phone with a few buildings on it.
    for (var k = 0; k < 10; k++) {
      final q = await store.create('مشروع $k');
      for (var m = 0; m < 20; m++) {
        for (var i = 0; i < 50; i++) {
          q.setValue('module$m', 'k$i', i * 1.5);
        }
      }
      await store.save(q);
    }
    final listed = await store.list();
    final rss2 = ProcessInfo.currentRss;

    // ignore: avoid_print
    print(
      'MEM rss0=${rss0 ~/ 1024}KB afterOne=${rss1 ~/ 1024}KB '
      'afterEleven=${rss2 ~/ 1024}KB projectBytes=$bytes '
      'listed=${listed.length}',
    );

    store.dispose();
    await tmp.delete(recursive: true);
  });
}
