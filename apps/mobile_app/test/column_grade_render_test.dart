@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/design/system/tokens.dart';

import 'app_frame.dart';

// The column sheet at 360, on a project that holds its grades and on one that
// does not. A design on a grade the project never entered is a design for
// another building, so the second shot has to be a refusal that names it.

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAstructTheme(Brightness.light),
      home: const ColumnScreen(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('the column sheet at 360 on the project\'s own 35/460', (
    tester,
  ) async {
    final project = AppState.instance.startProjectIfNone('column grade');
    enterLoads();
    enterCover();
    project.setValue('slab', 'fcu', 35.0);
    project.setValue('slab', 'fy', 460.0);
    await _pump(tester);
    expect(find.textContaining('Not computed'), findsNothing);
    await expectLater(
      find.byType(ColumnScreen),
      matchesGoldenFile('goldens/column_grade_360.png'),
    );
  });

  testWidgets('the column sheet at 360 with the project holding no grade', (
    tester,
  ) async {
    final project = AppState.instance.startProjectIfNone('column no grade');
    enterLoads();
    enterCover();
    // The project is the file's own store, so it may still hold the shot
    // above's grades: clear them, then prove they are gone.
    project.setValue('slab', 'fcu', null);
    project.setValue('slab', 'fy', null);
    expect(project.value<num>('slab', 'fcu'), isNull);
    await _pump(tester);
    // The sheet names the missing grade in the first line it prints: a project
    // with no f_cu is not designed on the app's 30.
    expect(find.textContaining('f_cu is not set'), findsWidgets);
    expect(
      find.textContaining('Nothing on this sheet is a design'),
      findsWidgets,
    );
    await expectLater(
      find.byType(ColumnScreen),
      matchesGoldenFile('goldens/column_no_grade_360.png'),
    );
  });
}
