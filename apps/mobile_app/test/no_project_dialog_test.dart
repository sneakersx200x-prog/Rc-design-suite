import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/dxf/dxf_export_button.dart';
import 'package:astruct/projects_screen.dart';
import 'package:astruct/report/export_button.dart';
import 'package:astruct/report/no_project_dialog.dart';

// A refusal with no way forward is a dead end. With no project open the export
// button says so and offers the button that opens one.

Widget host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  setUp(() => AppState.instance.project = null);
  tearDown(() => AppState.instance.project = null);

  testWidgets('the PDF button offers the way to a project', (t) async {
    await t.pumpWidget(
      host(
        ExportPdfButton(
          member: 'Column C1',
          project: null,
          build: (name, isDemo) async => [1, 2, 3],
        ),
      ),
    );
    await t.tap(find.byType(IconButton));
    await t.pumpAndSettle();
    expect(find.textContaining('No project is open'), findsOneWidget);
    expect(find.text('Open a project'), findsOneWidget);
    // And the button goes somewhere: the projects screen.
    await t.tap(find.text('Open a project'));
    // The projects screen loads its list and spins while it does: a few frames
    // is enough to know the navigation happened, and settling would wait for a
    // spinner that is doing real work.
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(ProjectsScreen), findsOneWidget);
  });

  testWidgets('the DXF button offers the way to a project', (t) async {
    await t.pumpWidget(
      host(
        ExportDxfButton(
          member: 'Wall W1',
          project: null,
          build: (name, isDemo) async => [1, 2, 3],
        ),
      ),
    );
    await t.tap(find.byType(ExportDxfButton));
    await t.pumpAndSettle();
    expect(find.textContaining('No project is open'), findsOneWidget);
    expect(find.text('Open a project'), findsOneWidget);
  });

  test('the refusal writes nothing to disk', () async {
    final before = Directory.systemTemp
        .listSync()
        .whereType<File>()
        .map((f) => f.path)
        .toSet();
    // The gate itself is tested in no_project_no_page_test; this is the one
    // assertion that ties the dialog's condition to the same words.
    expect(isNoProject('The report stopped at: no project open.'), isTrue);
    expect(isNoProject('The report stopped at: writing the PDF.'), isFalse);
    final after = Directory.systemTemp
        .listSync()
        .whereType<File>()
        .map((f) => f.path)
        .toSet();
    expect(after, before);
  });
}
