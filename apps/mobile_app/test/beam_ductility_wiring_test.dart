// The ductility grade travels from the seismic page to the beam's numbers.
//
// cl 6-8-2-2-2 (printed p.6-84) caps the critical region at 200 mm and
// cl 6-8-2-3-1 (p.6-86) caps it at 150. A project whose seismic page says
// 'adequate' and a project whose page says 'limited' are two different
// buildings, and the same beam must come out differently in them. If this test
// ever sees the same number twice, something in the chain
// project -> app_state.frameDuctility -> designBeam is not connected.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/beam_engine.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/seismic_engine.dart';
import 'package:astruct/seismic_project.dart';

void setProject(DuctilityLevel? grade, {bool beamsSeismic = true}) {
  AppState.instance.project = Project(
    name: 'grade test',
    modules: {
      'beams': {'seismic': beamsSeismic ? 'seismic' : 'gravity'},
      if (grade != null)
        kSeismicModule: {
          kSeismicInputKey: encodeSeismicInput(
            SeismicInput(
              place: 'Cairo',
              agG: 0.15,
              spectralType: SpectralType.type1,
              soil: SoilClass.c,
              importance: ImportanceGroup.ii,
              use: BuildingUse.residential,
              system: StructuralSystem.momentFrames,
              ductility: grade,
            ),
          ),
        },
    },
  );
}

double? criticalSpacing() => designBeam(
  width: 250,
  depth: 1200,
  fcu: 30,
  fy: 420,
  cover: 25,
  bottomBar: 25,
  topBar: 25,
  stirrup: 10,
  muPos: 100,
  muNegLeft: 120,
  muNegRight: 120,
  qSupport: 60,
  seismicBeam: AppState.instance.beamSeismic,
  ductility: AppState.instance.frameDuctility,
).seismicStirrups?.endMm;

void main() {
  tearDown(() => AppState.instance.project = null);

  test('the grade on the seismic page moves the beam\'s spacing', () {
    setProject(DuctilityLevel.limited);
    expect(AppState.instance.frameDuctility, DuctilityLevel.limited);
    final limited = criticalSpacing();
    // h/4 = 300, 8 d_b = 200, 24 d_s = 192 (the design details an 8 mm link),
    // cap 200 -> 192.
    expect(limited, 192);

    setProject(DuctilityLevel.adequate);
    expect(AppState.instance.frameDuctility, DuctilityLevel.adequate);
    final adequate = criticalSpacing();
    // The same beam under the adequate clause: 24 d_s is still 192 and 8 d_b is
    // still 200, so the 150 cap is what moves the number.
    expect(adequate, 150);

    expect(adequate, isNot(limited));
  });

  test('a project with no seismic page is not refused: it is an ordinary '
      'building', () {
    setProject(null, beamsSeismic: false);
    expect(AppState.instance.frameDuctility, isNull);
    expect(AppState.instance.beamSeismic, isFalse);
    // Not a seismic beam, so no critical-region claim either way - and no
    // refusal about a missing grade.
    final r = designBeam(
      width: 250,
      depth: 600,
      fcu: 30,
      fy: 420,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: 100,
      muNegLeft: 120,
      muNegRight: 120,
      qSupport: 60,
      seismicBeam: AppState.instance.beamSeismic,
      ductility: AppState.instance.frameDuctility,
    );
    expect(r.seismicStirrups, isNotNull);
    expect(r.seismicStirrups!.computed, isFalse);
    expect(r.seismicStirrups!.note, isNot(contains('ductility grade')));
  });

  test('a beam stated as seismic in a project with no grade says so', () {
    setProject(null);
    expect(AppState.instance.beamSeismic, isTrue);
    expect(AppState.instance.frameDuctility, isNull);
    final r = designBeam(
      width: 250,
      depth: 600,
      fcu: 30,
      fy: 420,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: 100,
      muNegLeft: 120,
      muNegRight: 120,
      qSupport: 60,
      seismicBeam: AppState.instance.beamSeismic,
      ductility: AppState.instance.frameDuctility,
    );
    expect(r.seismicStirrups!.computed, isFalse);
    expect(r.seismicStirrups!.note, contains('ductility grade is not stated'));
  });
}
