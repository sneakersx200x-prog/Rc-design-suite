import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/dxf/dxf_set_app.dart';
import 'package:astruct/combined_footing_project.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/pile_cap_project.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/stairs_project.dart';

import 'dxf_guard.dart';
import 'schedule_materials_fixture.dart';

// A footing is sized on the soil report's capacity, so a project without one has no footings.
void enterProjectValues() {
  final project = AppState.instance.startProjectIfNone('dxf app set');
  putHisLoads(project);
  project.setValue('slab', 'fcu', 30.0);
  project.setValue('slab', 'fy', 400.0);
  // The aggregate the bar schedule counts its rows on. Without it every beam
  // line has a schedule with no counted row, and the set leaves the line out
  // rather than drawing a call nobody produced - which is right, and is why a
  // project that has entered its numbers has to enter this one too.
  project.setValue('cover', 'aggregateSize', 20.0);
  AppState.instance.reseedFootingsFromChain();
  FootingsProject.shared
    ..setAllowableBearing(250)
    ..setFoundingDepth(1.5);
  FootingsProject.shared.setMaterials(fcu: 30, fy: 400);
  FootingsProject.shared.setServiceRatio(serviceRatioFromAppState());
  AppState.instance.saveFootings();
}

// The set the app's own button makes: the project that is open, every element
// the engines design, one DXF. It is built here and then put through the same
// checks every other sheet passes, because the set is the file the man actually
// sends, and a set is where a single element's small overlap becomes unreadable.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-dxf-set');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
    FootingsProject.resetShared();
    PileCapProject.resetShared();
    CombinedFootingProject.resetShared();
    StairsProject.resetShared();
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
    AppState.instance.store = ProjectStore();
    AppState.instance.project = null;
  });

  /// The demo model designs its columns, beams, footings and walls, and the
  /// slabs wait for numbers a project has to set: the set says that by leaving
  /// them out, not by printing a page built from constants.
  test('the app set carries the elements the engines design', () {
    enterProjectValues();
    final set = appDxfSet(date: DateTime(2026, 12, 23));
    final names = set.members.map((m) => m.name).toList();
    expect(names.where((n) => n.startsWith('Column ')), hasLength(24));
    expect(names.where((n) => n.startsWith('Beam ')), hasLength(7));
    expect(names.where((n) => n.startsWith('Footing ')), hasLength(12));
    // The four demo walls are no longer drawn on his set: a wall he never
    // entered is not his building, and the gate that took the demo walls off
    // the printed pages took them off the DXF set in the same commit.
    expect(names.where((n) => n.startsWith('Wall ')), isEmpty);
    expect(slabSettingsFromAppState().complete, isFalse);
    expect(names.where((n) => n.startsWith('Slab ')), isEmpty);
  });

  test('a project that sets its slab numbers gets its six slabs', () {
    AppState.instance.project = Project(
      name: 'slab project',
      modules: {
        'slab': {
          'fcu': 30,
          'fy': 400,
          'cover': 20,
          'barDia': 10,
          'thickness': 180,
        },
        // The slabs are designed on the project's loads, and the design load is
        // their own factored result: a project with no loads has none, and no
        // slab is designed from a number nobody entered.
        'loads': {
          'gConc': 25,
          'finishes': 1.995,
          'plaster': 0.4,
          'partitions': 1,
          'extra': 0,
          'roofFinishes': 2,
          'live': 2,
          'roofLive': 2,
        },
      },
    );
    final names = appDxfSet(date: DateTime(2026, 12, 23)).members
        .map((m) => m.name)
        .where((n) => n.startsWith('Slab '))
        .toList();
    expect(names, hasLength(6));
    AppState.instance.project = null;
  });

  test('the cap, the footing and the stair join the set once they are set', () {
    // A shared project carries the previous test's footing: this test opens on
    // the starter one, or its first expectation is about another test's state.
    // The reset comes first, because enterProjectValues reseeds the footings
    // chain and writes into whichever instance `shared` points at.
    CombinedFootingProject.resetShared();
    enterProjectValues();
    List<String> names() =>
        appDxfSet(date: DateTime(2026, 12, 23)).members
            .map((m) => m.name)
            .toList();

    // Untouched, all three are the starter numbers: not his building, so not on
    // his set.
    expect(names().where((n) => n.startsWith('Pile cap')), isEmpty);
    expect(names().where((n) => n.startsWith('Combined footing')), isEmpty);
    expect(names().where((n) => n.startsWith('Stair')), isEmpty);

    // The moment a screen sets a value, the element is his and joins the set.
    // The cap needs its two grades before it is a design, the same as the
    // footing: a thickness on its own is a cap the set leaves out.
    PileCapProject.shared.update(
      PileCapProject.shared.input.copyWith(thicknessMm: 900, fcu: 30, fy: 400),
    );
    // The set adds the footing once its design can be built. It used to unwrap
    // the design's null here, so a footing set without its values crashed the
    // export instead of joining or printing its refusal.
    CombinedFootingProject.shared.update(
      CombinedFootingProject.shared.input.copyWith(p1Kn: 1400),
    );
    // The stair is detailed on the project's two grades: a thickness and a
    // concrete grade with no steel grade is a stair the detailer refuses to
    // draw, so f_y is set here beside fcu, as the cap's own two grades are.
    StairsProject.shared.setBase(
      StairsProject.shared.base.copyWith(fcu: 30, fy: 400, coverMm: 20),
    );
    StairsProject.shared.setBase(
      StairsProject.shared.base.copyWith(thicknessMm: 180),
    );

    // The stair edits run the footings chain again, and a footing whose
    // pressure or grade came back empty is one the set refuses to draw: the
    // values go back in before the set is asked for it.
    CombinedFootingProject.shared.update(
      CombinedFootingProject.shared.input.copyWith(
        qAllKnm2: 200,
        fcu: 30,
        fy: 400,
      ),
    );
    final after = names();
    expect(after.where((n) => n.startsWith('Pile cap')), hasLength(1));
    expect(after.where((n) => n.startsWith('Combined footing')), hasLength(1));
    expect(after.where((n) => n.startsWith('Stair')), hasLength(1));
    // 43 from the model (24 columns, 7 beams, 12 footings) and the three he
    // has just set. It was 47 before the gate: the four demo walls left.
    expect(after.length, 43 + 3);

    PileCapProject.resetShared();
    CombinedFootingProject.resetShared();
    StairsProject.resetShared();
    expect(names().where((n) => n.startsWith('Pile cap')), isEmpty);
  });

  test(
    'the app set passes the guard: no overlap, no crossing, no shared handle',
    () {
      AppState.instance.project = Project(
        name: 'slab project',
        modules: {
          'slab': {
            'fcu': 30,
            'fy': 400,
            'cover': 20,
            'barDia': 10,
            'thickness': 180,
          },
        },
      );
      final doc = appDxfSet(date: DateTime(2026, 12, 23)).build();
      AppState.instance.project = null;
      final problems = sheetProblems(doc.toDxf(), name: 'app set');
      expect(problems, isEmpty, reason: problems.join('\n'));
    },
  );

  test('the app set is a whole file in millimetres', () {
    AppState.instance.project = Project(
      name: 'slab project',
      modules: {
        'slab': {
          'fcu': 30,
          'fy': 400,
          'cover': 20,
          'barDia': 10,
          'thickness': 180,
        },
      },
    );
    final doc = appDxfSet(date: DateTime(2026, 12, 23)).build();
    AppState.instance.project = null;
    final text = doc.toDxf();
    expect(text, contains('AC1021'));
    expect(text, contains(r'$INSUNITS'));
    expect(text, contains('EOF'));
    final dir = Directory('/tmp/astruct-dxf');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    File('${dir.path}/app-set.dxf').writeAsStringSync(text);
  });
}
