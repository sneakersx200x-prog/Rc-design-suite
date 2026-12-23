import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/eval/workbook_service.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/footing_workbook.dart';
import 'package:astruct/eval/workbook_source.dart';

import 'app_frame.dart';

void main() {
  testWidgets('footings on b498, both panels', (tester) async {
    WorkbookService.filePath = '/downloads/b498-153735a0-353aeb56.xlsx';
    await tester.runAsync(
      () => WorkbookFiles.open('/downloads/b498-153735a0-353aeb56.xlsx'),
    );
    addTearDown(() {
      WorkbookService.clear();
      WorkbookService.filePath = null;
    });
    await tester.runAsync(() => footingsFromWorkbook());
    tester.view.physicalSize = const Size(1080, 4600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const FootingScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DETAIL'));
    await tester.pumpAndSettle();
    // The stored-values panel loads on its own; give it the microtasks it needs.
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 40));
    }
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/footing_wiring_b498.png'),
    );
  });

  testWidgets('footings with no file', (tester) async {
    WorkbookService.clear();
    WorkbookService.filePath = null;
    tester.view.physicalSize = const Size(1080, 2000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appFrame(const FootingScreen()));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/footing_wiring_nofile.png'),
    );
  });
}
