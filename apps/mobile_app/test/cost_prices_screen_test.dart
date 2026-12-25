// The prices screen: six fields, one per material, and the number he types is
// the number the card behind it reads.
//
// This test is the row's proof in tool/capabilities.tsv, so it imports the
// screen itself: a namesake would prove nothing.

import 'package:astruct/materials/cost_prices_screen.dart';
import 'package:astruct/materials/material_cost.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the prices screen opens on a field for each material', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: CostPricesScreen()));
    await tester.pumpAndSettle();

    // One field per material, and nothing fewer: a material with no field is a
    // material he cannot price.
    expect(find.byType(TextField), findsNWidgets(CostItem.values.length));

    // A price typed is a price held: the field keeps what he wrote, and the
    // screen does not throw on the way.
    await tester.enterText(find.byType(TextField).first, '1800');
    await tester.pump();
    expect(find.text('1800'), findsOneWidget);

    // And it can be cleared back to empty, which is "not entered" rather than
    // a zero.
    await tester.enterText(find.byType(TextField).first, '');
    await tester.pump();
    expect(find.text('1800'), findsNothing);
  });
}
