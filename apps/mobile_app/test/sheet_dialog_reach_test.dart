import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/sheet_dialog.dart';
import 'package:astruct/design/system/tokens.dart';

// A dialog is not usable because its buttons exist; it is usable because a
// thumb can reach them. At a large font, on a small phone, the pair of actions
// can fall past the bottom of the screen while every test that only looks for
// the label still passes. This asks the one question that matters: can it be
// hit.

Future<void> _openAt(
  WidgetTester t, {
  required double scale,
  double keyboard = 0,
}) async {
  t.view.physicalSize = const Size(360 * 3, 640 * 3);
  t.view.devicePixelRatio = 3.0;
  t.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: buildAstructTheme(Brightness.dark),
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Builder(
        builder: (c) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => showDialog<void>(
                context: c,
                builder: (_) => const SheetDialog(
                  title: 'Rename project',
                  body:
                      'The name is only for you: it is what the project is '
                      'called in this list and in the file it is saved to.',
                  field: TextField(),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
}

void main() {
  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('SAVE and CANCEL can be pressed at text scale $scale', (
      t,
    ) async {
      await _openAt(t, scale: scale);
      for (final label in ['SAVE', 'CANCEL']) {
        expect(
          find.text(label).hitTestable().evaluate().length,
          1,
          reason: '$label cannot be pressed at text scale $scale',
        );
      }
    });

    testWidgets(
      'SAVE and CANCEL can be pressed with the keyboard up at $scale',
      (t) async {
        await _openAt(t, scale: scale, keyboard: 300);
        for (final label in ['SAVE', 'CANCEL']) {
          final reachable = find.text(label).hitTestable().evaluate().length;
          final box = t.getRect(find.text(label));
          expect(
            reachable,
            1,
            reason:
                '$label is at ${box.top}..${box.bottom} on a 640-point '
                'screen at text scale $scale and cannot be pressed',
          );
        }
      },
    );
  }
}
