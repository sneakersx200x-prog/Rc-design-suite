// Every design screen at the smallest phone the app is used on, with the text
// at 1.5 scale.
//
// A refusal that renders off-screen is indistinguishable from a silent
// failure: the app is right, the sentence is right, and the user cannot read
// either. This sweep found two - the footing screen's allowable row, where the
// line 'not entered: no footing is designed' was pushed 73 pixels past the
// edge, and the bar schedule's 'Counted so far' stat, whose sentence was cut
// at the same width. Both were Rows that could not wrap.
//
// The check is the framework's own overflow error, so it fails on the geometry
// rather than on a picture nobody re-records.
//
// WHAT IT COVERS: nine design screens in their empty state, and the footings
// screen with a design on it, at 360 x 780 with the text at 1.5. 1.5 is the
// largest scale a phone user commonly sets; 2.0 is Android's ceiling and is
// covered by the Wind sheet's own file. 3.0 is not reachable on a phone, and
// this sweep does not claim it - a sweep that silently stops at 2.0 invites
// someone to assume it covers everything.
//
// ADDING A SCREEN: put it in the map below with a name and its widget. The
// pattern is one screen, a 360 x 780 surface, text at 1.5, FlutterError.onError
// captured, and an assertion that no captured error contains 'overflowed'.
// A screen whose designed state needs a project fixture gets a second case with
// that fixture; the empty state alone does not cover it.

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/bar_schedules_screen.dart';
import 'package:astruct/beams_screen.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/combined_footing_screen.dart';
import 'package:astruct/footing_screen.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/pile_cap_screen.dart';
import 'package:astruct/slab_screen.dart';
import 'package:astruct/stairs_screen.dart';
import 'package:astruct/walls_screen.dart';

void main() {
  setUp(FootingsProject.resetShared);

  final screens = <String, Widget>{
    'footings': const FootingScreen(),
    'walls': const WallsScreen(),
    'beams': const BeamsScreen(),
    'columns': const ColumnScreen(),
    'slab': const SlabScreen(),
    'stairs': const StairsScreen(),
    'pile cap': const PileCapScreen(),
    'combined footing': const CombinedFootingScreen(),
    'bar schedules': const BarSchedulesScreen(),
  };

  screens.forEach((name, screen) {
    testWidgets('$name lays out at 360 dp and 1.5 text scale', (t) async {
      final errors = <String>[];
      final previous = FlutterError.onError;
      FlutterError.onError = (d) => errors.add(d.toString());
      t.view.physicalSize = const Size(360, 780);
      t.view.devicePixelRatio = 1.0;
      t.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpWidget(
        MaterialApp(debugShowCheckedModeBanner: false, home: screen),
      );
      await t.pumpAndSettle();
      FlutterError.onError = previous;
      final overflow = errors.where((e) => e.contains('overflowed')).toList();
      expect(
        overflow,
        isEmpty,
        reason: overflow.isEmpty
            ? null
            : overflow.first.split('\n').take(3).join(' '),
      );
    });
  });

  // The design path as well as the refusal path: the rows a design fills carry
  // more text than the empty state does.
  testWidgets('footings with a design lays out at 360 dp and 1.5 scale', (
    t,
  ) async {
    FootingsProject.shared.setAllowableBearing(200);
    final errors = <String>[];
    final previous = FlutterError.onError;
    FlutterError.onError = (d) => errors.add(d.toString());
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1.0;
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: FootingScreen(),
      ),
    );
    await t.pumpAndSettle();
    FlutterError.onError = previous;
    final overflow = errors.where((e) => e.contains('overflowed')).toList();
    expect(
      overflow,
      isEmpty,
      reason: overflow.isEmpty
          ? null
          : overflow.first.split('\n').take(3).join(' '),
    );
  });
}
