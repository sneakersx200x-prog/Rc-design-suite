import 'calc_status.dart';
import 'materials.dart';
import 'result.dart';

/// Anchorage and development length, ECP 203-2025 cl. 4-2-5-2-1, Table 4-9.
///
/// Reproduced from the workbook name `ld_tens` and the Beams column FL:
///
///   ld_tens = IF(fy<=280,
///                INDEX({38,36,35,35,35,35},MATCH(MAX(20,fcu),{20,25,30,35,40,45},1)),
///                INDEX({60,55,50,45,42,40},MATCH(MAX(20,fcu),{20,25,30,35,40,45},1)))
///
///   FL = IF(fy>420, "REVIEW: fy>420 — the fy 500 row of Table 4-9 is not in
///                 the workbook lookup", MAX(ld_tens*d_b, 40*d_b, 300))
///
/// The 500-grade gap is real and is reported as REVIEW, never filled in.
class Ecp203Anchorage {
  /// Table 4-9 coefficient for fy <= 280 MPa, indexed by fcu band.
  static const List<double> tableLowFy = [38, 36, 35, 35, 35, 35];

  /// Table 4-9 coefficient for 280 < fy <= 420 MPa, indexed by fcu band.
  static const List<double> tableHighFy = [60, 55, 50, 45, 42, 40];

  static const List<double> fcuBands = [20, 25, 30, 35, 40, 45];

  /// Excel MATCH(x, bands, 1): index of the largest band <= x, clamped to 1..n.
  static int _bandIndex(double fcu) {
    final x = fcu < 20 ? 20.0 : fcu;
    var idx = 0;
    for (var i = 0; i < fcuBands.length; i++) {
      if (fcuBands[i] <= x) idx = i;
    }
    return idx;
  }

  /// `ld_tens` — the anchorage length coefficient (dimensionless multiplier of
  /// the bar diameter, in bar diameters).
  static CalcResult<double> ldTens(double fyMpa, double fcuMpa) {
    if (fyMpa <= 0) {
      return CalcResult.invalidInput('fy must be positive, got $fyMpa MPa');
    }
    if (fcuMpa <= 0) {
      return CalcResult.invalidInput('fcu must be positive, got $fcuMpa MPa');
    }
    final i = _bandIndex(fcuMpa);
    final table = fyMpa <= 280 ? tableLowFy : tableHighFy;
    final v = table[i];
    final trace = [
      TraceStep(
        'band',
        'MATCH(${fcuMpa < 20 ? 20 : fcuMpa}, {20,25,30,35,40,45}, 1)',
        value: '${i + 1}',
        reference: 'Table 4-9 lookup',
      ),
      TraceStep(
        'ld_tens',
        fyMpa <= 280 ? 'tableLowFy[band]' : 'tableHighFy[band]',
        value: '$v d_b',
        reference: 'name ld_tens',
      ),
    ];
    if (fyMpa > 420) {
      return CalcResult.review(
        'fy = $fyMpa MPa: Table 4-9 has no verified row above 420 MPa — the '
        'workbook lookup itself has no 500-grade branch (known defect D7). '
        'Anchorage is not computed.',
        codeReference: 'ECP 203-2025 cl. 4-2-5-2-1, Table 4-9, p 4-53',
        trace: trace,
      );
    }
    if (!Ecp203Materials.isFcuTabulated(fcuMpa)) {
      return CalcResult.review(
        'fcu = $fcuMpa MPa is outside the tabulated 20–45 MPa bands; the '
        'lookup clamps, which is an assumption, not a code provision',
        value: v,
        codeReference: 'ECP 203-2025 Table 4-9',
        trace: trace,
      );
    }
    return CalcResult.pass(
      v,
      reason: 'ld_tens = $v bar diameters',
      codeReference: 'ECP 203-2025 Table 4-9, p 4-53',
      trace: trace,
    );
  }

  /// Development length in tension, mm: `MAX(ld_tens*d_b, 40*d_b, 300)`.
  ///
  /// Reference case: fy = 400, fcu = 30, d_b = 16 gives 800 mm, which is the
  /// cached value of `Beams!FL8` in build280.
  static CalcResult<double> developmentLengthMm({
    required double fyMpa,
    required double fcuMpa,
    required double barDiameterMm,
  }) {
    if (barDiameterMm <= 0) {
      return CalcResult.invalidInput(
        'bar diameter must be positive, got $barDiameterMm mm',
      );
    }
    final ld = ldTens(fyMpa, fcuMpa);
    if (ld.status == CalcStatus.invalidInput) {
      return CalcResult.invalidInput(ld.reason);
    }
    if (ld.status == CalcStatus.review) {
      return CalcResult.review(
        ld.reason,
        codeReference: ld.codeReference,
        trace: ld.trace,
      );
    }
    final coef = ld.value!;
    final byAnchorage = coef * barDiameterMm;
    final byMinimum = 40 * barDiameterMm;
    final v = [byAnchorage, byMinimum, 300.0].reduce((a, b) => a > b ? a : b);
    final governing = v == byAnchorage
        ? 'ld_tens*d_b'
        : v == byMinimum
        ? '40*d_b'
        : '300 mm minimum';
    return CalcResult.pass(
      v,
      reason: 'development length governed by $governing',
      codeReference: 'ECP 203-2025 cl. 4-2-5-2-1, Table 4-9',
      trace: [
        ...ld.trace,
        TraceStep(
          'Ld',
          'MAX(ld_tens*d_b, 40*d_b, 300)',
          value: '${v.toStringAsFixed(3)} mm',
          reference: 'Beams!FL8',
        ),
      ],
    );
  }
}
