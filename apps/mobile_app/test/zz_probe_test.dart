import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/influence/influence_screen.dart';

import 'app_frame.dart';

String dump(WidgetTester t) {
  final out = <String>[];
  for (final e in t.widgetList<Text>(find.byType(Text))) {
    final s = e.data;
    if (s != null && s.trim().isNotEmpty) out.add(s);
  }
  return out.join(' | ');
}

void main() {
  testWidgets('probe influence screen numbers', (t) async {
    t.view.physicalSize = const Size(1080, 2400 * 3);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(appFrame(const InfluenceScreen()));
    await t.pump(const Duration(seconds: 1));
    print('=== DEFAULT TAB TEXT ===');
    print(dump(t));

    final three = find.text('three spans');
    if (three.evaluate().isNotEmpty) {
      await t.tap(three.first);
      await t.pump(const Duration(seconds: 1));
      print('=== THREE SPANS ===');
      print(dump(t));
    }
    final frame = find.text('frame');
    if (frame.evaluate().isNotEmpty) {
      await t.tap(frame.first);
      await t.pump(const Duration(seconds: 1));
      print('=== FRAME TAB ===');
      print(dump(t));
    }
    await t.pump(const Duration(seconds: 2));
  });
}
