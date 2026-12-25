@Tags(['golden'])
library;

// The internal-forces screen, rendered headlessly at a phone's size so the
// drawing and the numbers can be looked at without a device.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/analysis/line_shapes.dart';
import 'package:astruct/analysis/line_solver.dart';
import 'package:astruct/design/system/tokens.dart';
import 'package:astruct/force_line_screen.dart';
import 'package:astruct/free_line_screen.dart';
import 'package:astruct/tools_screen.dart';

import 'app_frame.dart';

Future<void> _loadFonts() async {
  const latin = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf';
  const arabic = '/usr/share/fonts/truetype/noto/NotoNaskhArabic-Regular.ttf';
  final loader = FontLoader('Roboto');
  for (final path in [latin, arabic]) {
    final file = File(path);
    if (!file.existsSync()) throw StateError('font not found: $path');
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await loader.load();

  for (final name in ['Manrope', 'NotoSansArabic']) {
    final file = File('assets/fonts/$name.ttf');
    if (!file.existsSync()) continue;
    final l = FontLoader(name);
    l.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await l.load();
  }

  final icons = File(
    '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    final l = FontLoader('MaterialIcons');
    l.addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await l.load();
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(360, 1750),
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAstructTheme(Brightness.dark),
      home: child,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a support can be changed, and a line with no load path says so',
      (tester) async {
    await _pump(tester, const ForceLineScreen());

    /// Tap the support chip for [node] until it reads [word].
    Future<void> setSupport(int node, String word) async {
      for (var i = 0; i < 5; i++) {
        final chip = find.byKey(ValueKey('support-node-$node'));
        if (tester.widget<GestureDetector>(chip).child is Container) {
          // read the label under the chip
          final label = tester.widget<Text>(
            find.descendant(of: chip, matching: find.byType(Text)),
          );
          if (label.data!.toLowerCase().contains(word.toLowerCase())) return;
        }
        await tester.tap(chip);
        await tester.pumpAndSettle();
      }
    }

    // A simple beam: pin and roller, PL/4 = 150 at midspan under 100 kN.
    expect(find.textContaining('150.0'), findsWidgets);

    // Both ends fixed: the same span, a different structure, PL/8 = 100.
    await setSupport(0, 'Fixed');
    await setSupport(1, 'Fixed');
    expect(
      find.textContaining('150.0 / 0.0'),
      findsNothing,
      reason: 'a fixed-fixed span does not carry PL/4 at midspan',
    );

    // And the check block does not claim a verdict: the formula it carries is
    // written for a pin and a roller, and this is another structure. A
    // disagreement here would be the formula's, reported as the engine's.
    expect(find.textContaining('No closed form for this support arrangement'), findsWidgets);
    expect(find.textContaining('DISAGREES'), findsNothing);
    expect(find.textContaining('AGREES'), findsNothing);

    // Both ends free: nothing resists the beam. The screen says so and prints
    // no numbers at all.
    await setSupport(0, 'Free');
    await setSupport(1, 'Free');
    expect(find.textContaining('Unstable'), findsWidgets);
    expect(find.byKey(const ValueKey('panel-bmd')), findsNothing);
    expect(find.byKey(const ValueKey('envelope-table')), findsNothing);
  });

  testWidgets('the screen opens from the Tools page', (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(const ToolsScreen(), brightness: Brightness.dark),
    );
    await tester.pumpAndSettle();
    final link = find.byKey(const ValueKey('tools-link-internal-forces'));
    expect(link, findsOneWidget, reason: 'no internal forces link on Tools');
    await tester.ensureVisible(link);
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.byType(ForceLineScreen), findsOneWidget);

    // And the drawn line has its own door beside it.
    final back = tester.state<NavigatorState>(find.byType(Navigator));
    back.pop();
    await tester.pumpAndSettle();
    final draw = find.byKey(const ValueKey('tools-link-draw-a-line'));
    expect(draw, findsOneWidget, reason: 'no draw-a-line link on Tools');
    await tester.ensureVisible(draw);
    await tester.pumpAndSettle();
    await tester.tap(draw);
    await tester.pumpAndSettle();
    expect(find.byType(FreeLineScreen), findsOneWidget);
  });

  testWidgets('the screen draws the reference case and states its numbers', (
    tester,
  ) async {
    await _pump(tester, const ForceLineScreen());
    // A simple beam, 6 m, 100 kN at midspan: PL/4 = 150 kN.m, V = 50 kN.
    expect(find.textContaining('150.0'), findsWidgets);
    expect(find.textContaining('ARITHMETIC ONLY'), findsWidgets);
  });

  testWidgets('dragging the load moves it and every panel follows in the same '
      'frame', (tester) async {
    await _pump(tester, const ForceLineScreen());
    final before = tester
        .widget<Text>(find.textContaining('at 3.00 m').first)
        .data!;

    await tester.drag(
      find.byKey(const ValueKey('force-line-drag')),
      const Offset(-70, 0),
    );
    await tester.pump();

    final after = tester.widget<Text>(find.textContaining('kN ·').first).data!;
    expect(after, isNot(before), reason: 'the load did not move with the drag');

    // The case under the load is no longer PL/4 = 150 at midspan. The
    // envelope still reaches 150, because a moving load passes through
    // midspan whatever the finger does - that is what an envelope is.
    expect(find.textContaining('150.0 / 0.0'), findsNothing);
  });

  testWidgets('a continuous three-span beam, drawn after a real solve', (
    tester,
  ) async {
    await _pump(
      tester,
      const ForceLineScreen(initialKind: LineShapeKind.continuous3),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/force_line_screen.png'),
    );
  });

  testWidgets('the influence-line tab, on a continuous beam', (tester) async {
    await _pump(
      tester,
      const ForceLineScreen(initialKind: LineShapeKind.continuous3),
    );
    await tester.tap(find.text('INFLUENCE LINES'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Influence line'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/force_line_influence.png'),
    );
  });

  testWidgets('the influence line of the midspan moment is the reference '
      'triangle: 1 at the section, 0 at the supports', (tester) async {
    final shape = buildShape(LineShapeKind.simple, spanM: 6);
    final line = influenceAtSection(
      shape.model.withLoads(const [PointLoad(member: 0, atM: 3, kN: 100)]),
      0,
      3,
      ResponseKind.moment,
    );
    expect(line.at(0), closeTo(0, 1e-9));
    expect(line.at(6), closeTo(0, 1e-9));
    expect(line.maxOrdinate, closeTo(1.5, 1e-6));
    expect(line.maxAtM, closeTo(3, 1e-9));
  });
}

// The screen has to be reachable from where a reader looks for it: the Tools
// page, under the influence-line entry, where the internal forces link sits.
// A screen that only exists in a test is not a screen the engineer can open.
