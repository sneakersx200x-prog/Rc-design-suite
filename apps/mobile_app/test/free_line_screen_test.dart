// The drawn-line screen: a tap places a node, two taps join them, the load sits
// on the member, and the diagrams are the engine's on the drawn model.

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/analysis/free_shape.dart';
import 'package:astruct/analysis/line_solver.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/free_line_screen.dart';
import 'package:astruct/project_store.dart';

Future<void> _loadFonts() async {
  for (final f in [
    'assets/fonts/Manrope.ttf',
    'assets/fonts/NotoSansArabic.ttf',
  ]) {
    final file = File(f);
    if (!file.existsSync()) continue;
    final loader = FontLoader(f.split('/').last.replaceAll('.ttf', ''));
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('a drawn span is solved, and says PL/4', (tester) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    // The same 6 m span the ready shape builds, drawn by hand.
    final draft = const LineDraft()
        .addNode(0, 0, support: SupportKind.pin)
        .addNode(6, 0, support: SupportKind.roller)
        .connect(0, 1)
        .addLoad(const PointLoad(member: 0, atM: 3, kN: 100));
    await tester.pumpWidget(MaterialApp(home: FreeLineScreen(initial: draft)));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 nodes'), findsOneWidget);
    expect(
      find.textContaining('150.0'),
      findsWidgets,
      reason: 'PL/4 at midspan',
    );
  });

  testWidgets('tapping two nodes draws a member', (tester) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final draft = const LineDraft()
        .addNode(0, 0, support: SupportKind.pin)
        .addNode(6, 0, support: SupportKind.roller);
    await tester.pumpWidget(MaterialApp(home: FreeLineScreen(initial: draft)));
    await tester.pumpAndSettle();
    expect(find.textContaining('no members are drawn yet'), findsOneWidget);

    final canvas = find.byKey(const ValueKey('free-line-canvas'));
    final box = tester.getRect(canvas);
    // The nodes sit at world (0,0) and (6,0): the bottom-left and the middle.
    Offset screen(double xM) =>
        Offset(box.left + xM * (box.width / 12), box.bottom - 1);
    await tester.tapAt(screen(0));
    await tester.pumpAndSettle();
    await tester.tapAt(screen(6));
    await tester.pumpAndSettle();
    expect(find.textContaining('no members are drawn yet'), findsNothing);
    expect(find.textContaining('1 members'), findsOneWidget);
  });

  testWidgets('an empty drawing says what is missing', (tester) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: FreeLineScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('no nodes are drawn yet'), findsOneWidget);
  });

  testWidgets('a drawn span under 10 kN/m gives wL^2/8 at midspan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final draft = const LineDraft()
        .addNode(0, 0, support: SupportKind.pin)
        .addNode(6, 0, support: SupportKind.roller)
        .connect(0, 1);
    await tester.pumpWidget(MaterialApp(home: FreeLineScreen(initial: draft)));
    await tester.pumpAndSettle();
    // The load is 100 kN on the last member, and a uniform load of that
    // magnitude over 6 m is 10 kN/m - so wL^2/8 = 10 x 36 / 8 = 45.
    await tester.tap(find.byKey(const ValueKey('free-load-kind-uniform')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('free-load')));
    await tester.pumpAndSettle();
    expect(find.textContaining('45.0'), findsWidgets, reason: 'wL^2/8');
  });

  testWidgets('deleting a member needs a second tap', (tester) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final draft = const LineDraft()
        .addNode(0, 0, support: SupportKind.pin)
        .addNode(6, 0, support: SupportKind.roller)
        .connect(0, 1);
    await tester.pumpWidget(MaterialApp(home: FreeLineScreen(initial: draft)));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 members'), findsOneWidget);

    final del = find.byKey(const ValueKey('free-delete-member'));
    await tester.tap(del);
    await tester.pumpAndSettle();
    // The first tap only asks.
    expect(find.text('Confirm delete'), findsOneWidget);
    expect(find.textContaining('1 members'), findsOneWidget);

    await tester.tap(del);
    await tester.pumpAndSettle();
    expect(find.textContaining('no members are drawn yet'), findsOneWidget);
  });

  testWidgets('a drawing is stored in the project and opens again', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    AppState.instance.project = Project(name: 'line test');

    final draft = const LineDraft()
        .addNode(0, 0, support: SupportKind.pin)
        .addNode(6, 0, support: SupportKind.roller)
        .connect(0, 1);
    await tester.pumpWidget(MaterialApp(home: FreeLineScreen(initial: draft)));
    await tester.pumpAndSettle();
    // An edit is what writes it: the load goes on the member.
    await tester.tap(find.byKey(const ValueKey('free-load')));
    await tester.pumpAndSettle();
    expect(AppState.instance.project!.value('line', 'draft'), isNotNull);

    // A fresh screen, opened with nothing handed to it, reads the same drawing
    // back out of the project.
    await tester.pumpWidget(const MaterialApp(home: FreeLineScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 nodes'), findsOneWidget);
    expect(find.textContaining('no nodes are drawn yet'), findsNothing);
    AppState.instance.project = null;
    // The store schedules its save: a pending timer outlives the widget tree
    // and the test binding refuses to finish with one.
    AppState.instance.store.dispose();
  });

  testWidgets('the influence line on a drawn span peaks at L/4', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 4200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final draft = const LineDraft()
        .addNode(0, 0, support: SupportKind.pin)
        .addNode(6, 0, support: SupportKind.roller)
        .connect(0, 1);
    await tester.pumpWidget(MaterialApp(home: FreeLineScreen(initial: draft)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('free-influence')), findsOneWidget);
    // The moment influence ordinate at the middle of a 6 m span is L/4 = 1.5 m,
    // and the peak is at the section itself.
    expect(find.textContaining('Peak ordinate 1.50'), findsOneWidget);
  });

  testWidgets('the influence kind and the section can be changed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 4200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final draft = const LineDraft()
        .addNode(0, 0, support: SupportKind.pin)
        .addNode(6, 0, support: SupportKind.roller)
        .connect(0, 1);
    await tester.pumpWidget(MaterialApp(home: FreeLineScreen(initial: draft)));
    await tester.pumpAndSettle();

    // The moment line at midspan peaks at L/4 = 1.5 m.
    expect(find.textContaining('Peak ordinate 1.5'), findsOneWidget);

    // The shear influence line of an interior section is x/L = 0.5 at the
    // section and zero at both ends, so 0.5 is its peak - not 1, which is the
    // end-section line.
    await tester.tap(find.byKey(const ValueKey('free-influence-shear')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Shear at 3.0 m on member 1'), findsOneWidget);
    expect(
      find.textContaining('0.50 m at 3.00 m along the line'),
      findsOneWidget,
    );

    // One step back puts the section at 2.5 m: the shear line is -2.5/6 on the
    // left and (6-2.5)/6 = 0.583 on the right, sampled at 2.6 -> 0.567.
    await tester.tap(find.byKey(const ValueKey('free-section-back')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Shear at 2.5 m on member 1'), findsOneWidget);
    expect(
      find.textContaining('Peak ordinate 0.58 m at 2.50 m'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('free-section-fwd')));
    await tester.pumpAndSettle();

    // Moving the section to 1.5 m moves the moment peak to x(L-x)/L = 1.125.
    await tester.tap(find.byKey(const ValueKey('free-influence-moment')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const ValueKey('free-section-back')));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('at 1.5 m on member 1'), findsOneWidget);
    expect(find.textContaining('Peak ordinate 1.1'), findsOneWidget);
    expect(find.textContaining('at 1.50 m along the line'), findsOneWidget);
  });
}
