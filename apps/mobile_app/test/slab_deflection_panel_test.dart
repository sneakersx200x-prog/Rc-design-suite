// The first real slab deflection: the sample project's panel S1, through the
// same engine call the slabs screen makes.
//
// The screen said «deflection not computed» because no assembly existed. This
// is that assembly, run on the building the screenshots are taken of, so the
// number below is the number the screen will print once it is wired - not a
// figure made up to prove the function runs.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/slab_deflection.dart';
import 'package:astruct/slab_two_way.dart';

import 'full_project_fixture.dart';

void main() {
  test('panel S1: the deflection and the limit it is held against', () {
    installFullProject();
    final loads = AppState.instance.loadsResult!;
    final d = designTwoWaySolid(
      shortSpan: 4.725,
      longSpan: 5.775,
      wuKnm2: loads.ultimate,
      wDeadKnm2: loads.deadFloor,
      wLiveKnm2: loads.liveFloor,
      fcu: 30,
      fy: 400,
      coverMm: 25,
      barMm: 10,
      shortContinuity: 1,
      longContinuity: 1,
      thicknessOverrideMm: 140,
    );
    expect(d, isNotNull);
    final bar = chooseBar(d!.asPosShort);
    // The service moment is the design's own coefficient at the service load:
    // the factored moment scaled by w_service / w_ultimate, which is exact
    // while the coefficient is the same one.
    final wService = loads.deadFloor + loads.liveFloor;
    final momentService = d.mPosShort * wService / loads.ultimate;
    final r = slabPanelDeflection(
      SlabPanelDeflectionInput(
        shortSpanMm: 4725,
        thicknessMm: d.thickness,
        effectiveDepthMm: d.dShortMm,
        fcu: 30,
        fy: 400,
        asProvidedMm2: bar.providedMm2,
        momentServiceKnm: momentService,
        wDeadKnm2: loads.deadFloor,
        wLiveKnm2: loads.liveFloor,
        zeta: LoadDuration.fiveYearsOrMore.zeta,
        muDash: 0,
        elasticFactor: 5 / 384,
        elasticFactorBasis:
            '5/384, a span simply supported at both ends - structural analysis, '
            'not a code value',
      ),
    );
    expect(r, isNotNull);
    print(
      't=${d.thickness} d=${d.dShortMm.toStringAsFixed(0)} '
      'As=${bar.providedMm2.toStringAsFixed(0)} mm2/m '
      'Ma=${momentService.toStringAsFixed(1)} kN.m '
      'Mcr=${r!.crackingMomentKnm.toStringAsFixed(1)} kN.m '
      'Ie=${r.inertiaMm4.toStringAsExponential(2)} mm4',
    );
    print('total: ${r.line}  -> ${r.totalOk ? 'OK' : 'FAIL'}');
    print(
      'live instant: ${r.deltaLiveInstantMm.toStringAsFixed(2)} mm against '
      '${r.limitLiveInstantMm.toStringAsFixed(2)} mm (L/360, Eq 4-76) -> '
      '${r.liveOk ? 'OK' : 'FAIL'}',
    );
  });
}
