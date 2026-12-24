// The loads a test hands a model.
//
// The design load is no longer a number a model can be built with: it is the
// loads' own factored result. So a test that wants a particular design load
// builds the loads that produce it, and the engine computes the same number the
// test expects.
import 'package:astruct/load_model.dart';
import 'package:astruct/loads_engine.dart';
import 'package:astruct/project_store.dart';

/// His workbook's loads, at his slab thickness unless one is named.
LoadModel hisLoads({double slabThicknessM = 0.14}) =>
    LoadModel.reference(slabThicknessM: slabThicknessM);

/// Loads whose factored result is [wuKnm2], keeping his live load and the
/// code's factors and solving for the dead load. Used where a test needs a
/// design load that is not his, and wants the engine to arrive at it rather
/// than being told it.
LoadModel loadsFor(double wuKnm2, {double slabThicknessM = 0.14}) {
  const live = 2.0;
  final dead = (wuKnm2 - kGammaLive * live) / kGammaDead;
  final sdl = dead - slabThicknessM * 25;
  return LoadModel.of(
    LoadsInputs(
      gConc: 25,
      tSlab: slabThicknessM * 1000,
      finishes: sdl,
      plaster: 0,
      partitions: 0,
      extra: 0,
      roofFinishes: 2,
      live: live,
      roofLive: 2,
    ),
    slabThicknessM: slabThicknessM,
    wallKnm2: 11.024 / 2.96,
    wallHeightM: 2.96,
  );
}

/// [loadsFor] as the seven inputs a project stores.
///
/// A project is handed loads, not a design load: the design load is their own
/// factored result, so a test that wants 10 kN/m2 writes the inputs that
/// produce it and the app computes the 10.
void putLoadsFor(Project p, double wuKnm2, {double slabThicknessM = 0.14}) {
  const live = 2.0;
  final dead = (wuKnm2 - kGammaLive * live) / kGammaDead;
  final sdl = dead - slabThicknessM * 25;
  for (final e in <String, double>{
    'gConc': 25,
    'finishes': sdl,
    'plaster': 0,
    'partitions': 0,
    'extra': 0,
    'roofFinishes': 2,
    'live': live,
    'roofLive': 2,
  }.entries) {
    p.setValue('loads', e.key, e.value);
  }
}
