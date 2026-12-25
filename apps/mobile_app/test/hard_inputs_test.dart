// What a phone actually types, and what a file on a phone actually holds.
//
// He types on an Arabic keyboard, so the digits are ٠١٢٣٤٥٦٧٨٩ and the decimal
// separator is ٫. A project file can be half-written, edited, or come from a
// build that stored something else. Neither may end in a screen that fails.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/number_input.dart';
import 'package:astruct/project_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('numbers as an Arabic keyboard types them', () {
    test('Arabic-Indic digits are read as numbers', () {
      expect(parseNumber('١٢٣'), 123);
      expect(parseNumber('٠'), 0);
      expect(parseNumber('١٢٣٫٤'), 123.4);
      expect(parseNumber('٫٥'), 0.5);
    });

    test('the separators a keypad produces are read as separators', () {
      expect(parseNumber('1,234.5'), 1234.5);
      expect(parseNumber('1,250'), 1250);
      expect(parseNumber('6,5'), 6.5);
      expect(parseNumber('1,250,000'), 1250000);
    });

    test('what is not a number is null, not a throw', () {
      expect(parseNumber(null), isNull);
      expect(parseNumber(''), isNull);
      expect(parseNumber('   '), isNull);
      expect(parseNumber('abc'), isNull);
      expect(parseNumber('-'), isNull);
      expect(parseNumber('٫'), isNull);
      expect(parseNumber('١٢٣٤٥٦٧٨٩٠١٢٣٤٥٦٧٨٩'), isNotNull);
    });

    test('a list splits on both scripts and drops what is not a span', () {
      expect(parseNumberList('5 6 7'), [5, 6, 7]);
      expect(parseNumberList('٥، ٦'), [5, 6]);
      expect(parseNumberList('0 -3 4'), [4]);
      expect(parseNumberList(''), isEmpty);
      expect(parseNumberList(null), isEmpty);
    });
  });

  group('a project file that is not what the app wrote', () {
    late Directory tmp;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('astruct-hard-inputs');
    });

    tearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    test('a half-written file is skipped, not thrown', () async {
      final store = ProjectStore(root: tmp);
      final good = await store.create('سليم');
      await store.flush(good);
      await File('${tmp.path}/broken.json').writeAsString('{"name": "x", "mo');

      final list = await store.list();
      expect(list, isNotEmpty);
      expect(list.any((p) => p.name == 'سليم'), isTrue);
      store.dispose();
    });

    test('a body of the wrong shape is skipped, not thrown', () async {
      final store = ProjectStore(root: tmp);
      await File('${tmp.path}/weird.json').writeAsString('[1, 2, 3]');
      expect(await store.list(), isEmpty);
      store.dispose();
    });
  });
}
