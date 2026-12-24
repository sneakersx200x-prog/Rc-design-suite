import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/beam_design.dart';
import 'package:astruct/project_store.dart';

// cl 6-8-2-2-2 needs to know whether the beam is in a seismic frame, and the
// app had no way to say. The answer is a tri-state stored as a word in the
// project, and not stated is the default: it is not the same answer as "not
// seismic", and a row that treats them alike tells the reader something nobody
// said.

void main() {
  void project(Map<String, dynamic> beams) {
    AppState.instance.project = Project(
      name: 'seismic',
      modules: {
        'app': {'language': 'en', 'theme': 'dark'},
        'beams': beams,
      },
    );
  }

  test('a project that said nothing is not stated, not false', () {
    project({});
    expect(AppState.instance.beamSeismicState, 'not stated');
    expect(AppState.instance.beamSeismic, isNull);
  });

  test('the two answers are kept apart', () {
    project({'seismic': 'seismic'});
    expect(AppState.instance.beamSeismic, isTrue);
    project({'seismic': 'gravity'});
    expect(AppState.instance.beamSeismic, isFalse);
  });

  test('an unknown word is not read as an answer', () {
    project({'seismic': 'maybe'});
    expect(AppState.instance.beamSeismicState, 'maybe');
    expect(AppState.instance.beamSeismic, isNull);
  });

  test('the default input carries null through to the engine', () {
    const inputs = BeamDesignInputs(exposureClass: 1, mildSteel: false);
    expect(inputs.seismicBeam, isNull);
  });

  test('setBeamSeismic writes the word the getter reads', () {
    project({});
    AppState.instance.setBeamSeismic('seismic');
    expect(AppState.instance.beamSeismicState, 'seismic');
    expect(AppState.instance.beamSeismic, isTrue);
    AppState.instance.setBeamSeismic('gravity');
    expect(AppState.instance.beamSeismic, isFalse);
  });
}
