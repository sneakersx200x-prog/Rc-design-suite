import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/beams_screen.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/frame_loads_screen.dart';
import 'package:astruct/design/home_premium.dart';
import 'app_frame.dart';
import 'support/memory_store.dart';

void main() {
  test('line names', () {
    final m = BuildingModel();
    debugPrint('LINES: ${m.beamLines.map((l) => l.name).join(" | ")}');
  });
  testWidgets('texts on beams and frame loads', (t) async {
    AppState.instance.store = MemoryStore();
    AppState.instance.startProjectIfNone('probe');
    enterSurvey(); enterCover(); enterLoads();
    t.view.physicalSize = const Size(1080, 2600);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(appFrame(const BeamsScreen()));
    await t.pumpAndSettle();
    final texts = t.widgetList<Text>(find.byType(Text)).map((w) => w.data ?? '').where((s) => s.isNotEmpty).toList();
    debugPrint('BEAMS: ${texts.take(40).join(" ~ ")}');
    await t.pumpWidget(appFrame(const FrameLoadsScreen()));
    await t.pumpAndSettle();
    final t2 = t.widgetList<Text>(find.byType(Text)).map((w) => w.data ?? '').where((s) => s.isNotEmpty).toList();
    debugPrint('FRAMELOADS: ${t2.take(40).join(" ~ ")}');
  });
}
