// The areal load chain, rebuilt in the app from the inputs his workbook takes,
// so the app can compute it rather than only read it.
//
// Every step below is the step his Loads sheet takes, and the cell it lands in
// is named beside it. The engine is not the evaluator: it does not read his
// formulas, it does the arithmetic itself and then the test compares the two.

import 'eval/graph.dart';
import 'eval/value.dart';

/// The inputs his file takes for the areal loads, each with the cell it lives in.
class LoadsInputs {
  const LoadsInputs({
    required this.gConc,
    required this.tSlab,
    required this.finishes,
    required this.plaster,
    required this.partitions,
    required this.extra,
    required this.roofFinishes,
    required this.live,
    required this.roofLive,
    required this.gammaD,
    required this.gammaL,
  });

  final double gConc; // kN/m3  Inputs!C30
  final double tSlab; // mm     Slabs!I11
  final double finishes; // kN/m2  Loads!C23
  final double plaster; // kN/m2  Loads!C24
  final double partitions; // kN/m2  Inputs!C76
  final double extra; // kN/m2  Inputs!C77
  final double roofFinishes; // kN/m2  Inputs!C78
  final double live; // kN/m2  Inputs!C135
  final double roofLive; // kN/m2  Inputs!C79
  final double gammaD; // -      Tables!C9
  final double gammaL; // -      Tables!C10

  static const Map<String, String> cells = {
    'gConc': 'C30',
    'tSlab': 'I11',
    'finishes': 'C23',
    'plaster': 'C24',
    'partitions': 'C76',
    'extra': 'C77',
    'roofFinishes': 'C78',
    'live': 'C135',
    'roofLive': 'C79',
    'gammaD': 'C9',
    'gammaL': 'C10',
  };
}

/// What the chain produces, each value with the cell his sheet stores it in.
/// The sheet's sfr: `Footings!B9 = MIN(sf_ratio, wu_f / ws_f)`.
///
/// `sf_ratio` is `Tables!C101` = 1.5, `wu_f` is `Loads!C32` (the ultimate floor
/// load) and `ws_f` is `Loads!C35` (the service floor load). So the ratio the
/// footing sheet divides a factored column load by is COMPUTED from the
/// project's own loads, every time.
///
/// The app carried the number this division gave on one project -
/// 1.44496908375492 - as a constant. A frozen computed value is right until the
/// dead/live split changes and then it is silently wrong, and it looks exactly
/// like a value someone chose: twelve decimal places is the tell that it came
/// out of a division.
class ServiceRatio {
  const ServiceRatio({
    required this.ratio,
    required this.raw,
    required this.capped,
  });

  /// What the footing design divides by: the ratio, or the cap when it binds.
  final double ratio;

  /// The load ratio itself, before the cap.
  final double raw;

  /// True when the cap is what set [ratio], which is a different statement from
  /// a ratio that came out of the loads and has to be printed as such.
  final bool capped;

  /// `Tables!C101`, the ceiling the sheet puts on the ratio.
  static const double cap = 1.5;
}

class LoadsResult {
  const LoadsResult({
    required this.selfWeight,
    required this.superDead,
    required this.deadFloor,
    required this.deadRoof,
    required this.liveFloor,
    required this.liveRoof,
    required this.ultimateFloor,
    required this.ultimateRoof,
    required this.ultimate,
    required this.service,
  });

  final double selfWeight; // C27
  final double superDead; // C25
  final double deadFloor; // C28
  final double deadRoof; // C29
  final double liveFloor; // C30
  final double liveRoof; // C31
  final double ultimateFloor; // C32
  final double ultimateRoof; // C33
  final double ultimate; // C34  MAX(wu_f, wu_r)
  final double service; // C35  wD_f + wL_f

  static const Map<String, String> cells = {
    'selfWeight': 'C27',
    'superDead': 'C25',
    'deadFloor': 'C28',
    'deadRoof': 'C29',
    'liveFloor': 'C30',
    'liveRoof': 'C31',
    'ultimateFloor': 'C32',
    'ultimateRoof': 'C33',
    'ultimate': 'C34',
    'service': 'C35',
  };

  Map<String, double> get byName => {
    'selfWeight': selfWeight,
    'superDead': superDead,
    'deadFloor': deadFloor,
    'deadRoof': deadRoof,
    'liveFloor': liveFloor,
    'liveRoof': liveRoof,
    'ultimateFloor': ultimateFloor,
    'ultimateRoof': ultimateRoof,
    'ultimate': ultimate,
    'service': service,
  };
}

