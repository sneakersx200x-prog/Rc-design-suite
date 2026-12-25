import 'package:astruct/design/app_bottom_bar.dart';
import 'package:astruct/design/module_drawer.dart';
import 'package:astruct/design/modules_page.dart';
import 'package:astruct/new_project_screen.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';
import 'package:astruct/tools_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_frame.dart';

void main() {
  final pages = <Widget>[
    const ToolsScreen(),
    const NewProjectScreen(),
    const ModulesPage(),
    PlanEditorScreen(initial: PlanDoc.empty),
  ];
  for (final page in pages) {
    testWidgets('${page.runtimeType} carries the bar and the shared drawer', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(appFrame(page, language: 'ar'));
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomBar), findsOneWidget);
      expect(find.byKey(const ValueKey('bar-project-data')), findsOneWidget);
      expect(find.byType(ModuleDrawerPanel), findsNothing);
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      expect(find.byType(ModuleDrawerPanel), findsOneWidget);
      await tester.tapAt(const Offset(340, 400));
      await tester.pumpAndSettle();
      expect(find.byType(ModuleDrawerPanel), findsNothing);
    });
  }

  testWidgets('a project draft stays on screen when its drawer closes', (
    tester,
  ) async {
    await tester.pumpWidget(appFrame(const NewProjectScreen(), language: 'en'));
    await tester.pumpAndSettle();
    final name = find.byType(EditableText).first;
    await tester.enterText(name, 'Draft name');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(550, 200));
    await tester.pumpAndSettle();
    expect(find.text('Draft name'), findsOneWidget);
  });
}
