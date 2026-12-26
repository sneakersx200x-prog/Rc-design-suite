@Tags(['golden'])
library;

// The aggregate screen, recorded as it is drawn: at 360 x 744 with the text at
// 1.5, empty and with a design on it. The pictures are the evidence, so they
// are taken from the screen and not from a description of it.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/aggregate_screen.dart';
import 'package:astruct/app_state.dart';

import 'app_frame.dart';

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
    'MaterialIcons': 'test/fixtures/fonts/MaterialIcons-Regular.otf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

Directory _shots() {
  final dir = Directory('${Directory.current.path}/test/goldens');
  return dir.existsSync()
      ? dir
      : Directory.systemTemp.createTempSync('astruct-shots');
}

Widget _scaled(Widget child) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: const TextScaler.linear(1.5)),
    child: child,
  ),
);

void _empty() {
  AppState.instance.project = null;
  AppState.instance.startProjectIfNone('aggregate empty');
}

void _filled() {
  AppState.instance.project = null;
  final p = AppState.instance.startProjectIfNone('aggregate filled');
  void set(String m, String k, Object v) => p.setValue(m, k, v);
  set('aggregate', 'nominalMaxMm', 20.0);
  set('aggregate', 'sizeConfirmed', 'true');
  set('aggregate', 'market', 'crushedStone');
  set('aggregate', 'kind', 'silicate');
  set('aggregate', 'kind', 'siliceous');
  set('aggregate', 'kindConfirmed', 'true');
  set('aggregate', 'member', 'beam');
  set('aggregate', 'formwork', 250.0);
  set('aggregate', 'clearSpacing', 45.0);
  set('aggregate', 'largestBar', 16.0);
  set('model', 'exposureClass', 2);
  set('model', 'fcu', 30.0);
  AppState.instance.valueRevision.value++;
}

Future<void> _shoot(
  WidgetTester tester,
  String name, {
  required double scroll,
}) async {
  tester.view.physicalSize = const Size(1080, 2232);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    appFrame(_scaled(const AggregateScreen()), language: 'ar'),
  );
  await tester.pumpAndSettle();

  if (scroll > 0) {
    await tester.drag(find.byType(Scrollable).first, Offset(0, -scroll));
    await tester.pumpAndSettle();
  }

  final dir = _shots();
  await expectLater(
    find.byType(AggregateScreen),
    matchesGoldenFile('${dir.path}/$name.png'),
  );
  // The screen debounces its save; the timer has to run out before the test
  // ends or the binding reports a pending timer instead of a picture.
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  setUp(_loadFonts);

  testWidgets('empty, top', (t) async {
    _empty();
    await _shoot(t, 'agg_empty_top', scroll: 0);
  });
  testWidgets('empty, middle', (t) async {
    _empty();
    await _shoot(t, 'agg_empty_mid', scroll: 700);
  });
  testWidgets('empty, bottom', (t) async {
    _empty();
    await _shoot(t, 'agg_empty_bot', scroll: 1600);
  });
  testWidgets('filled, top', (t) async {
    _filled();
    await _shoot(t, 'agg_filled_top', scroll: 0);
  });
  testWidgets('filled, middle', (t) async {
    _filled();
    await _shoot(t, 'agg_filled_mid', scroll: 700);
  });
  testWidgets('filled, results', (t) async {
    _filled();
    await _shoot(t, 'agg_filled_results', scroll: 1500);
  });
  testWidgets('filled, bottom', (t) async {
    _filled();
    await _shoot(t, 'agg_filled_bot', scroll: 2300);
  });
  testWidgets('the same screen on paper', (tester) async {
    _filled();
    tester.view.physicalSize = const Size(1080, 2232);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(
        _scaled(const AggregateScreen()),
        brightness: Brightness.light,
        language: 'ar',
      ),
    );
    await tester.pumpAndSettle();
    final dir = _shots();
    await expectLater(
      find.byType(AggregateScreen),
      matchesGoldenFile('${dir.path}/agg_light.png'),
    );
    await tester.pump(const Duration(seconds: 2));
  });
  testWidgets('a column, with its own least dimension', (tester) async {
    _filled();
    AppState.instance.touch('aggregate', 'member', 'column');
    tester.view.physicalSize = const Size(1080, 2232);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(_scaled(const AggregateScreen()), language: 'ar'),
    );
    await tester.pumpAndSettle();
    // The column block sits at the foot of the results, past several screens of
    // limits; the list is dragged to it the way a reader gets there.
    for (var i = 0; i < 4; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
      await tester.pumpAndSettle();
    }
    final dir = _shots();
    await expectLater(
      find.byType(AggregateScreen),
      matchesGoldenFile('${dir.path}/agg_column.png'),
    );
    await tester.pump(const Duration(seconds: 2));
  });
  _chooserTests();
}

// The chooser: the 3D shapes the screen opens, and what the size field reads
// after a choice comes back from it.
void _chooserTests() {
  testWidgets('the chooser, open', (tester) async {
    _filled();
    tester.view.physicalSize = const Size(1080, 2232);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(_scaled(const AggregateScreen()), language: 'ar'),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('open-iso-picker')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('open-iso-picker')));
    await tester.pumpAndSettle();
    final dir = _shots();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('${dir.path}/agg_chooser.png'),
    );
  });

  testWidgets('a size chosen in the chooser reaches the field', (tester) async {
    _filled();
    tester.view.physicalSize = const Size(1080, 2232);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(_scaled(const AggregateScreen()), language: 'ar'),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('open-iso-picker')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('open-iso-picker')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('iso-size')), '25');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('iso-commit')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('size')),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    final field = find.descendant(
      of: find.byKey(const ValueKey('size')),
      matching: find.byType(TextField),
    );
    final text = tester.widget<TextField>(field).controller!.text;
    expect(text, '25', reason: 'the field must show the size that was chosen');
  });
}
