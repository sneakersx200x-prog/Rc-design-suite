import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/frame3_for_model.dart';

import 'app_frame.dart';
import 'loads_fixture.dart';

// One building, one lateral case: what the space frame hands the column design,
// and what changes in the section and the steel because of it.
//
// This is a measurement, not a pass/fail: it prints the table so the numbers
// can be read against the hand check. The assertions are only that the case
// entered the envelope and that it moved the design at all.
void main() {
  setUp(() {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('frame3 measured case');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    enterCover();
  });

  test('measured: one building, one seismic case', () {
    final model = BuildingModel(
      xSpans: const [5, 5],
      ySpans: const [6, 6],
      floors: 2,
      loads: loadsFor(12.853),
    );
    const seismic = LateralCase(
      name: 'seismic, along X',
      axis: 'x',
      storeyForcesKN: [200, 160],
      storeyTorsionKNm: [0.1 * 200, 0.1 * 160],
    );

    final gravity = frame3Envelope(fcuMpa: 30, model);
    final withSeismic = frame3Envelope(
      fcuMpa: 30,
      model,
      lateralCases: const [seismic],
    );

    // Deliberately the demo project's config, whose nFloors is 5, against a
    // two-storey model: the envelope's completeness check used to read
    // config.nFloors and refuse every column of this building by name, which
    // returned an empty design for a building that had been analysed fine. The
    // check reads the model's storeys now, because the model is what was
    // solved.
    final config = columnsConfigFromAppState();
    expect(config.nFloors, isNot(model.floors));
    final before = modelColumnDesign(model, config);
    final after = modelColumnDesign(
      model,
      config,
      const {},
      null,
      null,
      const {},
      null,
      const [seismic],
    );

    String g(String id, int s) {
      final m = gravity.moments.firstWhere(
        (e) => e.columnId == id && e.storey == s,
        orElse: () => throw StateError('no $id at $s'),
      );
      return m.momentXKNm.toStringAsFixed(1);
    }

    String a(String id, int s) {
      final m = withSeismic.moments.firstWhere(
        (e) => e.columnId == id && e.storey == s,
        orElse: () => throw StateError('no $id at $s'),
      );
      return m.momentXKNm.toStringAsFixed(1);
    }

    // ignore: avoid_print
    print(
      '== frame3 measured case: 2 storeys, 5+5 x 6+6, fcu 30, seismic X '
      '200/160 kN + 10% torsion',
    );
    // ignore: avoid_print
    print('cases solved: ${withSeismic.casesSolved.join(" | ")}');
    // ignore: avoid_print
    print('cases missing: ${withSeismic.casesMissing.keys.join(" | ")}');
    for (final col in model.columns) {
      final id = col.id;
      final rows = <String>[];
      for (var s = 1; s <= model.floors; s++) {
        rows.add('S$s ${g(id, s)} -> ${a(id, s)}');
      }
      // ignore: avoid_print
      print('  $id  ${rows.join("   ")}');
    }

    // The design, before and after: the section and the steel.
    for (var i = 0; i < before.groups.length; i++) {
      final b = before.groups[i];
      final f = i < after.groups.length ? after.groups[i] : null;
      // ignore: avoid_print
      print(
        '  ${b.code}  M ${b.mxKNm.toStringAsFixed(1)} -> '
        '${f == null ? "-" : f.mxKNm.toStringAsFixed(1)}   '
        'section ${b.bMm.toStringAsFixed(0)}x${b.hMm.toStringAsFixed(0)} -> '
        '${f == null ? "-" : "${f.bMm.toStringAsFixed(0)}x${f.hMm.toStringAsFixed(0)}"}   '
        'As ${b.asProvidedMm2.toStringAsFixed(0)} '
        '(${b.barCount}T${b.barDiaMm.toStringAsFixed(0)}) -> '
        '${f == null ? "-" : "${f.asProvidedMm2.toStringAsFixed(0)} (${f.barCount}T${f.barDiaMm.toStringAsFixed(0)})"}   '
        'pCap ${b.pCapKN.toStringAsFixed(0)} -> '
        '${f == null ? "-" : f.pCapKN.toStringAsFixed(0)}',
      );
    }

    // ignore: avoid_print
    print(
      '  groups before ${before.groups.length} after ${after.groups.length}'
      ' unanalysed ${after.unanalysed}',
    );
    expect(after.groups, isNotEmpty);
    expect(after.unanalysed, isEmpty);
    expect(withSeismic.casesSolved, contains('seismic, along X'));
    // Wind along Y was not supplied: named missing, not counted as zero.
    expect(withSeismic.casesMissing.keys, ['wind, along Y']);
  });
}
