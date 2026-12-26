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

  testWidgets(
    'the assistant draws the step, and withholds a clause nobody read',
    (tester) async {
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
      // The step is on the screen. Its clause number is not: 4-2-2-1-4-أ is a
      // pending entry in the register, and a number printed here is read as "we
      // checked this" by the engineer who quotes it to a reviewer. The screen
      // says the clause is unread instead of borrowing its number.
      // «· ص» appears only in a citation line, so its absence is the absence
      // of the citation. The guide's own paragraph further down still quotes
      // the number, and the line above it says that is the guide speaking.
      expect(find.textContaining('· ص'), findsNothing);
      expect(find.textContaining('مفيش رقم بند هنا'), findsWidgets);
      expect(find.textContaining('مش مرجع متحقق'), findsWidgets);
    },
  );

  testWidgets('a clause that was read on the page is printed with its number', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      appFrame(
        const AssistantScreen(
          initialQuestion: 'الحد الأدنى للتسليح',
          screenTitle: 'البلاطات',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pumpAndSettle();
    // The screen it was asked from is named, and it decided the answer: the
    // slabs step wins over the beams step that carries the same words.
    expect(find.textContaining('بجاوب على شاشة'), findsOneWidget);
    expect(find.textContaining('4-4-7-6'), findsWidgets);
    expect(find.textContaining('· ص'), findsWidgets);
    expect(find.textContaining('مقروء من صفحة الكود'), findsWidgets);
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
