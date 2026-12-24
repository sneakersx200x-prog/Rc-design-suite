import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/design/hero_asset.dart';
import 'package:astruct/design/splash_vector.dart';

// The entry screen's plate is meant to take turns on a timer. This file tests
// what can be observed, and says in one test what cannot.
//
// It cannot be observed today, and that is the finding rather than a failure to
// write a test: the rotator starts its timer only after every plate is
// precached, and precaching does not complete under the test binding. Pumping
// six seconds three times leaves the widget on the un-keyed ground it shows
// while it is not ready, so the ValueKey<int> that carries the turn never
// exists to be read. A test written to assert the turn would pass or fail on
// something other than the turn.
//
// The fix is a seam, not a test: HeroRotator needs a way to be told its plates
// are in memory (a `ready` flag, or an injected plate list) so a test can start
// the timer the way a device does.

void main() {
  test('the opening plate is chosen by the hour, and the function is pure', () {
    expect(
      heroStartIndex(DateTime(2026, 1, 1, 20)),
      1,
      reason: 'night at 20:00',
    );
    expect(heroStartIndex(DateTime(2026, 1, 1, 12)), 0, reason: 'day at noon');
    expect(
      heroStartIndex(DateTime(2026, 1, 1, 18)),
      1,
      reason: 'sunset at 18:00',
    );
    expect(
      heroStartIndex(DateTime(2026, 1, 1, 6)),
      0,
      reason: 'sunrise at 06:00',
    );
    expect(
      heroStartIndex(DateTime(2026, 1, 1, 5, 59)),
      1,
      reason: 'before six',
    );
    expect(
      heroStartIndex(DateTime(2026, 1, 1, 17, 59)),
      0,
      reason: 'one minute before sunset is still day',
    );
  });

  testWidgets('the entry screen builds and takes no exception', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashVector()));
    await tester.pumpAndSettle();
    expect(find.byType(SplashVector), findsOneWidget);
    expect(find.byType(HeroRotator), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the rotator shows a ground, never an empty rectangle, before '
      'its plates are in memory', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: HeroRotator(startIndex: 0)),
    );
    await tester.pump();
    // The slot paints the first plate's ground colour while it waits, which is
    // what stops the entry screen flashing a hole on a slow device.
    final boxes = tester
        .widgetList<ColoredBox>(
          find.descendant(
            of: find.byType(HeroRotator),
            matching: find.byType(ColoredBox),
          ),
        )
        .toList();
    expect(boxes, isNotEmpty);
    expect(boxes.first.color, HeroPlates.grounds[0]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the turn cannot be observed under the test binding', (
    tester,
  ) async {
    // This test asserts the reason the rotation has no turn test: the keyed
    // plate never appears, so any assertion about turning would be about
    // something else. It fails the day a seam is added, which is the signal to
    // write the real one.
    await tester.pumpWidget(
      const MaterialApp(home: HeroRotator(startIndex: 0)),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pump();
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();
    final keyed = tester
        .widgetList<ColoredBox>(
          find.descendant(
            of: find.byType(HeroRotator),
            matching: find.byType(ColoredBox),
          ),
        )
        .map((w) => w.key)
        .whereType<ValueKey<int>>();
    expect(
      keyed,
      isEmpty,
      reason:
          'if this is no longer empty, the rotator has a way to be told its '
          'plates are ready and the turn can be tested for real',
    );
  });
}
