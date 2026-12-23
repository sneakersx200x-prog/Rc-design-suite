import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:astruct/launch_intro.dart';

// The failure path is tested, not assumed: in a test there is no video platform
// at all, which is the same condition as a phone whose decoder will not start.
// What must happen is that the splash is what he sees and no black frame ever
// covers it.

Widget _app() => const MaterialApp(
  home: LaunchIntro(child: Scaffold(body: Text('splash'))),
);

void main() {
  testWidgets('the splash is on screen from the first frame', (t) async {
    await t.pumpWidget(_app());
    expect(find.text('splash'), findsOneWidget);
  });

  testWidgets('a film that cannot start falls back to the splash', (t) async {
    await t.pumpWidget(_app());
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    final state = t.state<LaunchIntroState>(find.byType(LaunchIntro));
    expect(state.overlayShown, isFalse);
    expect(state.videoReady, isFalse);
    expect(find.text('splash'), findsOneWidget);
  });

  testWidgets('a tap ends the intro', (t) async {
    await t.pumpWidget(_app());
    await t.pump(const Duration(milliseconds: 50));
    await t.tapAt(const Offset(20, 20));
    await t.pumpAndSettle();
    expect(
      t.state<LaunchIntroState>(find.byType(LaunchIntro)).overlayShown,
      isFalse,
    );
    expect(find.text('splash'), findsOneWidget);
  });
}
