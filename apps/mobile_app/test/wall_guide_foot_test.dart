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
    final missing = wallGuideSteps
        .where((s) => s.status == WallStepStatus.missing)
        .length;
    final sheet = wallGuideSteps
        .where((s) => s.status == WallStepStatus.sheetOnly)
        .length;
    final inApp = wallGuideSteps
        .where((s) => s.status == WallStepStatus.inApp)
        .length;
    expect(missing + sheet + inApp, wallGuideSteps.length);
  });

  testWidgets('the foot sentence adds up to the step count', (t) async {
    t.view.physicalSize = const Size(360, 14000);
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
    expect(sentence, contains('الـ${a(wallGuideSteps.length)}'));
    expect(sentence, contains('${a(missing)} مفيش لها خانة'));
    expect(sentence, contains('و${a(sheet)} الشيت بيحسبها'));
    expect(sentence, contains('و${a(inApp)} منفّذة في التطبيق'));
    expect(missing + sheet + inApp, wallGuideSteps.length);
    expect(computed, wallGuideSteps.length);
  });
}
