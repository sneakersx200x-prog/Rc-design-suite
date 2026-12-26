import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/punching_screen.dart';
import 'app_frame.dart';
import 'small_project_fixture.dart';

void main() {
  testWidgets('small project', (t) async {
    installSmallProject();
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(appFrame(const PunchingScreen(), language: 'ar'));
    await t.pump();
    // ignore: avoid_print
    print('PROBE columns=${AppState.instance.model.columns.length}');
    final f = find.textContaining('من السلسلة');
    // ignore: avoid_print
    print('PROBE chain rows found=${f.evaluate().length}');
  });
}
