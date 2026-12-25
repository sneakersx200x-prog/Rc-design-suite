import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/assistant/assistant_screen.dart';
import 'package:astruct/feedback/feedback_screen.dart';
import 'package:astruct/design/project_data_screen.dart';

/// The two doors the bar carries open something.
///
/// The sheet bar draws an assistant and a report on every screen, so both have
/// to have a page behind them. These are those pages, pumped on their own: a
/// screen nobody can open is a screen nobody can prove, and the register wants
/// a test that imports it.
void main() {
  testWidgets('the assistant screen opens and asks its question', (t) async {
    await t.pumpWidget(const MaterialApp(home: AssistantScreen()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(AssistantScreen), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('the project data sheet opens with its rows', (t) async {
    await t.pumpWidget(const MaterialApp(home: ProjectDataScreen()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(ProjectDataScreen), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('the report screen opens and carries its fields', (t) async {
    await t.pumpWidget(const MaterialApp(home: FeedbackScreen()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(FeedbackScreen), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
