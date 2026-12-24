import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/geotech_engine.dart';

String hole(String layers) =>
    '[{"id":"BH-1","x":0,"y":0,"gwt":4,"groundLevel":12,"layers":$layers}]';

void main() {
  test('gap between layers is refused, not silently patched', () {
    final r = readBoreholes(
      hole(
        '[{"from":0,"to":1.5,"kind":1,"gamma":18},'
        '{"from":2.5,"to":6,"kind":4,"cu":80,"gamma":19}]',
      ),
    );
    expect(r.error, isNotEmpty);
    expect(r.error, contains('فجوة'));
    expect(r.holes, isEmpty);
  });

  test('overlap between layers is refused', () {
    final r = readBoreholes(
      hole(
        '[{"from":0,"to":2,"kind":1,"gamma":18},'
        '{"from":1.5,"to":6,"kind":4,"cu":80,"gamma":19}]',
      ),
    );
    expect(r.error, isNotEmpty);
    expect(r.error, contains('تراكب'));
  });

  test('first layer must start at ground level 0', () {
    final r = readBoreholes(
      hole('[{"from":1,"to":6,"kind":4,"cu":80,"gamma":19}]'),
    );
    expect(r.error, isNotEmpty);
    expect(r.error, contains('مش من منسوب 0'));
  });

  test('a repeated kind is allowed when the levels are contiguous', () {
    final r = readBoreholes(
      hole(
        '[{"from":0,"to":1.5,"kind":1,"gamma":18},'
        '{"from":1.5,"to":6,"kind":4,"cu":80,"gamma":19},'
        '{"from":6,"to":15,"kind":1,"gamma":18}]',
      ),
    );
    expect(r.error, isEmpty);
    expect(r.holes.single.layers.length, 3);
  });
}
