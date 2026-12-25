@Tags(['golden'])
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/l10n.dart';
import 'package:astruct/update/download_report.dart';
import 'package:astruct/update/install_apk.dart';
import 'package:astruct/update/release_manifest.dart';
import 'package:astruct/update/update_dialog.dart';

// Every state of the notice, drawn, so the words and the layout can be looked at
// instead of described. Run with --update-goldens to write the pictures:
//
//   flutter test --update-goldens test/zz_update_shots_test.dart
//
// The pictures land in /tmp/update-shots and are not part of the repository:
// this is a way to see the screen, not a pixel test that fails on a font.

const String _out = '/tmp/update-shots';

const ReleaseInfo _release = ReleaseInfo(
  version: '1.18.3',
  build: 34,
  downloadUrl: 'https://example.test/ASTRUCT-1.18.3-34.apk',
  sha256: 'e363c13fe3a3723a6e6927f45d0a35955c343cdaedf2ac665b76b7e27ddf314b',
  size: 31485219,
  pageUrl:
      'https://github.com/sneakersx200x-prog/Rc-design-suite/releases/latest',
);

Future<void> _loadFonts() async {
  for (final entry in {
    'Manrope': 'assets/fonts/Manrope-w400.ttf',
    'NotoSansArabic': 'assets/fonts/NotoSansArabic-Regular.ttf',
  }.entries) {
    final file = File(entry.value);
    if (!file.existsSync()) continue;
    final loader = FontLoader(entry.key);
    loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

Widget _host({
  ApkDownloader? download,
  ApkInstaller? install,
  Future<bool> Function()? openSettings,
  PageOpener? openPage,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  // The app wraps itself in this when the language is Arabic (main.dart); the
  // pictures have to carry the same direction or the layout they show is not
  // the one he sees.
  builder: (context, child) => Directionality(
    textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
    child: child ?? const SizedBox.shrink(),
  ),
  home: Builder(
    builder: (context) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => UpdateDialog(
            release: _release,
            download: download,
            install: install,
            openSettings: openSettings,
            openPage: openPage,
          ),
        );
      });
      return const Scaffold(body: SizedBox.shrink());
    },
  ),
);

Future<void> _shoot(WidgetTester tester, String name) async {
  Directory(_out).createSync(recursive: true);
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('$_out/$name.png'),
  );
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    // The pictures are for him, and he reads the app in Arabic.
    AppState.instance.setLanguage('ar');
  });

  setUp(() {
    // A phone, not a tablet: the dialog is read on his screen.
  });

  testWidgets('1 the offer', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    await _shoot(tester, '1-offer');
  });

  testWidgets('2 downloading, with the bar', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final gate = Completer<DownloadResult>();
    await tester.pumpWidget(
      _host(
        download:
            (
              url, {
              required onProgress,
              String expectedSha256 = '',
              int expectedSize = 0,
            }) {
              onProgress(12 * 1024 * 1024, 30 * 1024 * 1024);
              return gate.future;
            },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('Download update')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await _shoot(tester, '2-downloading');
    gate.complete(const DownloadResult.failed(DownloadFailure.noNetwork));
    await tester.pumpAndSettle();
  });

  testWidgets('3 downloaded, install screen opened', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _host(
        download:
            (
              url, {
              required onProgress,
              String expectedSha256 = '',
              int expectedSize = 0,
            }) async {
              onProgress(31485219, 31485219);
              return const DownloadResult.done('/tmp/astruct-update.apk');
            },
        install: (path) async => InstallOutcome.started,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('Download update')));
    await tester.pumpAndSettle();
    await _shoot(tester, '3-ready');
  });

  testWidgets(
    '4 Android asks for its permission, with the page as the way out',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _host(
          download: (
            url, {
            required onProgress,
            String expectedSha256 = '',
            int expectedSize = 0,
          }) async => const DownloadResult.done('/tmp/astruct-update.apk'),
          install: (path) async => InstallOutcome.needsPermission,
          openSettings: () async => true,
          openPage: (url) async => true,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(tr('Download update')));
      await tester.pumpAndSettle();
      await _shoot(tester, '4-permission');
    },
  );

  testWidgets('5 the file was not the published one', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _host(
        download:
            (
              url, {
              required onProgress,
              String expectedSha256 = '',
              int expectedSize = 0,
            }) async => const DownloadResult.failed(
              DownloadFailure.corrupt,
              'sha256 9f2c1b7e4a5d6f8091a2b3c4d5e6f708192a3b4c5d6e7f8091a2b3c4d5e6f708',
            ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('Download update')));
    await tester.pumpAndSettle();
    await _shoot(tester, '5-corrupt');
  });
}
