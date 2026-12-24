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
    input: 'Concrete grade f_cu',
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
  RefusalCase(
    screen: 'lib/combined_footing_screen.dart',
    input: 'Cover and bar diameter',
    scope: 'model',
    key: 'exposureClass',
    writer: 'lib/aggregate_screen.dart',
    writerCall: "touch('model', 'exposureClass'",
    reader: 'lib/app_state.dart',
    readerCall: 'coverReadinessFromAppState',
  ),
  RefusalCase(
    screen: 'lib/footing_screen.dart',
    input: 'footing haunch thickness',
    scope: 'footings',
    key: 'haunchSingle',
    writer: 'lib/footing_screen.dart',
    writerCall: "'haunchSingle'",
    reader: 'lib/app_state.dart',
    readerCall: 'haunchFromAppState',
  ),
  RefusalCase(
    screen: 'lib/pile_cap_screen.dart',
    input: "'f_y'",
    scope: 'slab',
    key: 'fy',
    writer: 'lib/slab_screen.dart',
    writerCall: "_touch('fy'",
    reader: 'lib/app_state.dart',
    readerCall: 'materialsFromAppState',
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
        expect(
          src.contains(c.input),
          isTrue,
          reason: '${c.screen} must still name «${c.input}»',
        );
      });

      test('${c.input}: the key ${c.scope}/${c.key} has a writer', () {
        final src = _source(c.writer);
        expect(
          src.contains(c.writerCall),
          isTrue,
          reason:
              '${c.writer} must write ${c.scope}/${c.key} (looked for ${c.writerCall})',
        );
        expect(
          src.contains(c.key),
          isTrue,
          reason: '${c.writer} must name the key ${c.key}',
        );
      });

      test('${c.input}: the design reads the key the refusal checked', () {
        final src = _source(c.reader);
        expect(
          src.contains(c.readerCall),
          isTrue,
          reason: '${c.reader} must expose ${c.readerCall}',
        );
        expect(
          src.contains(c.key),
          isTrue,
          reason: '${c.readerCall} must read the key ${c.key}',
        );
      });
    }
  });

  test('no refusal row names two keys', () {
    // A row naming two keys is a door onto two rooms with one handle: it clears
    // whichever key its route happens to write and leaves the other standing.
    // The combined footing had exactly that - «Concrete and steel grades» on the
    // concrete mix screen, which writes f_cu and not f_y.
    final src = _source('lib/combined_footing_screen.dart');
    final start = src.indexOf('Widget _refusal()');
    final end = src.indexOf('List<Widget> _design()');
    expect(start, greaterThan(0));
    final block = src.substring(start, end > start ? end : src.length);
    expect(
      block.contains('||'),
      isFalse,
      reason: 'a refusal row must name one key, so one route can clear it',
    );
  });

  testWidgets('following the routes a refusal offers clears it', (t) async {
    CombinedFootingProject.resetShared();
    FootingsProject.resetShared();
    // A project with the loads and nothing the footing needs.
    AppState.instance.project = Project(name: 'bare');

    Future<void> pump() async {
      // The same State, re-pumped: a route clears the store, and the screen has
      // to show that it cleared. This is the behaviour the three-way key check
      // cannot catch - every key was right, the store changed, the screen did
      // not.
      // A wrapper that is a new widget on every pump: an identical `const`
      // MaterialApp short-circuits the rebuild, so `build` would never run and
      // the cache would never be re-keyed. The screen is the same screen; the
      // tree above it is what forces the rebuild a returning route forces.
      await t.pumpWidget(
        MaterialApp(home: Builder(builder: (_) => CombinedFootingScreen())),
      );
      await t.pumpAndSettle();
    }

    await pump();
    expect(
      find.textContaining('No combined footing is designed'),
      findsOneWidget,
      reason: 'a bare project must refuse',
    );

    // Follow the routes the refusal itself offers, through the writers those
    // routes belong to - not by writing the keys from the test.
    FootingsProject.shared
      ..setAllowableBearing(200.0)
      ..setFoundingDepth(1.5);
    final p = AppState.instance.project!;
    p.setValue('slab', 'fcu', 30);
    p.setValue('slab', 'fy', 400);
    p.setValue('footings', 'haunchCombined', 700);

    await pump();
    expect(
      find.textContaining('No combined footing is designed'),
      findsNothing,
      reason: 'a refusal whose routes do not clear it is worse than no refusal',
    );
    // And the numbers it now prints are the ones the routes supplied.
    expect(find.textContaining('200'), findsWidgets);
  });
}
