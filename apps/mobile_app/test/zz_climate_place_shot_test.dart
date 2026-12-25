@Tags(['diagnostic'])
library;

// The place page, photographed: the governorate picked, the three readings it
// answers, and then the same page after the project was written as a file and
// read back from it.
//
// The second picture is the point. A page that shows Cairo's numbers proves the
// tables were read; only a page that comes back with them after the project was
// closed and reopened proves the pick was saved - and that is the thing that was
// missing before this change, when the wind page kept its inputs in the widget.
//
// The file is written with the bytes the store itself writes, jsonEncode of the
// project's own toJson, and read back through Project.fromJson, which is what
// the store reads with. The store's own write is asynchronous file I/O, and a
// widget test's fake clock never lets that future complete, so the round trip is
// made here with the same encoder and the same reader rather than with the
// store's timer in the middle.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/climate_project.dart';
import 'package:astruct/climate_screen.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

Future<void> _load(String family, String path) async {
  final file = File(path);
  if (!file.existsSync()) return;
  final loader = FontLoader(family);
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

Future<void> _shot(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('shot')),
  );
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  });
  Directory('/downloads').createSync(recursive: true);
  File('/downloads/$name.png').writeAsBytesSync(bytes!);
}

Widget _page() => RepaintBoundary(
  key: const ValueKey('shot'),
  child: appFrame(const ClimateScreen()),
);

void main() {
  setUpAll(() async {
    await _load('Manrope', 'assets/fonts/Manrope.ttf');
    await _load('NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf');
  });

  testWidgets('the place page: Cairo, then the same page reopened', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final project = Project(name: 'render');
    project.modules['app'] = {'language': 'ar', 'theme': 'dark'};
    AppState.instance.project = project;

    await tester.pumpWidget(_page());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // The pick, through the screen: the governorate field, the search, the row.
    await tester.tap(find.text('المحافظة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField).first, 'القاهرة');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('القاهرة').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // What the tables answered, asserted before the picture is taken: the
    // basic wind speed of table (7-1) and the seismic zone of table (8-2-b).
    expect(find.textContaining('33 m/s'), findsWidgets);
    expect(find.textContaining('table (7-1)'), findsWidgets);
    expect(find.textContaining('table (8-2-b)'), findsWidgets);
    expect(find.textContaining('0.150'), findsWidgets);

    final saved = project.modules['climate']?['input'] as String?;
    expect(saved, isNotNull);
    expect(saved, contains('القاهرة'));

    await _shot(tester, 'climate-cairo');

    // The project written to a file, the page closed, the file read back.
    final dir = Directory.systemTemp.createTempSync('climate-project');
    final file = File('${dir.path}/${project.fileName}');
    file.writeAsStringSync(jsonEncode(project.toJson()));
    expect(file.existsSync(), isTrue);

    AppState.instance.project = null;
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    final reopened = Project.fromJson(
      jsonDecode(file.readAsStringSync()) as Map<String, dynamic>,
    );
    AppState.instance.project = reopened;
    await tester.pumpWidget(_page());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // The same numbers, out of the file: the governorate came back, the wind
    // speed came back with it, and the seismic zone did too.
    expect(find.text('القاهرة'), findsWidgets);
    expect(find.textContaining('33 m/s'), findsWidgets);
    expect(find.textContaining('table (8-2-b)'), findsWidgets);
    expect(find.textContaining('0.150'), findsWidgets);

    await _shot(tester, 'climate-cairo-reopened');
  });

  testWidgets('the place page: a governorate table (7-1) prints no row for', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final project = Project(name: 'render');
    project.modules['app'] = {'language': 'ar', 'theme': 'dark'};
    project.modules['climate'] = {
      kClimateInputKey: encodeClimateInput(
        const ClimateInput(governorate: 'المنوفية'),
      ),
    };
    AppState.instance.project = project;

    await tester.pumpWidget(_page());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // The named gap, not an empty field: the table is named, the clause that
    // covers the gap is named, and the printed rows are offered as the choice.
    expect(find.textContaining('مفيش سطر'), findsWidgets);
    expect(find.textContaining('7-4-2'), findsWidgets);

    await _shot(tester, 'climate-no-row');
  });
}
