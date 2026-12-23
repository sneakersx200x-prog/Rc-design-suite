// Which continuous edges a panel has, and which direction each one belongs to.
//
// The screen designs a panel and checks it from this one number. It used to be
// the literals 1 and 1 - the sheet's own panel - and the two directions were
// then read the wrong way round: the edges at y0 and y1 are the ends of the y
// span, so on a 5 m by 6 m panel they continue the 6 m span, not the 5 m one.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/slab_panel_continuity.dart';

PanelNode panel(String id, double x0, double y0, double x1, double y1) =>
    PanelNode(
      id: id,
      i: 0,
      j: 0,
      x0: x0,
      x1: x1,
      y0: y0,
      y1: y1,
      areaM2: (x1 - x0) * (y1 - y0),
      loadKN: 0,
    );

void main() {
  // The panel under test: 5 m in x, 6 m in y, so its short span is the x one.
  final p = panel('P1', 0, 0, 5, 6);

  test('a panel alone on the floor is simply supported both ways', () {
    final c = panelContinuity(p, [p]);
    expect(c.shortSide, 0);
    expect(c.longSide, 0);
  });

  test(
    'a neighbour to the north continues the long span, not the short one',
    () {
      final c = panelContinuity(p, [p, panel('P2', 0, 6, 5, 12)]);
      expect(c.longSide, 1);
      expect(c.shortSide, 0);
    },
  );

  test('neighbours west and east continue the short span twice', () {
    final c = panelContinuity(p, [
      p,
      panel('P2', -5, 0, 0, 6),
      panel('P3', 5, 0, 10, 6),
    ]);
    expect(c.shortSide, 2);
    expect(c.longSide, 0);
  });

  test('neighbours north and south continue the long span twice', () {
    final c = panelContinuity(p, [
      p,
      panel('P2', 0, 6, 5, 12),
      panel('P3', 0, -6, 5, 0),
    ]);
    expect(c.longSide, 2);
    expect(c.shortSide, 0);
  });

  test('a panel that is long in x reads the other way round', () {
    // 6 m in x and 5 m in y: the short span is now the y one, and the edges at
    // y0 and y1 are the ones that bound it.
    final q = panel('Q1', 0, 0, 6, 5);
    final c = panelContinuity(q, [
      q,
      panel('Q2', 0, 5, 6, 10),
      panel('Q3', 0, -5, 6, 0),
    ]);
    expect(c.shortSide, 2);
    expect(c.longSide, 0);
  });

  test('a panel that only touches at a corner shares no edge', () {
    final c = panelContinuity(p, [p, panel('P2', 5, 6, 10, 12)]);
    expect(c.shortSide, 0);
    expect(c.longSide, 0);
  });

  test('a neighbour that only half laps the edge still continues it', () {
    final c = panelContinuity(p, [p, panel('P2', 2.5, 6, 7.5, 12)]);
    expect(c.longSide, 1);
  });
}
