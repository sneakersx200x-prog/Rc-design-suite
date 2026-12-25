import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/update/download_report.dart';
import 'package:astruct/update/install_apk.dart';
import 'package:astruct/update/release_manifest.dart';
import 'package:astruct/update/update_dialog.dart';

// The notice both updates the app and lets him out. Two properties are held
// here: before the file is on the phone there is no way past it, and once the
// file is there, or the download failed, or Android is waiting on a permission,
// there is one. A gate the app cannot satisfy would leave him with an app he
// cannot use.

const ReleaseInfo _release = ReleaseInfo(
  version: '1.13.0',
  downloadUrl: 'https://example.test/ASTRUCT-v1.13.0.apk',
  sha256: 'e363c13fe3a3723a6e6927f45d0a35955c343cdaedf2ac665b76b7e27ddf314b',
  pageUrl: 'https://example.test/releases/1.13.0',
);

/// The same release as it would be published without a usable digest.
const ReleaseInfo _unhashed = ReleaseInfo(
  version: '1.13.0',
  downloadUrl: 'https://example.test/ASTRUCT-v1.13.0.apk',
);

Widget _host({
  ApkDownloader? download,
  ApkInstaller? install,
  Future<bool> Function()? openSettings,
  PageOpener? openPage,
  ReleaseInfo release = _release,
}) => MaterialApp(
  home: Builder(
    builder: (context) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (_) => UpdateDialog(
            release: release,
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

void main() {
  testWidgets('a release with no usable hash is never offered', (tester) async {
    var downloaded = false;
    await tester.pumpWidget(
      _host(
        release: _unhashed,
        download:
            (
              url, {
              required onProgress,
              String expectedSha256 = '',
              int expectedSize = 0,
            }) async {
              downloaded = true;
              return const DownloadResult.done('/tmp/x.apk');
            },
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'This release was published without a usable hash, so it will not be downloaded or installed.',
      ),
      findsOneWidget,
    );
    expect(find.text('Install'), findsNothing);
    expect(find.text('Close'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(downloaded, isFalse);
    expect(find.text('Update available'), findsNothing);
  });

  testWidgets('before the file is on the phone there is no way past it', (
    tester,
  ) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    expect(find.text('Update available'), findsOneWidget);
    expect(find.text('Install'), findsOneWidget);
    expect(find.text('Later'), findsNothing);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    await navigator.maybePop();
    await tester.pumpAndSettle();
    expect(find.text('Update available'), findsOneWidget);
  });

  testWidgets('the download starts on the tap, in the same frame', (
    tester,
  ) async {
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
              onProgress(4 * 1024 * 1024, 12 * 1024 * 1024);
              return gate.future;
            },
      ),
    );
    await tester.pumpAndSettle();
    // Nothing is downloading before the tap: no warm-up, no check in between.
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await tester.tap(find.text('Install'));
    // One frame, not a settle: the bar is on the screen in the frame after the
    // tap, and the button says the same number the bar does.
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    // The percentage is fenced for the bidi layout, so it is found by its
    // number rather than by the whole string: on the bar's own line and on the
    // button, which is where he reads it while the bar is the only thing moving.
    expect(find.textContaining('Downloading…'), findsOneWidget);
    expect(find.textContaining('33%'), findsNWidgets(2));
    expect(find.textContaining('of'), findsOneWidget);
    expect(find.text('Later'), findsNothing);
    gate.complete(const DownloadResult.failed(DownloadFailure.noNetwork));
    await tester.pumpAndSettle();
  });

  testWidgets('a finished download hands the file to the installer, then lets '
      'him out', (tester) async {
    String? handed;
    await tester.pumpWidget(
      _host(
        download:
            (
              url, {
              required onProgress,
              String expectedSha256 = '',
              int expectedSize = 0,
            }) async {
              onProgress(2400, 2400);
              return const DownloadResult.done('/tmp/astruct-update.apk');
            },
        install: (path) async {
          handed = path;
          return InstallOutcome.started;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();
    expect(handed, '/tmp/astruct-update.apk');
    expect(find.text('Install'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
  });

  testWidgets('a failed download says what failed and can be dismissed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        download: (
          url, {
          required onProgress,
          String expectedSha256 = '',
          int expectedSize = 0,
        }) async => const DownloadResult.failed(DownloadFailure.disk),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();
    // No paragraph: the state is one short line and the button that acts on it.
    expect(find.text('The download did not finish.'), findsNothing);
    expect(find.text('No room on the phone for it.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
  });

  testWidgets('Android asking for its one permission leads to the settings '
      'screen, not to a dead end', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      _host(
        download: (
          url, {
          required onProgress,
          String expectedSha256 = '',
          int expectedSize = 0,
        }) async => const DownloadResult.done('/tmp/astruct-update.apk'),
        install: (path) async => InstallOutcome.needsPermission,
        openSettings: () async {
          opened = true;
          return true;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();
    expect(find.text('Open settings to allow install'), findsOneWidget);
    await tester.tap(find.text('Open settings to allow install'));
    await tester.pumpAndSettle();
    expect(opened, isTrue);
    expect(find.text('Install'), findsOneWidget);
  });

  testWidgets('a file that is not the published size is refused with words', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        download:
            (
              url, {
              required onProgress,
              String expectedSha256 = '',
              int expectedSize = 0,
            }) async => const DownloadResult.failed(
              DownloadFailure.size,
              'got 31480000 of 31485219 bytes',
            ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();
    // Nothing but the title, the button that acts on it and the two builds: no
    // sentence, no digest, no byte count. The button says what to do next.
    expect(find.textContaining('31485219'), findsNothing);
    expect(find.textContaining('incomplete'), findsNothing);
    expect(find.text('Update available'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
  });

  testWidgets('a refused install offers the release page, and opens it', (
    tester,
  ) async {
    String? opened;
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
        openPage: (url) async {
          opened = url;
          return true;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();
    expect(find.text('Open settings to allow install'), findsOneWidget);
    // The way out that needs no permission: the same APK on the page.
    expect(find.text('Download from the page'), findsOneWidget);
    await tester.tap(find.text('Download from the page'));
    await tester.pumpAndSettle();
    expect(opened, 'https://example.test/releases/1.13.0');
  });

  testWidgets('the notice opens over the screen he is on and leaves it as it '
      'was', (tester) async {
    // The project is open and half typed into when the notice arrives. What he
    // asked for is that the notice is a layer, not a detour: the screen, the
    // route and what is in the field are all still there when it closes.
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                TextField(controller: controller),
                TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => UpdateDialog(
                      release: _release,
                      download:
                          (
                            url, {
                            required onProgress,
                            String expectedSha256 = '',
                            int expectedSize = 0,
                          }) async => const DownloadResult.done(
                            '/tmp/astruct-update.apk',
                          ),
                      install: (path) async => InstallOutcome.started,
                    ),
                  ),
                  child: const Text('open'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'مشروع 12');
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Update available'), findsOneWidget);
    // Downloaded, so this one can be put away.
    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('Update available'), findsNothing);
    // The screen is the same route, and the field still says what he typed.
    expect(find.byType(TextField), findsOneWidget);
    expect(controller.text, 'مشروع 12');
  });

  testWidgets('a slow download that keeps moving is never called stuck', (
    tester,
  ) async {
    // 31 MB on a slow connection takes minutes. The timer is a stall detector,
    // so bytes arriving every thirty seconds keep it alive; before this test it
    // was a ninety-second deadline and the notice said "no progress" while the
    // bar was still filling.
    final gate = Completer<DownloadResult>();
    void Function(int received, int total)? progress;
    var sent = 1;
    await tester.pumpWidget(
      _host(
        download:
            (
              url, {
              required onProgress,
              String expectedSha256 = '',
              int expectedSize = 0,
            }) {
              progress = onProgress;
              onProgress(1024 * 1024, 31 * 1024 * 1024);
              return gate.future;
            },
        install: (path) async => InstallOutcome.started,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Install'));
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      // Four minutes of a connection that delivers a megabyte every 30 s.
      await tester.pump(const Duration(seconds: 30));
      sent++;
      progress!(sent * 1024 * 1024, 31 * 1024 * 1024);
      await tester.pump();
      expect(
        find.textContaining('Downloading…'),
        findsOneWidget,
        reason: 'the download is still moving at ${sent} MB',
      );
    }
    gate.complete(const DownloadResult.done('/tmp/astruct-update.apk'));
    await tester.pumpAndSettle();
    expect(find.text('Install'), findsOneWidget);
  });

  testWidgets('a download that stops moving is ended, and its late completion '
      'cannot install', (tester) async {
    // The other half of the same rule: nothing arrives for ninety seconds, so
    // the attempt is over. The downloader cannot be stopped, so when it
    // finishes anyway it must not open the install screen over the failure the
    // person is reading.
    final gate = Completer<DownloadResult>();
    var installed = false;
    await tester.pumpWidget(
      _host(
        download:
            (
              url, {
              required onProgress,
              String expectedSha256 = '',
              int expectedSize = 0,
            }) {
              onProgress(1024, 31 * 1024 * 1024);
              return gate.future;
            },
        install: (path) async {
          installed = true;
          return InstallOutcome.started;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Install'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 91));
    expect(find.text('Retry'), findsOneWidget);
    gate.complete(const DownloadResult.done('/tmp/astruct-update.apk'));
    await tester.pumpAndSettle();
    expect(installed, isFalse, reason: 'a disowned download must not install');
    expect(find.text('Retry'), findsOneWidget);
  });
}
