import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/bar_schedules_screen.dart';
import 'package:astruct/eval/workbook_service.dart';
import 'package:astruct/eval/workbook_source.dart';

import 'app_frame.dart';

void main() {
  testWidgets('bar schedules on b498', (tester) async {
    await tester.runAsync(
      () => WorkbookFiles.open('/downloads/b498-153735a0-353aeb56.xlsx'),
    );
    WorkbookService.filePath = '/downloads/b498-153735a0-353aeb56.xlsx';
    addTearDown(() {
      WorkbookService.clear();
      WorkbookService.filePath = null;
    });
    tester.view.physicalSize = const Size(1080, 3400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const BarSchedulesScreen()));
    await tester.pumpAndSettle();
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 40));
    }
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Footings').first,
      600,
      maxScrolls: 200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -120));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/x_sched_b498.png'),
    );
  });
}
