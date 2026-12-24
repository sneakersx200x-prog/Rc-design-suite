import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/stair_engine.dart';

void main() {
  StairInput base({double? fcu, double? fy}) =>
      StairInput(fcu: fcu, fy: fy, coverMm: 20);

  test('a stair built without a steel grade gets none, not 400', () {
    // fy is not passed at all: a constructor default would fill it in here,
    // and that is exactly the defect - a stair designed on another building's
    // steel.
    const i = StairInput(fcu: 30, coverMm: 20);
    expect(i.fy, isNull);
    expect(i.missing, contains('the steel grade f_y'));
  });

  test('a stair with no concrete grade names that one too', () {
    final i = base(fy: 400);
    expect(i.missing, contains('the concrete grade f_cu'));
    expect(i.missing, isNot(contains('the steel grade f_y')));
  });

  test('both grades present: nothing missing', () {
    expect(base(fcu: 30, fy: 400).missing, isEmpty);
  });

  test('a saved stair without f_y does not come back with 400', () {
    final j = StairInput.fromJson({'fcu': 30, 'coverMm': 20});
    expect(j.fy, isNull);
    expect(j.missing, contains('the steel grade f_y'));
  });
}
