import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/design/sheet_scaffold.dart';
import 'package:astruct/design/system/tokens.dart';

// A section heading on a 360 dp phone. The note beside the name used to be
// ellipsised when it could not fit, which is how 'interior only' came to read
// 'interior ...' on his screen. A note that cannot fit beside the name now moves
// to its own line, in full.

void main() {
  const name = 'EXACT METHOD, EQS 6-20 TO 6-23';
  const note = 'interior column only';

  Future<void> pumpAt(WidgetTester tester, double widthDp) async {
    tester.view.physicalSize = Size(widthDp * 3, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAstructTheme(Brightness.dark),
        home: Scaffold(
          body: SizedBox(
            width: widthDp,
            child: const Padding(
              padding: EdgeInsets.all(20),
              child: SectionLabel(name, trailing: note),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('on a 360 dp phone the note is printed whole, under the name', (
    tester,
  ) async {
    await pumpAt(tester, 360);
    final noteFinder = find.text(note);
    expect(
      noteFinder,
      findsOneWidget,
      reason: 'the note is on the screen, not cut',
    );
    final widget = tester.widget<Text>(noteFinder);
    expect(widget.overflow, isNot(TextOverflow.ellipsis));
    expect(widget.maxLines, 2);
    // And it sits below the name rather than beside it.
    final nameY = tester.getTopLeft(find.text(name)).dy;
    final noteY = tester.getTopLeft(noteFinder).dy;
    expect(noteY, greaterThan(nameY));
  });

  testWidgets('on a wide screen the note still sits beside the name', (
    tester,
  ) async {
    await pumpAt(tester, 720);
    final nameY = tester.getTopLeft(find.text(name)).dy;
    final noteY = tester.getTopLeft(find.text(note)).dy;
    expect((noteY - nameY).abs(), lessThan(6));
    expect(tester.widget<Text>(find.text(note)).maxLines, 1);
  });
}
