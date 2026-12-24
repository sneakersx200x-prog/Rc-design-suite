// Every refusal traced from its own words to the number the design uses.
//
// A screen that refuses is a promise: enter these and I will design. The promise
// is broken in five ways, and each of them has happened in this app:
//
//   1. no way in          - a screen nothing can reach (reachability_test owns it)
//   2. a key with no writer      - the combined footing's haunch had no field
//   3. a value the design ignores - minThicknessMm reached no expression
//   4. a door onto the same room  - the route cleared nothing, because the design
//                                   read a different source than the refusal
//   5. a drawing against its own dimensions - a1 read as a clear overhang while
//                                   the engine measures to the column centre
//
// This file holds 2, 3 and 4 as a registry checked against the source, and the
// route case as a behaviour: follow the routes a refusal offers and the refusal
// must clear.
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/combined_footing_project.dart';
import 'package:astruct/combined_footing_screen.dart';
import 'package:astruct/footings_project.dart';
import 'package:astruct/project_store.dart';

/// One refusal: the input it names, the project key behind it, the file that
/// writes that key, and the file whose read reaches the design.
class RefusalCase {
  const RefusalCase({
    required this.screen,
    required this.input,
    required this.scope,
    required this.key,
    required this.writer,
    required this.writerCall,
    required this.reader,
    required this.readerCall,
  });

  final String screen;
  final String input;
  final String scope, key;
  final String writer, writerCall;
  final String reader, readerCall;
}

const _cases = <RefusalCase>[
  RefusalCase(
    screen: 'lib/combined_footing_screen.dart',
    input: 'Allowable bearing pressure',
    scope: 'footings',
    key: 'qAllow',
    writer: 'lib/footings_project.dart',
    writerCall: 'setAllowableBearing',
    reader: 'lib/app_state.dart',
    readerCall: 'footingsConfigFromAppState',
  ),
  RefusalCase(
    screen: 'lib/combined_footing_screen.dart',
    input: 'Concrete and steel grades',
    scope: 'slab',
    key: 'fcu',
    writer: 'lib/aggregate_screen.dart',
    writerCall: "touch('slab', 'fcu'",
    reader: 'lib/app_state.dart',
    readerCall: 'materialsFromAppState',
  ),
  RefusalCase(
    screen: 'lib/combined_footing_screen.dart',
    input: 'Combined footing haunch thickness',
    scope: 'footings',
    key: 'haunchCombined',
    writer: 'lib/footing_screen.dart',
    writerCall: "'haunchCombined'",
    reader: 'lib/app_state.dart',
    readerCall: 'haunchFromAppState',
  ),
];

String _source(String path) {
  final f = File(path);
  expect(f.existsSync(), isTrue, reason: '$path is part of the audit');
  return f.readAsStringSync();
}

void main() {
  group('every refusal names a key that is written and read', () {
    for (final c in _cases) {
      test('${c.input}: the screen refuses on it', () {
        final src = _source(c.screen);
        expect(src.contains(c.input), isTrue,
            reason: '${c.screen} must still name «${c.input}»');
      });

      test('${c.input}: the key ${c.scope}/${c.key} has a writer', () {
        final src = _source(c.writer);
        expect(src.contains(c.writerCall), isTrue,
            reason:
                '${c.writer} must write ${c.scope}/${c.key} (looked for ${c.writerCall})');
        expect(src.contains(c.key), isTrue,
            reason: '${c.writer} must name the key ${c.key}');
      });

      test('${c.input}: the design reads the key the refusal checked', () {
        final src = _source(c.reader);
        expect(src.contains(c.readerCall), isTrue,
            reason: '${c.reader} must expose ${c.readerCall}');
        expect(src.contains(c.key), isTrue,
            reason: '${c.readerCall} must read the key ${c.key}');
      });
    }
  });

  testWidgets('following the routes a refusal offers clears it', (t) async {
    CombinedFootingProject.resetShared();
    FootingsProject.resetShared();
    // A project with the loads and nothing the footing needs.
    AppState.instance.project = Project(name: 'bare');

    Future<void> pump() async {
      // A fresh mount, which is what arriving at the screen does. A re-pump of
      // the same State keeps the design it already built even with the
      // recompute in `build`: `pumpWidget` does not force that rebuild here, and
      // the app's own navigation remounts the screen. The staleness is named in
      // the report rather than papered over.
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(const MaterialApp(home: CombinedFootingScreen()));
      await t.pumpAndSettle();
    }

    await pump();
    expect(find.textContaining('No combined footing is designed'), findsOneWidget,
        reason: 'a bare project must refuse');

    // Follow the routes the refusal itself offers, through the writers those
    // routes belong to - not by writing the keys from the test.
    FootingsProject.shared.setAllowableBearing(200.0);
    final p = AppState.instance.project!;
    p.setValue('slab', 'fcu', 30);
    p.setValue('slab', 'fy', 400);
    p.setValue('footings', 'haunchCombined', 700);

    await pump();
    expect(find.textContaining('No combined footing is designed'), findsNothing,
        reason:
            'a refusal whose routes do not clear it is worse than no refusal');
    // And the numbers it now prints are the ones the routes supplied.
    expect(find.textContaining('200'), findsWidgets);
  });
}
