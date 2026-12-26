import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/frame3_for_model.dart';

// The sheet's own joint table against the engine, from the cells.
//
// Columns rows 416-434 carry, per joint: the beam end moments either side, the
// unbalanced moment, the column ratio and the design moment. The ratio is 0.5
// in every one of the eighteen rows - there is no roof case - and the sheet
// says in its own note above the table that this is «طريقة لنا، لا نص كود»: our
// method, not code text.
//
// The values below were read off the workbook on 26 Dec 2026. They are stored
// here with their cells named, and the test fails if the engine ever comes out
// below the sheet at a column: the engine's moment is a stiffness analysis and
// the sheet's is a stated 50/50 assumption, so being below the sheet would mean
// the analysis had lost something the assumption still carries.
import 'app_frame.dart';
import 'loads_fixture.dart';

void main() {
  setUp(() {
    AppState.instance.project = null;
    final p = AppState.instance.startProjectIfNone('live compare');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
    enterCover();
  });

  test('the engine is not below the sheet anywhere', () {
    final model = BuildingModel(
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 5,
      loads: hisLoads(),
    );
    final e = frame3Envelope(model, fcuMpa: 30);
    // The sheet's own joint table, Columns N/O rows 417-434, read from the
    // workbook today: design Mx and My per (i, j).
    const sheet = <String, (double, double)>{
      '0,0': (49.938, 81.020),
      '1,0': (0.0, 101.975),
      '2,0': (0.0, 103.459),
      '3,0': (49.938, 81.746),
      '0,1': (59.877, 0.0),
      '1,1': (0.0, 0.0),
      '2,1': (0.0, 0.0),
      '3,1': (56.882, 0.0),
      '0,2': (49.938, 81.020),
      '1,2': (0.0, 101.975),
      '2,2': (0.0, 103.459),
      '3,2': (49.938, 81.746),
    };
    var below = <String>[];
    for (final c in model.columns) {
      var mx = 0.0, my = 0.0;
      for (final m in e.moments.where((m) => m.columnId == c.id)) {
        if (m.momentXKNm.abs() > mx) mx = m.momentXKNm.abs();
        if (m.momentYKNm.abs() > my) my = m.momentYKNm.abs();
      }
      final s = sheet['${c.i},${c.j}'] ?? (0.0, 0.0);
      if (mx < s.$1 - 0.05 || my < s.$2 - 0.05) {
        below.add('C${c.id} (${c.i},${c.j}): '
            '${mx.toStringAsFixed(1)}/${my.toStringAsFixed(1)} against '
            '${s.$1.toStringAsFixed(1)}/${s.$2.toStringAsFixed(1)}');
      }
      // ignore: avoid_print
      print('  C${c.id.toString().padLeft(2)} (${c.i},${c.j})  '
          'ours ${mx.toStringAsFixed(1).padLeft(6)}/${my.toStringAsFixed(1).padLeft(6)}  '
          'sheet ${s.$1.toStringAsFixed(1).padLeft(6)}/${s.$2.toStringAsFixed(1).padLeft(6)}  '
          'd ${(mx - s.$1).toStringAsFixed(1).padLeft(6)}/${(my - s.$2).toStringAsFixed(1).padLeft(6)}');
    }
    expect(
      below,
      isEmpty,
      reason:
          'the engine came out below the sheet at a column. The sheet halves '
          'the unbalanced moment by assumption; the engine distributes it by '
          'stiffness. Below the sheet means the analysis lost something the '
          'assumption still carries.\n${below.join('\n')}',
    );
  });
}
