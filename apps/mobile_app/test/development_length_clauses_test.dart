import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedule.dart';
import 'package:astruct/influence/development_length.dart';

// The equation behind the transcribed row, and the laps that sit on it.
//   [4-66] p.4-50: Ld = alpha beta eta (fy/gs)/(4 f_bu) * phi
//   [4-67] p.4-51: f_bu = 0.30 sqrt(fcu/gc)
//   floor p.4-51 item c: 35 phi or 400 mm in tension
//   cl. 4-2-5-3-a p.4-54: a stopped bar extends Ld + 0.30 d
//   cl. 4-2-5-4-1 p.4-57 and p.4-58: laps
// Hand-worked: f_bu(30) = 1.34164 MPa, f_bu(25) = 1.22474 MPa.

void main() {
  test('the transcribed row still governs where it exists', () {
    final r = developmentLengthMm(fcuMPa: 30, fyMPa: 400, barDiaMm: 16);
    expect(r.ldMm, closeTo(800, 1e-9)); // the printed row, 50 phi
    expect(r.blocked, isNull);
    // The equation is carried beside it: 777.8 mm. They are close and not
    // equal, and the row is the one that governs. If this ever parts by more
    // than rounding, the row and the equation disagree and a person decides.
    expect(r.formulaLdMm!, closeTo(777.8, 0.5));
  });

  test('a mix outside the row is computed from the equation, not refused', () {
    final r = developmentLengthMm(fcuMPa: 25, fyMPa: 400, barDiaMm: 16);
    expect(r.blocked, isNull);
    expect(r.ldMm!, closeTo(852.0, 1.0));
    expect(r.basis, contains('4-66'));
  });

  test('steel 240 falls to the 35 phi floor', () {
    final r = developmentLengthMm(fcuMPa: 25, fyMPa: 240, barDiaMm: 16);
    expect(r.ldMm!, closeTo(560, 1)); // 35 * 16 = 560 governs over 511
  });

  test('Ld grows with the bar and with the grade', () {
    final small = developmentLengthMm(
      fcuMPa: 25,
      fyMPa: 400,
      barDiaMm: 12,
    ).ldMm!;
    final big = developmentLengthMm(fcuMPa: 25, fyMPa: 400, barDiaMm: 20).ldMm!;
    expect(big, greaterThan(small));
    final strong = developmentLengthMm(
      fcuMPa: 25,
      fyMPa: 500,
      barDiaMm: 16,
    ).ldMm!;
    expect(strong, greaterThan(852.0));
  });

  test('a stopped bar carries Ld + 0.30 d', () {
    expect(stoppedBarExtensionM(ldM: 0.800, dMm: 559), closeTo(0.9677, 0.001));
  });

  test(
    'tension lap is Ld, and 1.3 Ld when the section is lightly reinforced',
    () {
      expect(
        lapLengthM(
          tension: true,
          memberInAxialTension: false,
          ldTensionM: 0.800,
          ldCompressionM: 0.48,
          phiMm: 16,
          fy: 400,
          asRequired: 500,
          asProvided: 1200,
        ),
        closeTo(0.800, 1e-6),
      );
      expect(
        lapLengthM(
          tension: true,
          memberInAxialTension: false,
          ldTensionM: 0.800,
          ldCompressionM: 0.48,
          phiMm: 16,
          fy: 400,
          asRequired: 500,
          asProvided: 800,
        ),
        closeTo(1.040, 0.001),
      );
    },
  );

  test('compression lap, and above 420 the larger of the two', () {
    expect(
      lapLengthM(
        tension: false,
        memberInAxialTension: false,
        ldTensionM: 1.0,
        ldCompressionM: 0.58,
        phiMm: 16,
        fy: 400,
        asRequired: 500,
        asProvided: 1200,
      ),
      closeTo(0.58, 1e-6),
    );
    expect(
      lapLengthM(
        tension: false,
        memberInAxialTension: false,
        ldTensionM: 1.0,
        ldCompressionM: 0.58,
        phiMm: 16,
        fy: 500,
        asRequired: 500,
        asProvided: 1200,
      ),
      closeTo(1.040, 0.001),
    ); // max(24 phi, 0.13 fy phi) = 1040 mm
  });

  test('no lap is offered in a member in axial tension (p.4-58 item e)', () {
    expect(
      lapLengthM(
        tension: true,
        memberInAxialTension: true,
        ldTensionM: 0.8,
        ldCompressionM: 0.48,
        phiMm: 16,
        fy: 400,
      ),
      isNull,
    );
  });

  test('a bar carries its anchorage into its length, weight and basis', () {
    final b = chooseBars(
      requiredMm2: 586,
      lengthM: 5.0,
      position: 'bottom',
      mark: 'B1',
    );
    final a = withAnchorage(b, ldM: 0.800, dMm: 409);
    expect(a.lengthM, closeTo(5.0 + 2 * (0.800 + 0.30 * 409 / 1000), 0.001));
    expect(a.weightKg, greaterThan(b.weightKg));
    expect(a.lengthBasis, contains('anchorage Ld 800 mm'));
  });
}
