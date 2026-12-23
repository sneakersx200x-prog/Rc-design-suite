// Selection behaviour on the footings screen: the section drawing and the
// detail card are both derived from the selected footing's result, and the
// screen opens on the footing that uses most of the allowable soil pressure.
// The list is its own tab; tapping a row opens the detail.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/footing_drawings.dart';
import 'package:astruct/design/sheet_scaffold.dart';
import 'package:astruct/eval/workbook_service.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/footing_workbook.dart';
import 'package:astruct/footing_screen.dart';

/// The footing the DETAIL tab says it is showing, read from its section label.
String _detailCode(WidgetTester tester) {
  final label = tester
      .widgetList<SectionLabel>(find.byType(SectionLabel))
      .firstWhere((l) => l.text == 'SECTION');
  return label.trailing ?? '';
}

double _drawnB(WidgetTester tester) => tester
    .widget<FootingSectionDrawing>(find.byType(FootingSectionDrawing))
    .sizeBM;

Future<void> _loadManrope() async {
  final file = File('assets/fonts/Manrope.ttf');
  if (!file.existsSync()) return;
  final loader = FontLoader('Manrope');
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

const _file = '/downloads/b498-153735a0-353aeb56.xlsx';

void main() {
  setUpAll(_loadManrope);

  // The screen designs from the open workbook now, so the test opens one and
  // takes its expectations from the same loader the screen uses.
  setUp(() => WorkbookService.filePath = _file);
  tearDown(() {
    WorkbookService.clear();
    WorkbookService.filePath = null;
  });

  Future<FootingsDesign> fileDesign(WidgetTester tester) async {
    final fromFile = await tester.runAsync(footingsFromWorkbook);
    return FootingsDesign(const FootingsConfig(), fromFile!.inputs);
  }

  testWidgets('opens on the governing footing and follows a tap', (
    tester,
  ) async {
    final design = await fileDesign(tester);
    final worst = design.results.reduce(
      (a, b) => a.utilisation >= b.utilisation ? a : b,
    );

    tester.view.physicalSize = const Size(1080, 5400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: FootingScreen()));
    await tester.pumpAndSettle();

    expect(find.text(worst.code), findsOneWidget);

    await tester.tap(find.text(worst.code));
    await tester.pumpAndSettle();
    expect(_detailCode(tester), worst.code);
    expect(_drawnB(tester), worst.sizeBM);

    final other = design.results.firstWhere((f) => f.code != worst.code);
    await tester.tap(find.text('FOOTINGS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(other.code));
    await tester.pumpAndSettle();

    expect(_detailCode(tester), other.code);
    expect(_drawnB(tester), other.sizeBM);
  });

  testWidgets('the detail card names the selected footing', (tester) async {
    final design = await fileDesign(tester);
    final target = design.results[2];

    tester.view.physicalSize = const Size(1080, 5400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: FootingScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text(target.code));
    await tester.pumpAndSettle();

    expect(_detailCode(tester), target.code);
    await tester.scrollUntilVisible(
      find.text('BEARING'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('BEARING'), findsOneWidget);
  });

  testWidgets('with no workbook open it says so and designs nothing', (
    tester,
  ) async {
    WorkbookService.clear();
    WorkbookService.filePath = null;
    tester.view.physicalSize = const Size(1080, 5400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: FootingScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('مفيش ملف مفتوح'), findsOneWidget);
    expect(find.byType(FootingSectionDrawing), findsNothing);
  });
}
