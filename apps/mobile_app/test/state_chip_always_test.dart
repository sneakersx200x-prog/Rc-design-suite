// A screen always says where it stands.
//
// The chip was hidden when the screen had no word, and a page with no chip
// reads as a page with nothing to report: "not checked" and "checked and fine"
// looked the same. The chip is always there now, and a missing word prints as
// the state it is.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/sheet_scaffold.dart';

void main() {
  testWidgets('a sheet with no state word still shows a chip', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SheetScaffold(
          title: 'No state',
          subtitle: 'OWN DESIGN',
          tabs: const ['ONE'],
          tabIndex: 0,
          onTab: (_) {},
          children: const [SizedBox(height: 10)],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(StateChip), findsOneWidget);
  });
}
