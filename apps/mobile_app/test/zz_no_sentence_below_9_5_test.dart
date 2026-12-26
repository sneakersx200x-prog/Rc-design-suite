// A sentence on the sheet is never set below 9.5.
//
// Arabic is 18% taller than Latin at the same size (measured: 13.0 px against
// 11.0 px for a 9.5 line), so a sentence set at a dimension's size reads as a
// smear beside the line above it - and the same mistake has been made twice on
// this screen. This walks the rendered tree and checks every Text: what it says
// and how big it is drawn, not what the source looks like.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/design/tokens.dart';
import 'package:astruct/plan_editor/plan_doc.dart';
import 'package:astruct/plan_editor/plan_editor_screen.dart';

const double kSmallestSentence = 9.5;

Future<void> _loadFonts() async {
  const fonts = {
    'Manrope': 'Manrope.ttf',
    'NotoSansArabic': 'NotoSansArabic-Regular.ttf',
  };
  for (final e in fonts.entries) {
    final file = File('assets/fonts/${e.value}');
    if (!file.existsSync()) continue;
    final loader = FontLoader(e.key)
      ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

/// A string read for meaning, rather than a number, a unit or an id.
bool _isSentence(String s) {
  final t = s.trim();
  if (t.isEmpty) return false;
  if (!t.contains(' ')) return false;
  final words = t.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
  final endsLikeProse = RegExp(r'[.؟:!]$').hasMatch(t);
  return words >= 3 || endsLikeProse;
}

Widget _scope(Widget home) => MaterialApp(
  builder: (context, child) => SheetScope(
    palette: SheetPalette.dark,
    child: child ?? const SizedBox.shrink(),
  ),
  home: home,
);

void main() {
  setUpAll(_loadFonts);

  for (final language in ['ar', 'en']) {
    testWidgets('every sentence on the sheet is 9.5 or more ($language)', (
      tester,
    ) async {
      AppState.instance.setLanguage(language);
      addTearDown(() => AppState.instance.setLanguage('ar'));
      tester.view.physicalSize = const Size(720, 1560);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final doc = PlanDoc.empty
          .addWall(const Offset(0, 0), const Offset(6, 0), thicknessM: 0.25)
          .addWall(const Offset(6, 0), const Offset(6, 4), thicknessM: 0.25)
          .addWall(const Offset(6, 4), const Offset(0, 4), thicknessM: 0.25)
          .addWall(const Offset(0, 4), const Offset(0, 0), thicknessM: 0.25)
          .addOpening(const Offset(2, 1), const Offset(4, 3));

      await tester.pumpWidget(_scope(PlanEditorScreen(initial: doc)));
      await tester.pumpAndSettle();
      // Both tabs: the sheet and the 3D.
      await tester.tap(find.byIcon(Icons.view_in_ar_outlined));
      await tester.pumpAndSettle();

      final small = <String>[];
      for (final element in find.byType(Text).evaluate()) {
        final text = element.widget as Text;
        final content = text.data ?? text.textSpan?.toPlainText() ?? '';
        if (!_isSentence(content)) continue;
        final own = text.style?.fontSize;
        final inherited = DefaultTextStyle.of(element).style.fontSize ?? 14.0;
        final size = own ?? inherited;
        if (size < kSmallestSentence) {
          small.add('${size.toStringAsFixed(1)}  "$content"');
        }
      }
      expect(
        small,
        isEmpty,
        reason:
            'these sentences are set below ${kSmallestSentence}: a sentence in '
            'Arabic at that size reads as a smear. Set them at '
            'MTypeSheet.unit or above - small type is for a dimension on the '
            'drawing, not for words.\n${small.join('\n')}',
      );
    });
  }
}
