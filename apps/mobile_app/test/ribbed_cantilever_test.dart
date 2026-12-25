import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/ribbed_cantilever.dart';

RibbedCantileverDesign? design({
  double spanM = 2.0,
  double wuKnm2 = 8.0,
  double? bearingMm = 250,
  double? solidPartWidthMm = 300,
}) =>
    ribbedCantileverDesign(
      spanM: spanM,
      wuKnm2: wuKnm2,
      ribSpacingM: 0.5,
      ribWidthMm: 100,
      depthMm: 300,
      coverMm: 30,
      barMm: 16,
      fcu: 25,
      fy: 400,
      bearingMm: bearingMm,
      solidPartWidthMm: solidPartWidthMm,
    );

void main() {
  test('the moment is w L^2 / 2 and the shear is w L', () {
    final d = design()!;
    expect(d.momentKNmPerM, closeTo(16.0, 1e-9));
    expect(d.shearKNPerM, closeTo(16.0, 1e-9));
    expect(d.refused, isFalse);
    expect(d.topSteel, isNotNull);
  });

  test('the sheet is told the steel is in the top face', () {
    final d = design()!;
    expect(d.notes.first, contains('TOP face'));
  });

  test('the sheet is told the depth is an input with no code limit', () {
    final d = design()!;
    expect(
      d.notes.any((n) => n.contains('The depth is an input')),
      isTrue,
    );
  });

  test('the transverse rib count names the span it was taken on', () {
    final d = design()!;
    expect(d.notes.any((n) => n.contains('2.00 m')), isTrue);
  });

  test('a bearing under 200 mm refuses and says the page', () {
    final d = design(bearingMm: 150)!;
    expect(d.refused, isTrue);
    expect(d.refusal, contains('6-2-2-4'));
  });

  test('no solid part at the support refuses', () {
    final d = design(solidPartWidthMm: null)!;
    expect(d.refused, isTrue);
    expect(d.refusal, contains('solid part'));
  });

  test('a span of zero has no design at all', () {
    expect(design(spanM: 0), isNull);
  });
}
