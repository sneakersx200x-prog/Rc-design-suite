import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/loads_engine.dart';
import 'package:astruct/slab_screen.dart';

/// 6-2-1-1-1 p.6-3: the slab is designed on the greater of the clear span plus
/// the slab thickness and 1.05 times the clear span, capped at centre to
/// centre. This checks the screen actually designs on that number and not on
/// the grid line it opens with.
void main() {
  testWidgets('a 5.0 by 6.0 panel is designed on 4.725, not on 5.000', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    AppState.instance.project = Project(name: 'P');
    AppState.instance.touch('slab', 'fcu', 30.0);
    AppState.instance.touch('slab', 'fy', 400.0);
    AppState.instance.touch('slab', 'cover', 25.0);
    AppState.instance.touch('slab', 'barDia', 12.0);
    // A load, or the screen designs nothing and there is no span to read.
    referenceInputs.forEach(AppState.instance.setLoad);

    await tester.pumpWidget(const MaterialApp(home: SlabScreen()));
    await tester.pumpAndSettle();

    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .toList();
    final spans = texts.where((s) => s.contains('L_eff')).toList();
    expect(spans, isNotEmpty, reason: texts.join(' | '));

    // clear 4.500, t 0.140 -> clear + t = 4.640; 1.05 x clear = 4.725; the
    // centre-to-centre cap is 5.000 and does not bind.
    final m = RegExp(r'([0-9.]+)').firstMatch(spans.first)!;
    final value = double.parse(m.group(1)!);
    expect(value, closeTo(4.725, 0.002));
    // The direction is the clause's: the effective span comes down from centre
    // to centre and can never go up.
    expect(value, lessThan(5.000));
  });
}
