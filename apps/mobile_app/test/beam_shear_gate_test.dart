// Eq 4-27 is a stop, not a warning: above q_umax the concrete section itself
// fails and no stirrup spacing saves it, so the design refuses and gives no s.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_engine.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

BeamResult _beam({double qSupport = 100}) => designBeam(
  width: 250,
  depth: 500,
  fcu: 30,
  fy: 400,
  cover: 25,
  bottomBar: 16,
  topBar: 16,
  stirrup: 8,
  muPos: 100,
  muNegLeft: 80,
  muNegRight: 80,
  qSupport: qSupport,
  clearSpanM: 5,
);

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

  test('q_umax follows Eq 4-27 at fcu 30', () {
    final r = _beam();
    // MIN(0.70 sqrt(30/1.5), 4.4) = 3.1305 N/mm2, the sheet's Inputs!C185.
    expect(r.qUmax, closeTo(3.13049516849971, 1e-9));
    expect(r.sectionOk, isTrue);
    expect(r.sSupport, greaterThan(0));
  });

  test('a section over q_umax refuses and prints no spacing', () {
    // q = Q*1000/(b*d); d = 500 - 25 - 8 - 8 = 459, b = 250, so Q = 400 kN
    // gives 3.49 MPa, over the 3.13 ceiling.
    final r = _beam(qSupport: 400);
    expect(r.q, greaterThan(r.qUmax));
    expect(r.sectionOk, isFalse);
    expect(r.qBoundary, contains('too small in shear'));
    expect(r.qBoundary, contains('q_umax'));
    expect(r.sSupport, 0);
    expect(r.sMax, 0);
    expect(r.count, 0);
    expect(r.stirrupKg, 0);
    expect(r.asBoundary.toLowerCase(), isNot(contains('pass')));
    expect(r.asBoundary, contains('no s'));
  });

  test('no designed beam line sits over q_umax', () {
    final model = BuildingModel();
    var designed = 0;
    for (final line in model.beamLines) {
      final d = designBeamLineWithLoads(model, line)!.design;
      if (d.depthMm <= 0) continue;
      designed++;
      expect(
        d.qMPa,
        lessThanOrEqualTo(d.qUmaxMPa),
        reason:
            '${line.name} is designed at q ${d.qMPa} over q_umax ${d.qUmaxMPa}',
      );
      expect(d.qUmaxMPa, greaterThan(0));
      expect(d.shearLine, contains('q_umax'));
    }
    expect(designed, greaterThan(0));
  });
}
