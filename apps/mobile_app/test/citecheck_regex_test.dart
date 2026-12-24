import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The citation checker is the thing that decides whether a number in this app
// is a claim. It read 2-1-2 out of 6-2-1-2 and 5-3-6 out of 6-5-3-6, so ten
// numbers on its pending list were tails of longer numbers and did not exist in
// the tree at all. A checker that invents the numbers it then reports is worse
// than no checker, so the cases are pinned here and run through the real tool.

ProcessResult _run(List<String> args) =>
    Process.runSync('python3', ['tool/citecheck.py', ...args]);

void main() {
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('citecheck');
    Directory('${dir.path}/lib').createSync();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  List<String> unread(String code) {
    File('${dir.path}/lib/x.dart').writeAsStringSync(code);
    final allow = File('${dir.path}/citations.txt')
      ..writeAsStringSync('# verified\n4-2-2-3\n');
    // The tool asks every file that cites to declare which code it cites, and
    // a file it does not know is an error rather than a default. This tree is
    // one file, so it declares it: ECP 203.
    final codes = File('${dir.path}/codes.txt')
      ..writeAsStringSync('${dir.path}/lib/x.dart 203\n');
    final r = _run([
      '--root',
      '${dir.path}/lib',
      '--allow',
      allow.path,
      '--codes',
      codes.path,
      '--baseline',
      '${dir.path}/baseline.txt',
    ]);
    return r.stdout
        .toString()
        .split('\n')
        .where((l) => l.contains('UNREAD'))
        .map((l) => l.split(RegExp(r'\s+'))[3])
        .toList();
  }

  test('a number inside a longer number is not a citation', () {
    // The tail of each of these was read as a clause of its own.
    expect(unread('// clause 6-2-1-2 decides\n'), isNot(contains('2-1-2')));
    expect(unread('// clause 6-2-1-2 decides\n'), contains('6-2-1-2'));
    expect(
      unread('// 6-5-3-6 p 6-64 gives the shear\n'),
      isNot(contains('5-3-6')),
    );
    expect(
      unread('// 6-2-5-6 is the exact method\n'),
      isNot(contains('2-5-6')),
    );
    expect(unread('// 6-3-1-2-6 is table 6-1\n'), isNot(contains('3-1-2-6')));
  });

  test('a page is not a clause', () {
    expect(unread('// read on pages 6-64 to 6-68\n'), isEmpty);
    expect(unread('// the heading on p.6-80\n'), isEmpty);
    expect(unread('// Eq 4-71-b gives the cracking moment\n'), isEmpty);
  });
}
