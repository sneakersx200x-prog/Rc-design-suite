import 'package:engineering_units/engineering_units.dart';

import 'calc_status.dart';
import 'result.dart';

/// Concrete and steel material properties, ECP 203-2025.
///
/// Every factor below was read from the reference workbook `build280` and is
/// cited to the cell it lives in. None was recalled from memory.
class Ecp203Materials {
  /// Partial factor for concrete. Source: `جداول Tables`!C7 = 1.5.
  static const double gammaC = 1.5;

  /// Partial factor for reinforcement steel. Source: `جداول Tables`!C8 = 1.15.
  static const double gammaS = 1.15;

  /// fcd = 0.67 fcu / gamma_c. Source: `جداول Tables`!C11 = 0.67 and the
  /// Loads sheet header "إجهاد تصميم الخرسانة 0.67fcu/γc".
  static const double kFcd = 0.67;

  /// Steel modulus, MPa. Source: `جداول Tables`!C13 = 200000.
  static const double esMpa = 200000.0;

  /// Ec = ec_k * sqrt(fcu). Source: `جداول Tables`!C14 = 4400,
  /// used as `Loads!C13 = ec_k*SQRT(fcu)`.
  static const double ecCoefficient = 4400.0;

  /// fcu range over which the workbook's code tables are tabulated
  /// (`MATCH(...,{20,25,30,35,40,45},1)` in `ld_tens` and the Loads lookups).
  static const double fcuMin = 20.0;
  static const double fcuMax = 45.0;

  /// Steel grades the workbook's tables actually carry.
  static const List<double> verifiedFyGrades = [240, 280, 360, 400, 420];

  static bool isFcuTabulated(double fcu) => fcu >= fcuMin && fcu <= fcuMax;

  /// Design compressive strength of concrete, MPa.
  ///
  /// `Loads!C5 = k_fcd*fcu/gam_c`, cached 13.4 at fcu = 30.
  static CalcResult<double> fcdMpa(double fcuMpa) {
    if (fcuMpa <= 0) {
      return CalcResult.invalidInput('fcu must be positive, got $fcuMpa MPa');
    }
    final v = kFcd * fcuMpa / gammaC;
    final trace = [
      TraceStep(
        'fcd',
        'k_fcd * fcu / gamma_c',
        value: '${v.toStringAsFixed(6)} MPa',
        reference: 'Loads!C5; Tables!C7, C11',
      ),
    ];
    if (!isFcuTabulated(fcuMpa)) {
      return CalcResult.review(
        'fcu = $fcuMpa MPa is outside the tabulated 20–45 MPa range; the '
        'strength relation still applies but the code tables do not cover it',
        value: v,
        codeReference: 'ECP 203-2025 ch.4 materials',
        trace: trace,
      );
    }
    return CalcResult.pass(
      v,
      reason: 'fcd computed from fcu',
      codeReference: 'ECP 203-2025 ch.4 materials',
      trace: trace,
    );
  }

  /// Design yield strength of reinforcement, MPa: `fy / gamma_s`
  /// (`Loads!C6 = fy/gam_s`, cached 347.826 at fy = 400).
  static CalcResult<double> fydMpa(double fyMpa) {
    if (fyMpa <= 0) {
      return CalcResult.invalidInput('fy must be positive, got $fyMpa MPa');
    }
    final v = fyMpa / gammaS;
    final trace = [
      TraceStep(
        'fyd',
        'fy / gamma_s',
        value: '${v.toStringAsFixed(6)} MPa',
        reference: 'Loads!C6; Tables!C8',
      ),
    ];
    if (!verifiedFyGrades.contains(fyMpa)) {
      return CalcResult.review(
        'fy = $fyMpa MPa is not one of the grades the workbook tables carry '
        '(${verifiedFyGrades.join(", ")}); fyd is still fy/gamma_s',
        value: v,
        codeReference: 'ECP 203-2025 ch.4',
        trace: trace,
      );
    }
    return CalcResult.pass(
      v,
      reason: 'fyd computed from fy',
      codeReference: 'ECP 203-2025 ch.4',
      trace: trace,
    );
  }

  /// Secant modulus of concrete, MPa: `Ec = 4400 * sqrt(fcu)`
  /// (`Loads!C13 = ec_k*SQRT(fcu)`, cached 24099.7925 at fcu = 30).
  static CalcResult<double> ecMpa(double fcuMpa) {
    if (fcuMpa <= 0) {
      return CalcResult.invalidInput('fcu must be positive, got $fcuMpa MPa');
    }
    final v = ecCoefficient * _sqrt(fcuMpa);
    final trace = [
      TraceStep(
        'Ec',
        'ec_k * sqrt(fcu)',
        value: '${v.toStringAsFixed(6)} MPa',
        reference: 'Loads!C13; Tables!C14',
      ),
    ];
    if (!isFcuTabulated(fcuMpa)) {
      return CalcResult.review(
        'fcu = $fcuMpa MPa is outside the tabulated range',
        value: v,
        trace: trace,
      );
    }
    return CalcResult.pass(
      v,
      reason: 'Ec computed from fcu',
      codeReference: 'ECP 203-2025 ch.4 materials',
      trace: trace,
    );
  }

  /// `sqrt(fcu / gamma_c)`, used throughout the Loads sheet as `sq_fc`
  /// (`Loads!C8 = SQRT(fcu/gam_c)`, cached 4.47214 at fcu = 30).
  static CalcResult<Quantity> sqrtFcRatio(double fcuMpa) {
    if (fcuMpa <= 0) {
      return CalcResult.invalidInput('fcu must be positive, got $fcuMpa MPa');
    }
    final v = _sqrt(fcuMpa / gammaC);
    return CalcResult.pass(
      Units.megapascal
          .of(v)
          .multiply(Units.megapascal.of(1))
          .divide(Units.megapascal.of(1)),
      reason: 'sqrt(fcu/gamma_c) = ${v.toStringAsFixed(6)}',
      codeReference: 'Loads!C8',
      trace: [TraceStep('sq_fc', 'sqrt(fcu/gamma_c)', value: '$v')],
    );
  }

  /// Neutral-axis depth ratio at the balanced condition,
  /// `Loads!C14 = 0.003*Es/(0.003*Es+fyd)`, cached 0.63303 at fy = 400.
  static CalcResult<double> balancedXi(double fyMpa) {
    final fyd = fydMpa(fyMpa);
    if (fyd.status == CalcStatus.invalidInput) {
      return CalcResult.invalidInput(fyd.reason);
    }
    final f = fyd.value!;
    final v = 0.003 * esMpa / (0.003 * esMpa + f);
    return CalcResult.pass(
      v,
      reason: 'balanced neutral-axis ratio',
      codeReference: 'ECP 203-2025 ch.4',
      trace: [
        TraceStep(
          'xi_b',
          '0.003*Es/(0.003*Es+fyd)',
          value: '$v',
          reference: 'Loads!C14',
        ),
      ],
    );
  }

  static double _sqrt(double x) {
    // Newton iterations keep this package dependency-free and deterministic.
    if (x <= 0) return 0;
    var g = x > 1 ? x / 2 : 1.0;
    for (var i = 0; i < 60; i++) {
      final next = 0.5 * (g + x / g);
      if ((next - g).abs() < 1e-15) return next;
      g = next;
    }
    return g;
  }
}
