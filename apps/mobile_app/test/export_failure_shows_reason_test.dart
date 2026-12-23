import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/report/export_button.dart';
import 'package:astruct/report/report_action.dart';

// When the report fails on his phone, the words on screen are the only evidence
// there is. They have to name the step, the path and what the platform said,
// and they have to stay until he closes them so he can send them.
void main() {
  // The gate refuses a page with no project before the build is ever called,
  // and this test is about the build failing: the project is open here, so the
  // failure the test plants is the one that reaches the screen.
  setUp(() {
    AppState.instance.project = Project(name: 'فيلا', modules: {});
  });
  tearDown(() {
    AppState.instance.project = null;
  });

  testWidgets('a failed export names its step on screen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            actions: [
              ExportPdfButton(
                member: 'slab',
                project: 'فيلا',
                build: (_, _) async => throw ReportFailure(
                  'building the page',
                  'slab - فيلا.pdf',
                  'FileSystemException: no space left on device',
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.picture_as_pdf_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('The report could not be made'), findsOneWidget);
    final text =
        tester.widget<SelectableText>(find.byType(SelectableText)).data ?? '';
    expect(text, contains('building the page'));
    expect(text, contains('slab - فيلا.pdf'));
    expect(text, contains('no space left on device'));

    // It stays until he closes it.
    expect(find.text('Close'), findsOneWidget);
  });
}
