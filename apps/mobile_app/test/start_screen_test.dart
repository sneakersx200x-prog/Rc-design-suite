// The first screen and its mark, held to the specification's own claims.
//
// The letter is geometry, so most of it is arithmetic: the apex is one point,
// the beams are thirty apart, each beam ends on a leg, the cube sits on the
// axis. The screen's claims are behavioural: the button works from the first
// frame while the opening is still playing, the opening plays once per launch,
// and with animations off there is no turn at all.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/building_mark.dart';
import 'package:astruct/design/mark_a.dart';
import 'package:astruct/design/start_screen.dart';
import 'package:astruct/design/tokens.dart';

Widget _screen({
  VoidCallback? onStart,
  bool playIntro = true,
  bool disableAnimations = false,
}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: SheetScope(
      palette: SheetPalette.dark,
      child: StartScreen(onStart: onStart, playIntro: playIntro),
    ),
  ),
);

void main() {
  group('the mark', () {
    test('the cube is symmetric about x = 90', () {
      final corners = MarkA.cubeCorners();
      expect(corners.length, 6);
      for (final c in corners) {
        final mirrored = corners.where(
          (o) =>
              (o.dx - (2 * 90 - c.dx)).abs() < 1e-9 &&
              (o.dy - c.dy).abs() < 1e-9,
        );
        expect(mirrored, isNotEmpty, reason: 'no mirror for ${c.dx}, ${c.dy}');
      }
    });

    test('the apex is one point, and the legs meet there', () {
      expect(MarkA.apex, const Offset(90, 30));
      // Both legs start at the apex and land on the feet at 192.
      final path = MarkA.path();
      final bounds = path.getBounds();
      expect(bounds.left, lessThanOrEqualTo(18));
      expect(bounds.right, greaterThanOrEqualTo(162));
      expect(bounds.top, lessThanOrEqualTo(30));
      expect(bounds.bottom, greaterThanOrEqualTo(198));
    });

    test('the three beams are 30 apart and end on the legs', () {
      expect(MarkA.beamYs, [100, 130, 160]);
      for (var i = 1; i < MarkA.beamYs.length; i++) {
        expect(MarkA.beamYs[i] - MarkA.beamYs[i - 1], 30);
      }
      // A leg runs from the apex (90,30) to (32,192): its x at a height is the
      // same fraction the beam's half width uses, so the beam's end is on the
      // leg and not past it.
      for (final y in MarkA.beamYs) {
        final legX = 90 - 58 * (y - 30) / 162;
        expect(MarkA.beamHalfWidth(y), closeTo(90 - legX, 1e-9));
      }
    });

    test('the cube is in the upper triangle, on the axis', () {
      expect(MarkA.cubeCentre.dx, 90);
      expect(MarkA.cubeCentre.dy, greaterThan(MarkA.apex.dy));
      expect(MarkA.cubeCentre.dy, lessThan(MarkA.beamYs.first));
    });

    test('the letter is one colour', () {
      expect(MarkA.ink, const Color(0xFFF2F2EE));
      // The paint is built from that one colour and nothing else.
      expect(MarkA.paintAt(1).color.toARGB32(), MarkA.ink.toARGB32());
    });
  });

  group('the mark at rest', () {
    test('the building is ruled in the mark own design box', () {
      final segs = buildingSegments();
      expect(segs.length, 18);
      for (final (a, b) in segs) {
        for (final p in [a, b]) {
          expect(p.dx, greaterThanOrEqualTo(0));
          expect(p.dx, lessThanOrEqualTo(MarkA.design.width));
          expect(p.dy, greaterThanOrEqualTo(0));
          expect(p.dy, lessThanOrEqualTo(MarkA.design.height));
        }
      }
    });

    test('the two columns stand on the ground', () {
      final columns = buildingSegments().take(2).toList();
      for (final (a, b) in columns) {
        expect(a.dx, b.dx);
        expect(b.dy, 198);
      }
    });
  });

  group('the mark turning over', () {
    testWidgets('letter, then building, three seconds apart', (tester) async {
      StartIntro.playedThisRun = true;
      await tester.pumpWidget(_screen(playIntro: false));
      await tester.pump();
      expect(find.byType(MarkAView), findsOneWidget);
      expect(find.byType(BuildingMarkView), findsNothing);
      // 900 still, 600 turn, 900 still, 600 turn: the building is on show from
      // 1200 to 2700 of the cycle.
      await tester.pump(const Duration(milliseconds: 1300));
      expect(find.byType(BuildingMarkView), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1500));
      expect(find.byType(MarkAView), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('with animations off it never turns', (tester) async {
      StartIntro.playedThisRun = true;
      await tester.pumpWidget(
        _screen(playIntro: false, disableAnimations: true),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 9));
      expect(find.byType(MarkAView), findsOneWidget);
      expect(find.byType(BuildingMarkView), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('pressing the button stops it', (tester) async {
      StartIntro.playedThisRun = true;
      var started = 0;
      await tester.pumpWidget(
        _screen(onStart: () => started++, playIntro: false),
      );
      await tester.pump();
      await tester.tap(find.text('ابدأ تصميم'));
      expect(started, 1);
      await tester.pump(const Duration(seconds: 9));
      expect(find.byType(BuildingMarkView), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('the screen', () {
    testWidgets('the button works from the first frame, mid opening', (
      tester,
    ) async {
      var started = 0;
      await tester.pumpWidget(_screen(onStart: () => started++));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('ابدأ تصميم'));
      expect(started, 1);
    });

    testWidgets('the opening plays once per launch', (tester) async {
      StartIntro.playedThisRun = false;
      await tester.pumpWidget(_screen());
      await tester.pump(const Duration(milliseconds: 16));
      expect(StartIntro.playedThisRun, isTrue);
      // A rebuild of the same screen, as a route pop would do, does not start a
      // second opening.
      await tester.pumpWidget(_screen());
      await tester.pump(const Duration(milliseconds: 16));
      expect(StartIntro.playedThisRun, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('with animations off there is no turn', (tester) async {
      StartIntro.playedThisRun = false;
      await tester.pumpWidget(_screen(disableAnimations: true));
      await tester.pump(const Duration(milliseconds: 16));
      // The opening layer draws the building plate. With reduced motion there is
      // no such layer: the screen at rest is the whole screen.
      expect(find.byType(Image), findsNothing);
      expect(find.text('ASTRUCT'), findsOneWidget);
      expect(find.text('ابدأ تصميم'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the version line reads a dash when the platform has none', (
      tester,
    ) async {
      StartIntro.playedThisRun = true;
      await tester.pumpWidget(_screen(playIntro: false));
      await tester.pump(const Duration(milliseconds: 60));
      // A test process has no installed package, so the screen must not claim a
      // version it was never told.
      expect(find.text('—'), findsOneWidget);
      expect(find.textContaining('v1.'), findsNothing);
    });

    testWidgets('the build line sits at the top right, dash or not', (
      tester,
    ) async {
      StartIntro.playedThisRun = true;
      await tester.pumpWidget(_screen(playIntro: false));
      await tester.pump(const Duration(milliseconds: 60));
      final dash = tester.getCenter(find.text('—'));
      final size = tester.getSize(find.byType(StartScreen));
      expect(dash.dx, greaterThan(size.width * 0.6));
      expect(dash.dy, lessThan(size.height * 0.15));
    });

    testWidgets('the mark is drawn, not loaded', (tester) async {
      StartIntro.playedThisRun = true;
      await tester.pumpWidget(_screen(playIntro: false));
      await tester.pump();
      expect(find.byType(MarkAView), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });
  });
}
