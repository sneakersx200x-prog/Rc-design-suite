import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/dxf/stair_sheet.dart';
import 'package:astruct/stairs_project.dart';

import 'dxf_guard.dart';

void main() {
  test('s09', () {
    final p = StairsProject.shared;
    final d = stairSheetDxf(
      detail: p.detail,
      projectName: 'T',
      levelNote: '3.100 m',
      coverNote: '25 mm',
      date: DateTime(2026, 12, 23),
    );
    File('/tmp/astruct-dxf/sheet-S09.dxf').writeAsStringSync(d.toDxf());
    final probs = sheetProblems(d.toDxf());
    print('PROBLEMS ${probs.length}');
    for (final x in probs.take(12)) {
      print('P $x');
    }
  });
}
