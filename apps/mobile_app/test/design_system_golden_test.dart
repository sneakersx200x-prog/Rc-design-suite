@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/system/components.dart';
import 'package:astruct/design/system/tokens.dart';

// The component set in both themes, side by side, so the system itself is
// reviewed before any screen is moved onto it.
Future<void> _loadManrope() async {
  for (final name in ['Manrope']) {
    final file = File('assets/fonts/$name.ttf');
    if (!file.existsSync()) continue;
    final loader = FontLoader(name);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

Widget _specimen(Brightness b) {
  final p = Palette.of(b);
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildAstructTheme(b),
    home: Scaffold(
      backgroundColor: p.background,
      body: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AstructSectionLabel(
              text: 'Component specimen',
              trailing: b == Brightness.dark ? 'DARK' : 'LIGHT',
            ),
            const SizedBox(height: Space.md),
            AstructMetric(
              label: 'Governing check',
              value: '0.965',
              state: 'under 1.0',
              tone: p.warning,
            ),
            const SizedBox(height: Space.md),
            AstructCard(
              child: Column(
                children: [
                  AstructValueRow(
                    label: 'Section',
                    value: '250 x 450',
                    unit: 'mm',
                  ),
                  AstructValueRow(
                    label: 'Design moment',
                    value: '98.9',
                    unit: 'kN·m',
                  ),
                  AstructValueRow(
                    label: 'Steel, hogging',
                    value: '822',
                    unit: 'mm²',
                    note: 'sized at d 389 mm, the depth the top steel sits at',
                  ),
                  AstructValueRow(
                    label: 'Fire',
                    value: 'not evaluated',
                    tone: p.warning,
                    note: 'no fire period set, and none assumed',
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.md),
            Wrap(
              spacing: Space.sm,
              children: [
                AstructStatusChip(word: 'REVIEW', tone: p.warning),
                AstructStatusChip(word: 'FAIL', tone: p.error),
                AstructStatusChip(word: 'NOT VERIFIED', tone: p.info),
              ],
            ),
            const SizedBox(height: Space.md),
            Text('1234567890 · 0.965 · 98.9 · 822', style: Type.value(p)),
            const SizedBox(height: Space.xs),
            Text(
              'Tabular figures, so a column of values lines up digit for digit.',
              style: Type.caption(p),
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(_loadManrope);

  testWidgets('the component set in the light theme', (tester) async {
    tester.view.physicalSize = const Size(1080, 1800);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_specimen(Brightness.light));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/system_light.png'),
    );
  });

  testWidgets('the component set in the dark theme', (tester) async {
    tester.view.physicalSize = const Size(1080, 1800);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_specimen(Brightness.dark));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/system_dark.png'),
    );
  });
}
