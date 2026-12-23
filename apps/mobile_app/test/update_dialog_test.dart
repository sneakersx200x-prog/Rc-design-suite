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
);

Widget _host({
  ApkDownloader? download,
  ApkInstaller? install,
  Future<bool> Function()? openSettings,
}) => MaterialApp(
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
          ),
        );
      });
      return const Scaffold(body: SizedBox.shrink());
    },
  ),
);

void main() {
  testWidgets('before the file is on the phone there is no way past it', (
    tester,
  ) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    expect(find.text('Update required'), findsOneWidget);
    expect(find.text('Download update'), findsOneWidget);
    expect(find.text('Later'), findsNothing);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    await navigator.maybePop();
    await tester.pumpAndSettle();
    expect(find.text('Update required'), findsOneWidget);
  });

  testWidgets('the download shows how far it has got', (tester) async {
    final gate = Completer<DownloadResult>();
    await tester.pumpWidget(
      _host(
        download: (url, {required onProgress, String expectedSha256 = ''}) {
          onProgress(4 * 1024 * 1024, 12 * 1024 * 1024);
          return gate.future;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download update'));
    await tester.pump();
    expect(find.text('Downloading…'), findsOneWidget);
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
            (url, {required onProgress, String expectedSha256 = ''}) async {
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
    await tester.tap(find.text('Download update'));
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
        }) async => const DownloadResult.failed(DownloadFailure.disk),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download update'));
    await tester.pumpAndSettle();
    expect(find.text('The download did not finish.'), findsOneWidget);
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
        }) async => const DownloadResult.done('/tmp/astruct-update.apk'),
        install: (path) async => InstallOutcome.needsPermission,
        openSettings: () async {
          opened = true;
          return true;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download update'));
    await tester.pumpAndSettle();
    expect(find.text('Open settings'), findsOneWidget);
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();
    expect(opened, isTrue);
    expect(find.text('Install'), findsOneWidget);
  });
}
