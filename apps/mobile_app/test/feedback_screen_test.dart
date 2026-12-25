// The report page opens.
//
// Nothing leaves the phone: the page is the record of what this phone has
// reported, and it opens on an empty one instead of a blank sheet.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/feedback/feedback_screen.dart';

void main() {
  testWidgets('the report page opens', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FeedbackScreen()));
    await tester.pump();
    expect(find.byType(FeedbackScreen), findsOneWidget);
  });
}
