import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/assistant/assistant_screen.dart';
import 'package:astruct/feedback/feedback_entry.dart';
import 'package:astruct/feedback/feedback_screen.dart';
import 'package:astruct/feedback/feedback_store.dart';

import 'app_frame.dart';

// The two screens the engineer actually stands on. The search has its own
// tests and the store has its own; what is checked here is that the answer
// reaches the screen with the clause beside it, and that a saved report is on
// the reports page rather than only in a file.
class _MemoryFiles implements FeedbackFiles {
  final Map<String, String> files = {};

  @override
  String get folderName => 'memory';

  @override
  Future<List<String>> names() async => files.keys.toList()..sort();

  @override
  Future<String?> read(String name) async => files[name];

  @override
  Future<void> write(String name, String data) async => files[name] = data;

  @override
  Future<void> remove(String name) async => files.remove(name);
}

void main() {
  setUp(() {
    AppState.instance.setLanguage('ar');
  });

  testWidgets('the assistant draws the step and the clause it came from', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(
        const AssistantScreen(initialQuestion: 'ليه البلاطة فشلت في القص'),
      ),
    );
    await tester.pumpAndSettle();
    // The search runs on its own isolate, so the test waits for it the way a
    // reader waits: off the frame loop.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pumpAndSettle();
    expect(find.text('القص'), findsWidgets);
    // A clause line, not only a title: the citation is what makes the answer
    // usable on a sheet.
    expect(find.textContaining('4-2-2-1-4'), findsWidgets);
  });

  testWidgets('the reports page shows the reports that were saved', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final store = FeedbackStore(files: _MemoryFiles());
    await tester.runAsync(() async {
      await store.add(
        FeedbackEntry(
          id: 'r1',
          at: DateTime(2026, 12, 25, 14, 12),
          screen: 'Beams',
          subtitle: 'BEAMS / DESIGN',
          language: 'ar',
          theme: 'dark',
          version: '1.18.3',
          build: 34,
          commit: 'b2b77cf',
          shown: const ['عرض الكمرة 250'],
          log: const [],
          note: 'الشاشة فضيت لما كتبت ٢٥٠',
        ),
      );
    });
    await tester.pumpWidget(appFrame(FeedbackScreen(store: store)));
    await tester.pumpAndSettle();
    expect(find.text('Beams'), findsOneWidget);
    expect(find.textContaining('الشاشة فضيت'), findsOneWidget);
  });
}
