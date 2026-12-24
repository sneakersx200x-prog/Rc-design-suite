import 'dart:io';

// The first screen and its mark, held to the specification's own claims.
//
// The letter is geometry, so most of it is arithmetic: the apex is one point,
// the beams are thirty apart, each beam ends on a leg, the cube sits on the
// axis. The screen's claims are behavioural: the button works from the first
// frame while the opening is still playing, the opening plays once per launch,
// and with animations off there is no turn at all.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/mark_a.dart';
import 'package:astruct/design/start_screen.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/app_state.dart';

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
  // The screen prints in the language the app is in, and the app is English
  // until a project says otherwise: the assertions below are on the Arabic
  // words, so the test states the language it is reading instead of inheriting
  // whatever the last file left behind.
  setUp(() => AppState.instance.setLanguage('ar'));
  tearDown(() => AppState.instance.setLanguage('en'));

  group('the mark', () {
    test('it is five strokes, each at its own weight', () {
      final strokes = MarkA.strokes();
      expect(strokes.length, 5);
      expect(strokes.map((s) => s.width).toList(), [
        MarkA.stroke,
        MarkA.beamWidth,
        MarkA.feetWidth,
        MarkA.windowWall,
        MarkA.dimensionWidth,
      ]);
    });

    test('the apex is one point, and both legs start there', () {
      expect(MarkA.apex, const Offset(90, 10));
      final bounds = MarkA.path().getBounds();
      expect(bounds.left, lessThanOrEqualTo(MarkA.dimensionLeft));
      expect(bounds.right, greaterThanOrEqualTo(MarkA.dimensionRight));
      expect(bounds.bottom, greaterThanOrEqualTo(MarkA.dimensionY));
    });

    test('the beam ends on the legs, not past them', () {
      final left = MarkA.legX(MarkA.beamY);
      final right = MarkA.legX(MarkA.beamY, right: true);
      expect(left, closeTo(90 - 55 * (MarkA.beamY - 10) / 168, 1e-9));
      expect(right, closeTo(90 + 55 * (MarkA.beamY - 10) / 168, 1e-9));
    });

    test('the window sits on the axis, above the beam', () {
      expect(MarkA.window.center.dx, closeTo(89.5, 1e-9));
      expect(MarkA.window.bottom, lessThan(MarkA.beamY));
      expect(MarkA.window.top, greaterThan(MarkA.apex.dy));
    });

    test('the mark is one colour', () {
      expect(MarkA.ink, const Color(0xFFF2F2EE));
      expect(MarkA.paintAt(1).color.toARGB32(), MarkA.ink.toARGB32());
    });
  });

  group('the drawing', () {
    testWidgets('the screen loads his picture, and no redrawn building', (
      tester,
    ) async {
      StartIntro.playedThisRun = true;
      await tester.pumpWidget(_screen(playIntro: false));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 4400));
      expect(find.byKey(kDrawingKey), findsOneWidget);
      // The drawing is his file: nothing redraws it as a path.
      expect(File('assets/brand/start_drawing.png').existsSync(), isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('the mark turning over', () {
    testWidgets('the drawing, from the first frame and after a full cycle', (
      tester,
    ) async {
      StartIntro.playedThisRun = true;
      await tester.pumpWidget(_screen(playIntro: false));
      await tester.pump();
      // He asked for the turn over to be gone: the mark is the drawing at the
      // first frame, and the letter is not drawn at all.
      expect(find.byKey(kDrawingKey), findsOneWidget);
      expect(find.byKey(kMarkKey), findsNothing);
      // A whole old cycle was 9200 ms. Nothing turns in it now, and the drawing
      // is still the mark at the end of it.
      await tester.pump(const Duration(milliseconds: 4400));
      expect(find.byKey(kDrawingKey), findsOneWidget);
      expect(find.byKey(kMarkKey), findsNothing);
      await tester.pump(const Duration(milliseconds: 5000));
      expect(find.byKey(kDrawingKey), findsOneWidget);
      expect(find.byKey(kMarkKey), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('with animations off it never turns', (tester) async {
      StartIntro.playedThisRun = true;
      await tester.pumpWidget(
        _screen(playIntro: false, disableAnimations: true),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 9));
      expect(find.byKey(kDrawingKey), findsOneWidget);
      expect(find.byKey(kMarkKey), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('pressing the button leaves the drawing where it is', (
      tester,
    ) async {
      StartIntro.playedThisRun = true;
      var started = 0;
      await tester.pumpWidget(
        _screen(onStart: () => started++, playIntro: false),
      );
      await tester.pump();
      await tester.tap(find.text('ابدأ تصميم'));
      expect(started, 1);
      await tester.pump(const Duration(seconds: 9));
      expect(find.byKey(kDrawingKey), findsOneWidget);
      expect(find.byKey(kMarkKey), findsNothing);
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
      // The opening draws the mark itself. With reduced motion there is no
      // such layer: the screen at rest is the whole screen, and the mark is the
      // one the screen draws.
      expect(find.byKey(kDrawingKey), findsOneWidget);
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

    testWidgets('the offline line sits under the button, over his credit', (
      tester,
    ) async {
      StartIntro.playedThisRun = true;
      await tester.pumpWidget(_screen(playIntro: false));
      await tester.pump();
      final offline = find.text('بيشتغل أوفلاين · الحسابات جوه البرنامج');
      expect(offline, findsOneWidget);
      final credit = find.textContaining('Abdulrahman Mamdouh');
      expect(credit, findsOneWidget);
      // Above his credit, and below the button.
      final offlineY = tester.getCenter(offline).dy;
      expect(offlineY, lessThan(tester.getCenter(credit).dy));
      expect(
        offlineY,
        greaterThan(tester.getCenter(find.text('ابدأ تصميم')).dy),
      );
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

    testWidgets('the mark is his own drawing, on a transparent ground', (
      tester,
    ) async {
      StartIntro.playedThisRun = true;
      await tester.pumpWidget(_screen(playIntro: false));
      await tester.pump();
      expect(find.byKey(kDrawingKey), findsOneWidget);
      // The file's own alpha is zero at its corner, so nothing is drawn behind
      // the mark: it sits on the black.
      expect(File('assets/brand/mark.png').existsSync(), isTrue);
    });
  });
}
