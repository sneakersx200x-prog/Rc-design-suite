import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/slab_screen.dart';

import 'app_frame.dart';

// REVIEW on the slab sheet is a finding, not a mood: the badge says how many
// panels ask, and the line under the list says which panel asks first and what
// the check found, in its own numbers.

void main() {
  tearDown(() => AppState.instance.project = null);

  Future<void> open(WidgetTester tester, {String? thickness}) async {
    AppState.instance.project = Project(
      name: 'بلاطة رقيقة',
      modules: {
        'model': {
          'xSpans': [5, 5, 5],
          'ySpans': [6, 6],
          'floors': 5,
          'storeyHeightM': 3.1,
        },
        'slab': {
          'fcu': 30,
          'fy': 400,
          'cover': 20,
          'barDia': 10,
          if (thickness != null) 'thickness': double.parse(thickness),
        },
      },
    );
    // The seven loads are his facts now: a project opens without them and the
    // panels refuse with a reason instead of designing on the app's numbers.
    enterLoads();
    tester.view.physicalSize = const Size(360 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(const SlabScreen(), brightness: Brightness.light),
    );
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
  }

  testWidgets('a slab under the thickness Eq 4-82 asks shows REVIEW and why', (
    tester,
  ) async {
    // 60 mm on a 5 by 6 m panel: under the code floor and under the required
    // thickness, so the sheet must not read as a pass.
    await open(tester, thickness: '60');
    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .toList();
    // ignore: avoid_print
    print(
      'TEXTS: ${texts.where((t) => t.contains('mm') || t.contains('S1')).take(8).toList()}',
    );
    expect(texts.where((t) => t.trim() == 'REVIEW'), isNotEmpty);
    final reason = texts.firstWhere(
      (t) => RegExp(r'S\d+: ').hasMatch(t),
      orElse: () => '',
    );
    expect(reason, isNotEmpty, reason: 'the reason names the panel: $texts');
    expect(reason, contains('mm'));
  });

  testWidgets('a panel that carries its thickness is PARTIAL, not REVIEW', (
    tester,
  ) async {
    await open(tester, thickness: '140');
    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .toList();
    // 140 mm carries the thickness, so the sheet is not REVIEW: what is left is
    // the deflection path the app does not compute, which is PARTIAL and says
    // so with the panel's own L/t.
    expect(texts.where((t) => t.trim() == 'REVIEW'), isEmpty);
    expect(texts.where((t) => t.trim() == 'PARTIAL'), isNotEmpty);
    expect(
      texts.firstWhere((t) => t.contains('L/t'), orElse: () => ''),
      isNotEmpty,
    );
  });
}
