import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/line_frame.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

// One beam line and the columns under it. The frame must carry its own load:
// what goes in comes out at the supports, and the columns take a real share of
// the joint moment, which is the number the app could not produce before.

void main() {
  // The project's grades, set once. The app has no fallback for f_cu and f_y:
  // it was removed on purpose, because a design on grades nobody entered is a
  // design for another building. A test that wants a designed element has to
  // give the project its grades.
  setUp(() {
    AppState.instance.project = Project(
      name: 'grades',
      modules: <String, Map<String, dynamic>>{
        'slab': <String, dynamic>{'fcu': 30, 'fy': 420},
      },
    );
  });
  tearDown(() => AppState.instance.project = null);

  final model = BuildingModel();
  final x2 = model.beamLines.firstWhere((l) => l.name == 'X2');
  final result = solveLineFrame(model, x2)!;

  test('the frame carries the load it is given', () {
    expect(result.totalReactionKN, closeTo(result.totalLoadKN, 1.0));
  });

  test('the outer columns take a moment and none takes the whole joint', () {
    final hogging = designBeamLineWithLoads(model, x2)!.result.maxHogging.abs();
    expect(result.columnTopMomentsKNm.length, x2.beams.length + 1);
    // The end columns carry the frame's share of the joint moment. The
    // interior columns sit between two equal spans with equal load, so under
    // symmetric loading their moment is zero to within round-off: that is the
    // frame doing its job, not a missing number. Pattern loading is what puts
    // a moment there, and it is the next item.
    expect(result.columnTopMomentsKNm.first.abs(), greaterThan(1.0));
    expect(result.columnTopMomentsKNm.last.abs(), greaterThan(1.0));
    for (final m in result.columnTopMomentsKNm) {
      expect(
        m.abs(),
        lessThan(hogging),
        reason: 'the column never takes the whole hogging',
      );
    }
  });

  test(
    'the moment differs by storey, so a column group cannot read one number',
    () {
      expect(result.storeys, model.floors);
      expect(result.momentByStoreyKNm.length, model.floors);
      final corner = [
        for (final level in result.momentByStoreyKNm) level.first.abs(),
      ];
      expect(corner.toSet().length, greaterThan(1), reason: 'storeys differ');
      // The axial falls storey by storey, as the load above it comes off.
      final axial = [for (final level in result.axialByStoreyKN) level.first];
      expect(axial.first, greaterThan(axial.last));
    },
  );

  test(
    'the base moments are reported, so a footing can be designed on them',
    () {
      expect(result.columnBaseMomentsKNm.length, x2.beams.length + 1);
      for (final m in result.columnBaseMomentsKNm) {
        expect(m.isFinite, isTrue);
      }
    },
  );

  test('the axial the frame gives each column is positive in compression', () {
    for (final n in result.columnAxialKN) {
      expect(n, greaterThan(0));
    }
  });
}
