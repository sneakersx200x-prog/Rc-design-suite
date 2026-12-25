// The assistant page opens, and it says which sheet it was opened from.
//
// The page is one door with two ways in: the drawer and the question mark on a
// sheet. The sheet passes its own title, and the page names it rather than
// asking the reader where he came from.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_theme.dart';
import 'package:astruct/assistant/assistant_screen.dart';
import 'package:astruct/design/language_scope.dart';
import 'package:astruct/design/tokens.dart' as sheet;

void main() {
  testWidgets('the assistant opens on the sheet it was asked from', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.dark),
        builder: (context, child) => LanguageScope(
          code: 'en',
          child: sheet.SheetScope(
            palette: sheet.SheetPalette.dark,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        home: const AssistantScreen(screenTitle: 'Slabs'),
      ),
    );
    await tester.pump();
    expect(find.byType(AssistantScreen), findsOneWidget);
    expect(find.textContaining('Slabs'), findsWidgets);
  });
}
