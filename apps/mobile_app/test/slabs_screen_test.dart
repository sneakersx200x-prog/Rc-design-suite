import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/slab_screen.dart';

void main() {
  testWidgets('the one slabs screen opens on the panel list', (tester) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SlabScreen()));
    await tester.pumpAndSettle();
    // One screen, and its first tab is every bay in the model.
    expect(find.text('PANELS'), findsWidgets);
    expect(find.textContaining('one-way solid'), findsWidgets);
    // The design tabs are still there, on the same screen.
    for (final t in ['GEOMETRY', 'MATERIALS', 'RESULTS']) {
      expect(find.text(t), findsWidgets);
    }
  });
}
