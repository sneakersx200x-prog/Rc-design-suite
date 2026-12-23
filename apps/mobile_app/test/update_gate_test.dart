import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/update/release_manifest.dart';
import 'package:astruct/update/update_gate.dart';

// The gate is the one screen the app does not let him past, so the two things
// that make it a gate are held here: there is no second action, and nothing he
// can press closes it except the download.

const ReleaseInfo _release = ReleaseInfo(
  version: '1.13.0',
  downloadUrl: 'https://example.test/ASTRUCT-v1.13.0.apk',
);

Widget _host() => MaterialApp(
  home: Builder(
    builder: (context) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => const UpdateRequiredDialog(release: _release),
        );
      });
      return const Scaffold(body: SizedBox.shrink());
    },
  ),
);

void main() {
  testWidgets('the gate carries one action, and it is the download', (
    tester,
  ) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    expect(find.text('Update required'), findsOneWidget);
    expect(find.text('DOWNLOAD UPDATE'), findsOneWidget);
    // One button and no second one: a cancel would make it a notice.
    expect(find.byType(TextButton), findsOneWidget);
    expect(find.text('CANCEL'), findsNothing);
  });

  testWidgets('the build on the phone is printed beside the newest one', (
    tester,
  ) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    // The stamp is isolated for bidi and its spaces are non-breaking, so the
    // search is on the words and not on the exact string.
    expect(find.textContaining('build'), findsOneWidget);
    expect(find.textContaining('v1.13.0'), findsOneWidget);
  });

  testWidgets('the back route does not close the gate', (tester) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    await navigator.maybePop();
    await tester.pumpAndSettle();
    expect(find.text('Update required'), findsOneWidget);
  });
}
