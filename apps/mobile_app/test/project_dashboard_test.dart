import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/element_status.dart';
import 'package:astruct/design/project_dashboard.dart';
import 'package:astruct/design/project_data_screen.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';
import 'full_project_fixture.dart';

void main() {
  tearDown(() {
    AppState.instance.project = null;
    clearFullProject();
  });

  test(
    'every figure is a number the engines produced, or names its missing input',
    () {
      installFullProject();
      final facts = DashboardFacts.of();
      expect(facts.figures, hasLength(6));
      for (final f in facts.figures) {
        if (f.value == null) {
          expect(
            f.missing,
            isNotNull,
            reason: '${f.name} must name what it waits for',
          );
        } else {
          expect(f.value, greaterThan(0), reason: f.name);
        }
      }
      expect(facts.planAreaM2, greaterThan(0));
      expect(
        facts.checks,
        isNotEmpty,
        reason: 'the footings design gives the checks',
      );
    },
  );

  test('a project with nothing designed says so instead of printing zeros', () {
    AppState.instance.project = Project(name: 'empty', modules: const {});
    final facts = DashboardFacts.of();
    for (final f in facts.figures) {
      expect(f.value, isNull, reason: f.name);
      expect(f.missing, isNotNull, reason: '${f.name} names its missing input');
    }
    expect(facts.checks, isEmpty);
  });

  test('changing the floor count moves the quantities', () {
    installFullProject();
    final three = DashboardFacts.of();
    final cement = three.figures.firstWhere((f) => f.name == 'Cement').value;
    final bricks = three.figures.firstWhere((f) => f.name == 'Bricks').value;
    expect(cement, isNotNull);
    expect(bricks, isNotNull);
    AppState.instance.touch('model', 'floors', 6);
    final six = DashboardFacts.of();
    final cementSix = six.figures.firstWhere((f) => f.name == 'Cement').value;
    final bricksSix = six.figures.firstWhere((f) => f.name == 'Bricks').value;
    expect(six.floors, 6);
    expect(cementSix, greaterThan(cement!));
    expect(bricksSix, greaterThan(bricks!));
  });

  testWidgets(
    'the project data sheet opens on the dashboard, and a missing design says so',
    (t) async {
      AppState.instance.project = Project(
        name: 'Empty project',
        modules: const {},
      );
      t.view.physicalSize = const Size(360, 1200);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        appFrame(
          const ProjectDataScreen(),
          brightness: Brightness.dark,
          language: 'ar',
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(ProjectDashboard), findsOneWidget);
      expect(find.text(tr('Structural plan')), findsOneWidget);
      expect(find.textContaining(tr('not computed')), findsWidgets);
      expect(find.text(tr('No saved plan')), findsOneWidget);
    },
  );

  test('a check over its limit is a fail and says so', () {
    const pass = DashboardCheck(name: 'F1', detail: '', value: 0.5, limit: 1);
    const fail = DashboardCheck(name: 'F2', detail: '', value: 1.4, limit: 1);
    expect(pass.state, ElementStatus.working);
    expect(fail.state, ElementStatus.fail);
  });
}
