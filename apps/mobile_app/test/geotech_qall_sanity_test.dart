import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/geotech_engine.dart';

SoilLayer layer({double cu = 0, double qAll = 0}) => SoilLayer(
  fromM: 0,
  toM: 6,
  kind: cu > 0 ? SoilKind.clay : SoilKind.sand,
  sptN: 0,
  cuKpa: cu,
  phiDeg: 0,
  gammaKnm3: 18,
  qAllKpa: qAll,
);

void main() {
  test('an allowable above ten times cu is called out, and named', () {
    final note = qAllSanityNote(layer(cu: 10, qAll: 150));
    expect(note, isNotNull);
    expect(note, contains('فحص معقولية'));
    expect(note, contains('15'));
  });

  test('a plausible pair says nothing', () {
    expect(qAllSanityNote(layer(cu: 80, qAll: 150)), isNull);
    expect(qAllSanityNote(layer(cu: 10, qAll: 50)), isNull);
  });

  test('no cu, or no q_all, is not a contradiction to report', () {
    expect(qAllSanityNote(layer(qAll: 150)), isNull);
    expect(qAllSanityNote(layer(cu: 10)), isNull);
  });
}
