@Tags(['diagnostic'])
library;

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/column_brace_checklist.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

Future<void> _load(String family, String path) async {
  final file = File(path);
  if (!file.existsSync()) return;
  final loader = FontLoader(family);
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _load('Manrope', 'assets/fonts/Manrope.ttf');
    await _load('NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf');
  });

  Future<void> shot(WidgetTester tester, String name) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('shot')),
    );
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    Directory('/downloads').createSync(recursive: true);
    File('/downloads/$name').writeAsBytesSync(bytes!);
  }

  Future<void> pumpIt(WidgetTester tester, ColumnsConfig config) async {
    tester.view.physicalSize = const Size(360, 620);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('shot'),
        child: appFrame(
          Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: ColumnBraceChecklist(config: config, onChanged: (_, _) {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // The tile opens on a tap: the state is in the header, the five
    // conditions are behind it.
    await tester.tap(find.byType(ExpansionTile));
    await tester.pumpAndSettle();
  }

  testWidgets('nothing confirmed, Arabic', (tester) async {
    AppState.instance.project = Project(
      name: 'render',
      modules: {
        'app': {'language': 'ar', 'theme': 'dark'},
      },
    );
    await pumpIt(tester, const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400));
    expect(find.text('توزيع متماثل تقريبا في المسقط'), findsOneWidget);
    expect(find.text('مفيش شرط متأكد - حدود غير المقيد'), findsOneWidget);
    await shot(tester, 'brace-checklist-none.png');
  });

  testWidgets('four of five, Arabic', (tester) async {
    AppState.instance.project = Project(
      name: 'render',
      modules: {
        'app': {'language': 'ar', 'theme': 'dark'},
      },
    );
    await pumpIt(
      tester,
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, 
        fcu: 30,
        fy: 400,
        braceWallsConcrete: true,
        braceSymmetric: true,
        braceNoLargeOpenings: true,
        braceNoSuddenStiffness: true,
      ),
    );
    expect(find.textContaining('لسه مفتوح'), findsOneWidget);
    expect(find.textContaining('انتظام الأحمال'), findsNWidgets(2));
    await shot(tester, 'brace-checklist-four.png');
  });

  testWidgets('all five, Arabic', (tester) async {
    AppState.instance.project = Project(
      name: 'render',
      modules: {
        'app': {'language': 'ar', 'theme': 'dark'},
      },
    );
    await pumpIt(
      tester,
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, 
        fcu: 30,
        fy: 400,
        braceWallsConcrete: true,
        braceSymmetric: true,
        braceNoLargeOpenings: true,
        braceNoSuddenStiffness: true,
        braceUniformLoads: true,
      ),
    );
    expect(find.textContaining('لسه مفتوح'), findsNothing);
    await shot(tester, 'brace-checklist-all.png');
  });
}
