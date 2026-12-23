import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/building_model.dart';

/// A hole belongs to the building, not to the site, and its id is the key an
/// edit holds on to: matching a hole by its corners breaks the first time a
/// corner moves.
void main() {
  const op = BuildingOpening(
    id: 'op-1',
    points: [(3.0, 4.0), (7.0, 4.0), (7.0, 8.0), (3.0, 8.0)],
    fromFloor: 1,
    toFloor: 7,
    kind: OpeningKind.stair,
  );

  test('the hole knows which floors it opens through', () {
    expect(op.covers(0), isFalse, reason: 'it starts at floor 1');
    expect(op.covers(1), isTrue);
    expect(op.covers(7), isTrue);
    expect(op.covers(8), isFalse);
  });

  test('no last floor means every floor above the first one it opens', () {
    const toTop = BuildingOpening(
      id: 'op-2',
      points: [(0.0, 0.0), (2.0, 0.0), (2.0, 2.0)],
      fromFloor: 2,
    );
    expect(toTop.covers(1), isFalse);
    expect(toTop.covers(2), isTrue);
    expect(toTop.covers(40), isTrue);
    expect(toTop.toFloor, isNull);
  });

  test('it round-trips as the JSON the layout work stores', () {
    final j = op.toJson();
    expect(j['id'], 'op-1');
    expect((j['points'] as List).first, [3.0, 4.0]);
    expect(j['fromFloor'], 1);
    expect(j['toFloor'], 7);
    expect(j['kind'], 'stair');

    final back = BuildingOpening.fromJson(j);
    expect(back.id, 'op-1');
    expect(back.points.length, 4);
    expect(back.points.first.$1, 3.0);
    expect(back.points.last.$2, 8.0);
    expect(back.kind, OpeningKind.stair);
    expect(back.covers(7), isTrue);
  });

  test('a hole with no kind named is a light well', () {
    final back = BuildingOpening.fromJson({
      'id': 'op-3',
      'points': [
        [0.0, 0.0],
        [1.0, 0.0],
        [1.0, 1.0],
      ],
      'fromFloor': 1,
      'toFloor': null,
    });
    expect(back.kind, OpeningKind.lightwell);
    expect(back.toFloor, isNull);
  });

  test('every kind keeps its own name in the report', () {
    for (final k in OpeningKind.values) {
      final o = BuildingOpening(
        id: 'x',
        points: const [(0.0, 0.0)],
        fromFloor: 1,
        kind: k,
      );
      expect(o.toJson()['kind'], k.name);
    }
  });
}