/// The chain, in the order his sheet runs it.
LoadsResult computeLoads(LoadsInputs i) {
  final selfWeight = i.gConc * i.tSlab / 1000;
  final superDead = i.finishes + i.plaster + i.partitions + i.extra;
  final deadFloor = selfWeight + superDead;
  final deadRoof = selfWeight + i.roofFinishes + i.plaster + i.extra;
  final liveFloor = i.live;
  final liveRoof = i.roofLive;
  final ultimateFloor = i.gammaD * deadFloor + i.gammaL * liveFloor;
  final ultimateRoof = i.gammaD * deadRoof + i.gammaL * liveRoof;
  return LoadsResult(
    selfWeight: selfWeight,
    superDead: superDead,
    deadFloor: deadFloor,
    deadRoof: deadRoof,
    liveFloor: liveFloor,
    liveRoof: liveRoof,
    ultimateFloor: ultimateFloor,
    ultimateRoof: ultimateRoof,
    ultimate: ultimateFloor > ultimateRoof ? ultimateFloor : ultimateRoof,
    service: deadFloor + liveFloor,
  );
}

/// The service-to-factored ratio for this set of loads, from the two totals the
/// sheet divides: `Loads!C32 / Loads!C35`, capped by `Tables!C101`.
ServiceRatio? serviceRatioOf(LoadsResult loads) {
  if (loads.service <= 0) return null;
  final raw = loads.ultimateFloor / loads.service;
  final capped = raw >= ServiceRatio.cap;
  return ServiceRatio(
    ratio: capped ? ServiceRatio.cap : raw,
    raw: raw,
    capped: capped,
  );
}

double? _num(Workbook wb, String sheet, String ref) {
  final v = wb.sheet(sheet)[ref]?.cached;
  return v != null && v.k == VK.num ? v.n : null;
}

/// The inputs as the workbook holds them. A missing cell leaves the value null
/// rather than guessing, and the caller says which one is missing.
LoadsInputs? workbookLoads(Workbook wb) {
  const inputs = 'المدخلات Inputs';
  const loads = 'الأحمال Loads';
  const slabs = 'البلاطات Slabs';
  const tables = 'جداول Tables';
  final gConc = _num(wb, inputs, 'C30');
  final tSlab = _num(wb, slabs, 'I11');
  final finishes = _num(wb, loads, 'C23');
  final plaster = _num(wb, loads, 'C24');
  final partitions = _num(wb, inputs, 'C76');
  final extra = _num(wb, inputs, 'C77');
  final roofFinishes = _num(wb, inputs, 'C78');
  final live = _num(wb, inputs, 'C135');
  final roofLive = _num(wb, inputs, 'C79');
  final gammaD = _num(wb, tables, 'C9');
  final gammaL = _num(wb, tables, 'C10');
  if ([
    gConc,
    tSlab,
    finishes,
    plaster,
    partitions,
    extra,
    roofFinishes,
    live,
    roofLive,
    gammaD,
    gammaL,
  ].any((v) => v == null)) {
    return null;
  }
  return LoadsInputs(
    gConc: gConc!,
    tSlab: tSlab!,
    finishes: finishes!,
    plaster: plaster!,
    partitions: partitions!,
    extra: extra!,
    roofFinishes: roofFinishes!,
    live: live!,
    roofLive: roofLive!,
    gammaD: gammaD!,
    gammaL: gammaL!,
  );
}

/// His workbook's own values for the eleven inputs, read out of build357 once
/// and baked in here so the Loads screen works with no workbook anywhere. They
/// are the starting values a new project begins from, and they are labelled as
/// his file's values wherever they are shown.
const Map<String, double> referenceInputs = {
  'gConc': 25,
  'tSlab': 140,
  'finishes': 1.995,
  'plaster': 0.4,
  'partitions': 1,
  'extra': 0,
  'roofFinishes': 2,
  'live': 2,
  'roofLive': 2,
  'gammaD': 1.4,
  'gammaL': 1.6,
};

/// What his workbook produced for those inputs, from the same build, cell by
/// cell. This is the yardstick the app's own engine is checked against, and it
/// is a constant so that checking needs no file at runtime.
const Map<String, double> referenceLoads = {
  'selfWeight': 3.5,
  'superDead': 3.395,
  'deadFloor': 6.895,
  'deadRoof': 5.9,
  'liveFloor': 2,
  'liveRoof': 2,
  'ultimateFloor': 12.853,
  'ultimateRoof': 11.46,
  'ultimate': 12.853,
  'service': 8.895,
};

/// The inputs a new project starts from: his file's values.
LoadsInputs referenceLoadsInputs() => const LoadsInputs(
  gConc: 25,
  tSlab: 140,
  finishes: 1.995,
  plaster: 0.4,
  partitions: 1,
  extra: 0,
  roofFinishes: 2,
  live: 2,
  roofLive: 2,
  gammaD: 1.4,
  gammaL: 1.6,
);
