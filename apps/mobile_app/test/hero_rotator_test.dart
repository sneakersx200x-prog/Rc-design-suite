// The rotation is the one part of the entry screen that cannot be seen in a
// still: it changes over time, and a screenshot proves nothing about it.
//
// The loader seam exists for these tests. `precacheImage` does not settle
// under the test binding, so a rotator that waited on it would never start
// its timer and a test would then assert against something that had not
// rotated. Injecting a loader that completes at once starts the timer through
// the same code the device runs.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/design/hero_asset.dart';

const _plates = [
  HeroPlate(
    asset: 'a.webp',
    ground: Color(0xFF000000),
    light: true,
    contentTop: 0.4,
  ),
  HeroPlate(
    asset: 'b.webp',
    ground: Color(0xFF000000),
    light: true,
    contentTop: 0.4,
  ),
  HeroPlate(
    asset: 'c.webp',
    ground: Color(0xFF000000),
    light: true,
    contentTop: 0.4,
  ),
];

Widget _host({int start = 0, bool still = false}) {
  final rotator = HeroRotator(
    plates: _plates,
    startIndex: start,
    hold: const Duration(seconds: 5),
    fadeOut: const Duration(milliseconds: 200),
    fadeIn: const Duration(milliseconds: 300),
    fallback: const SizedBox.shrink(),
    loader: (context, plates) async {},
  );
  final body = still
      ? MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 800),
            disableAnimations: true,
          ),
          child: rotator,
        )
      : rotator;
  return MaterialApp(home: Scaffold(body: body));
}

/// Two frames: the first runs the post-frame precache, the second rebuilds
/// with the result. One is not enough — the loader completes on the microtask
/// queue, so the first frame still shows the black ground.
Future<void> _loaded(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

/// The plate on screen once the crossfade has finished.
String? _shownPlate(WidgetTester tester) {
  final images = tester.widgetList<Image>(find.byType(Image)).toList();
  if (images.isEmpty) return null;
  final image = images.last.image;
  return image is AssetImage ? image.assetName : null;
}

void main() {
  testWidgets('the plate changes after the hold, and the key with it', (
    tester,
  ) async {
    await tester.pumpWidget(_host());
    await _loaded(tester);

    expect(find.byKey(const ValueKey<int>(0)), findsOneWidget);
    expect(_shownPlate(tester), 'a.webp');

    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 1400)); // the crossfade

    expect(find.byKey(const ValueKey<int>(1)), findsOneWidget);
    expect(find.byKey(const ValueKey<int>(0)), findsNothing);
    expect(_shownPlate(tester), 'b.webp');
  });

  testWidgets('the next plate is the next one in the list', (tester) async {
    await tester.pumpWidget(_host());
    await _loaded(tester);

    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 1400));
    expect(_shownPlate(tester), 'b.webp');

    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 1400));
    expect(_shownPlate(tester), 'c.webp');

    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 1400));
    expect(_shownPlate(tester), 'a.webp');
  });

  testWidgets('a device that asked for no animation gets one plate', (
    tester,
  ) async {
    await tester.pumpWidget(_host(still: true));
    await _loaded(tester);

    await tester.pump(const Duration(seconds: 20));
    expect(_shownPlate(tester), 'a.webp');
    expect(find.byKey(const ValueKey<int>(0)), findsOneWidget);
  });

  testWidgets('the timer stops when the screen goes', (tester) async {
    await tester.pumpWidget(_host());
    await _loaded(tester);
    expect(find.byKey(const ValueKey<int>(0)), findsOneWidget);

    // Replacing the tree disposes the rotator. If its timer were still live
    // the test would fail at teardown with a pending timer.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  });
}
