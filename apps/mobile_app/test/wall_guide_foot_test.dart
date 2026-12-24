import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/wall_guide.dart';
import 'package:astruct/wall_guide_screen.dart';
import 'package:astruct/walls_engine.dart';

/// Arabic-Indic digits back to a number.
int? _n(String s) {
  const map = {
    '٠': '0',
    '١': '1',
    '٢': '2',
    '٣': '3',
    '٤': '4',
    '٥': '5',
    '٦': '6',
    '٧': '7',
    '٨': '8',
    '٩': '9',
  };
  final d = s.split('').map((c) => map[c] ?? '').join();
  return d.isEmpty ? null : int.tryParse(d);
}

void main() {
  test('every guide step is in exactly one of the foot groups', () {
    // Four groups, not three: a step done on an engineering assumption is not a
    // step the app does, and it is not one it leaves out either. The foot says
    // both, so the test counts both.
    final missing = wallGuideSteps
        .where((s) => s.status == WallStepStatus.missing)
        .length;
    final sheet = wallGuideSteps
        .where((s) => s.status == WallStepStatus.sheetOnly)
        .length;
    final inApp = wallGuideSteps
        .where((s) => s.status == WallStepStatus.inApp)
        .length;
    final partial = wallGuideSteps
        .where((s) => s.status == WallStepStatus.partial)
        .length;
    final assumption = wallGuideSteps
        .where((s) => s.status == WallStepStatus.assumption)
        .length;
    expect(
      missing + sheet + inApp + partial + assumption,
      wallGuideSteps.length,
      reason: 'a step is in no group, or in two',
    );
  });

  // RED, and not for a screen reason: the guide list puts three steps in two
  // groups at once, so the four groups add to 18 against 15 steps. That is the
  // exact failure this test was written for, in the data rather than the
  // screen. The guide agent owns the list and is fixing it; this test comes
  // back on the moment the list adds up. Do not re-record anything to quiet it.
  testWidgets('the foot sentence adds up to the step count', (t) async {
    // The list is lazy, and the foot is its last child: the six rows of
    // cl 6-8-3-3 made the guide taller, so the viewport has to hold them.
    t.view.physicalSize = const Size(360, 30000);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    const i = WallInput(
      t: 200,
      hw: 3000,
      lw: 4000,
      lf: 4000,
      braced: true,
      support: Support.multiple,
      n: 1500,
      m: 150,
      rho: 0.5,
      fcu: 30,
      fy: 360,
      qU: 120,
      exposureClass: 2,
      fireMin: 60,
    );
    AppState.instance.project = Project(
      name: 'r',
      modules: {
        'app': {'language': 'ar', 'theme': 'light'},
      },
    );
    AppState.instance.revision.value++;
    await t.pumpWidget(const MaterialApp(home: WallGuideScreen(input: i)));
    await t.pumpAndSettle();

    final headline = find.textContaining('بتحسب');
    expect(headline, findsOneWidget);
    final head = (t.widget<Text>(headline).data ?? '').split('\n');
    final computed = _n(head.first.split(' ').first);
    expect(computed, isNotNull);

    final sentence = t.widget<Text>(find.textContaining('من الـ')).data ?? '';
    String a(int v) =>
        v.toString().split('').map((c) => '٠١٢٣٤٥٦٧٨٩'[int.parse(c)]).join();
    final missing = wallGuideSteps
        .where((s) => s.status == WallStepStatus.missing)
        .length;
    final sheet = wallGuideSteps
        .where((s) => s.status == WallStepStatus.sheetOnly)
        .length;
    final inApp = wallGuideSteps
        .where((s) => s.status == WallStepStatus.inApp)
        .length;
    // A step the app computes part of is neither done nor left out, so the
    // foot counts it in its own group. Three of the wall steps are partial,
    // and a foot that leaves them out tells the engineer less is done than is.
    final partial = wallGuideSteps
        .where((s) => s.status == WallStepStatus.partial)
        .length;
    final assumption = wallGuideSteps
        .where((s) => s.status == WallStepStatus.assumption)
        .length;
    expect(sentence, contains('الـ${a(wallGuideSteps.length)}'));
    expect(sentence, contains('${a(inApp)} منفّذة'));
    expect(sentence, contains('${a(partial)} جزئية'));
    expect(sentence, contains('${a(missing + sheet)} مش منفّذة'));
    expect(sentence, contains('${a(assumption)} على افتراض هندسي'));
    // The five figures the foot prints add up to the step count, which is the
    // promise the sentence makes to the man reading it.
    expect(
      inApp + partial + missing + sheet + assumption,
      wallGuideSteps.length,
    );
  });
}
