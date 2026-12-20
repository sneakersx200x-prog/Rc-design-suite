import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monsha/slabs_screen.dart';

void main() {
  testWidgets('the slabs screen lists every panel and designs the one-way ones', (tester) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SlabsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('PANELS'), findsWidgets);
    expect(find.textContaining('one-way solid'), findsWidgets);
  });
}
