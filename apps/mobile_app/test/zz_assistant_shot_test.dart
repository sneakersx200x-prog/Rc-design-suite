@Tags(['diagnostic'])
library;

// The assistant and the reports page, as pictures.
//
// A screen that answers from the guides has to be looked at, not only asserted:
// the clause line is the thing that makes the answer trustworthy, and whether it
// is readable on a phone is a question about pixels. These are diagnostic shots
// - they write a file and compare nothing - so they can be looked at by eye
// without becoming a golden that has to be re-cut every release.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/assistant/online/online_config.dart';
import 'package:astruct/assistant/online/online_store.dart';
import 'package:astruct/inputs_screen.dart';
import 'package:astruct/settings_screen.dart';
import 'package:astruct/assistant/assistant_screen.dart';
import 'package:astruct/feedback/feedback_entry.dart';
import 'package:astruct/feedback/feedback_screen.dart';
import 'package:astruct/feedback/feedback_store.dart';

import 'app_frame.dart';

Future<void> _load(String family, String path) async {
  final file = File(path);
  if (!file.existsSync()) return;
  final loader = FontLoader(family);
  loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  await loader.load();
}

class _OnlineFiles implements OnlineFiles {
  final Map<String, String> files = {};

  @override
  Future<String?> read(String name) async => files[name];

  @override
  Future<void> write(String name, String data) async => files[name] = data;

  @override
  Future<void> remove(String name) async => files.remove(name);
}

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

Future<void> _shot(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('shot')),
  );
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  });
  Directory('/downloads').createSync(recursive: true);
  File('/downloads/$name.png').writeAsBytesSync(bytes!);
}

Widget _framed(Widget child) => RepaintBoundary(
  key: const ValueKey('shot'),
  child: SizedBox(width: 390, height: 844, child: appFrame(child)),
);

void main() {
  setUpAll(() async {
    await _load('Manrope', 'assets/fonts/Manrope.ttf');
    await _load('NotoSansArabic', 'assets/fonts/NotoSansArabic-Regular.ttf');
    // His app is in Arabic, so the shot is of the app he runs, not of a
    // language he does not read the sheets in.
    AppState.instance.setLanguage('ar');
  });

  testWidgets('the assistant answers, and says which clause', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _framed(
        const AssistantScreen(
          initialQuestion: 'ليه البلاطة فشلت في القص',
          screenTitle: 'البلاطات',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pumpAndSettle();
    await _shot(tester, 'assistant-answer');
  });

  // The other half of the same rule: a clause that was read is printed with
  // its number, and the two shots sit side by side so the difference is
  // visible rather than argued.
  testWidgets('the assistant prints a clause that was read', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _framed(
        const AssistantScreen(
          initialQuestion: 'الحد الأدنى للتسليح',
          screenTitle: 'البلاطات',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pumpAndSettle();
    await _shot(tester, 'assistant-clause-read');
  });

  testWidgets('the assistant when it does not know', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _framed(const AssistantScreen(initialQuestion: 'زززز قققق وووو')),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pumpAndSettle();
    await _shot(tester, 'assistant-not-sure');
  });

  testWidgets('the reports page with two reports in it', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final files = _MemoryFiles();
    final store = FeedbackStore(files: files);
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
          shown: const ['عرض الكمرة 250', 'التحقق: القص', 'FAIL'],
          log: const ['14:11:02 flutter: setState() called after dispose()'],
          note: 'الشاشة فضيت لما كتبت ٢٥٠ في عرض الكمرة',
          shot: 'shot-1.b64',
        ),
        shotBase64: 'iVBORw0KGgo=',
      );
      await store.add(
        FeedbackEntry(
          id: 'r2',
          at: DateTime(2026, 12, 25, 13, 40),
          screen: 'Slabs',
          subtitle: 'SLABS / DESIGN',
          language: 'ar',
          theme: 'dark',
          version: '1.18.3',
          build: 34,
          commit: 'b2b77cf',
          shown: const ['سماكة البلاطة 140'],
          log: const [],
          note: 'البلاطة فشلت في القص ومش عارف السبب',
        ),
      );
    });
    await tester.pumpWidget(_framed(FeedbackScreen(store: store)));
    await tester.pumpAndSettle();
    await _shot(tester, 'feedback-reports');
  });

  testWidgets('the assistant with a key, before anything is sent', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final store = OnlineStore(files: _OnlineFiles());
    await tester.runAsync(() async {
      await store.save(
        const OnlineConfig(
          baseUrl: 'https://api.example.com/v1',
          model: 'example-model',
          key: 'sk-not-a-real-key',
        ),
      );
    });
    await tester.pumpWidget(
      _framed(
        AssistantScreen(
          initialQuestion: 'ليه البلاطة فشلت في القص',
          onlineStore: store,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pumpAndSettle();
    await _shot(tester, 'assistant-online');
  });

  testWidgets('the consent and the preview, which are the two gates', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final store = OnlineStore(files: _OnlineFiles());
    await tester.runAsync(() async {
      await store.save(
        const OnlineConfig(
          baseUrl: 'https://api.example.com/v1',
          model: 'example-model',
          key: 'sk-not-a-real-key',
        ),
      );
    });
    await tester.pumpWidget(
      _framed(
        AssistantScreen(
          initialQuestion: 'ليه البلاطة فشلت في القص',
          onlineStore: store,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('اسأل الموديل كمان'));
    await tester.pumpAndSettle();
    await _shot(tester, 'online-consent');
    await tester.tap(find.text('أوافق'));
    await tester.pumpAndSettle();
    await _shot(tester, 'online-preview');
  });

  testWidgets('the settings section the key is typed into', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_framed(const SettingsScreen()));
    await tester.pumpAndSettle();
    await _shot(tester, 'settings-online');
  });

  testWidgets('a field with its own what-is-this beside it', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    AppState.instance.project = null;
    AppState.instance.startProjectIfNone('shot');
    await tester.pumpWidget(_framed(const InputsScreen()));
    await tester.pumpAndSettle();
    await _shot(tester, 'inputs-field-help');
  });
}
