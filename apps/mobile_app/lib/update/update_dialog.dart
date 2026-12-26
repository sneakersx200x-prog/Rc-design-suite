import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_version.dart';
import '../design/sheet_dialog.dart';
import '../design/tokens.dart';
import '../l10n.dart';
import 'apk_download.dart';
import 'download_report.dart';
import 'install_apk.dart';
import 'release_manifest.dart';

/// How the dialog fetches, injected so the states can be tested without a
/// network and without a phone.
typedef ApkDownloader = Future<DownloadResult> Function(
  String url, {
  required void Function(int received, int total) onProgress,
  String expectedSha256,
  int expectedSize,
});

typedef ApkInstaller = Future<InstallOutcome> Function(String path);

/// Opens the release page, for the person who will not let this app install
/// anything. A browser download is the route every phone understands.
typedef PageOpener = Future<bool> Function(String url);

enum _Phase { offer, downloading, ready, needsPermission, failed }

/// The update notice, and the update itself.
///
/// It downloads the APK inside the app, with a bar that moves, and hands the
/// file to Android's installer. One tap is left for him, at the install screen,
/// and that tap is the platform: no ordinary app installs itself.
///
/// The way out is deliberate. Before the file is on the phone the notice is a
/// gate and has no cancel. Once it is downloaded, or once the download failed,
/// or once Android is waiting on a permission, the notice can be dismissed: a
/// gate the app cannot satisfy would leave him with an app he cannot use.
class UpdateDialog extends StatefulWidget {
  const UpdateDialog({
    super.key,
    required this.release,
    this.downloadedPath,
    this.download,
    this.install,
    this.openSettings,
    this.openPage,
  });

  final ReleaseInfo release;

  /// The file an earlier attempt already downloaded and that still matches the
  /// published hash. When it is here the notice opens on Install instead of
  /// asking him to download the same 25 MB again.
  final String? downloadedPath;
  final ApkDownloader? download;
  final ApkInstaller? install;
  final Future<bool> Function()? openSettings;
  final PageOpener? openPage;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  late _Phase _phase = widget.downloadedPath == null
      ? _Phase.offer
      : _Phase.ready;
  int _received = 0;
  int _total = 0;
  late String? _path = widget.downloadedPath;
  DownloadResult? _failure;

  /// Bumped on every attempt, so a download that finishes after a newer one
  /// started cannot write over the newer one's state.
  int _attempt = 0;

  /// Gives up on a download that has stopped moving, so the notice cannot sit
  /// on a bar that never moves with no way out.
  Timer? _stall;

  ApkDownloader get _download => widget.download ?? downloadApk;

  ApkInstaller get _install => widget.install ?? installApk;

  Future<bool> Function() get _openSettings =>
      widget.openSettings ?? openInstallPermissionSettings;

  PageOpener get _openPage => widget.openPage ?? openReleasePage;

  @override
  void dispose() {
    _stall?.cancel();
    super.dispose();
  }

  Future<void> _startDownload() async {
    final attempt = ++_attempt;
    _stall?.cancel();
    setState(() {
      _phase = _Phase.downloading;
      _received = 0;
      _total = 0;
      _failure = null;
    });
    _armStall(attempt);
    final result = await _download(
      widget.release.downloadUrl,
      expectedSha256: widget.release.sha256,
      expectedSize: widget.release.size,
      onProgress: (received, total) {
        if (!mounted || _attempt != attempt) return;
        // The timer is a stall detector, not a deadline: every byte that lands
        // gives the download another ninety seconds. A 31 MB file on a slow
        // connection takes minutes and is not stuck, and a timer that never
        // reset would kill it while the bar was still moving - which is the one
        // thing this notice must never say.
        _armStall(attempt);
        setState(() {
          _received = received;
          _total = total;
        });
      },
    );
    if (!mounted || _attempt != attempt) return;
    _stall?.cancel();
    if (!result.ok) {
      setState(() {
        _phase = _Phase.failed;
        _failure = result;
      });
      return;
    }
    _path = result.path;
    await _handToInstaller();
  }

  /// Gives up when no bytes have arrived for ninety seconds.
  ///
  /// A fire ends the attempt as well as the screen: the downloader cannot be
  /// stopped from here, so its completion is disowned (`_attempt` moves on) and
  /// can neither install nor draw over the failure the person is looking at.
  void _armStall(int attempt) {
    _stall?.cancel();
    _stall = Timer(const Duration(seconds: 90), () {
      if (!mounted || _attempt != attempt) return;
      _attempt++;
      setState(() {
        _phase = _Phase.failed;
        _failure = const DownloadResult.failed(
          DownloadFailure.noNetwork,
          'no progress for 90 s',
        );
      });
    });
  }

  Future<void> _handToInstaller() async {
    final path = _path;
    if (path == null) return;
    final outcome = await _install(path);
    if (!mounted) return;
    switch (outcome) {
      case InstallOutcome.started:
        setState(() => _phase = _Phase.ready);
      case InstallOutcome.needsPermission:
        setState(() => _phase = _Phase.needsPermission);
      case InstallOutcome.noInstaller:
      case InstallOutcome.failed:
        setState(() {
          _phase = _Phase.failed;
          _failure = const DownloadResult.failed(DownloadFailure.unsupported);
        });
    }
  }

  Future<void> _askForPermission() async {
    await _openSettings();
    if (!mounted) return;
    setState(() => _phase = _Phase.ready);
  }

  @override
  Widget build(BuildContext context) {
    return SheetDialog(
      title: tr('Update available'),
      body: _sentence(),
      field: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_phase == _Phase.downloading) ...[
            const SizedBox(height: 14),
            _progress(),
          ],
          if (_phase == _Phase.failed && _reason().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(_reason(), style: _labelStyle),
          ],
          // The exception's own words, on screen. A user does not send a log;
          // if the cause is not on the screen it may as well not exist.
          if (_phase == _Phase.failed && _detail().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              _detail(),
              style: _labelStyle.copyWith(fontSize: 10),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          // When Android is in the way, the same APK is on the release page and
          // a browser can fetch it. This is the way out that needs no permission
          // from anybody: he refused, so he gets the file the way every phone
          // understands.
          if (_pageOffered()) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: _openThePage,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(tr('Download from the page'), style: _valueStyle),
            ),
          ],
        ],
      ),
      confirmOnly:
          !widget.release.hasVerifiableDigest ||
          _phase == _Phase.offer ||
          _phase == _Phase.downloading,
      confirmEnabled: _phase != _Phase.downloading,
      confirmLabel: _confirmLabel(),
      onConfirm: _confirmAction(),
      cancelLabel: tr('Later'),
      // The two builds, in one line under the button: which one he has and which
      // one he is being offered. It is read after the choice, so it does not
      // stand between him and the button.
      footer: Text(
        trf('You have {0} · New {1}', [
          sym('v$kAppVersion (build $kAppBuild)'),
          sym('v${widget.release.stamp}'),
        ]),
        style: _labelStyle.copyWith(fontSize: 10.5),
      ),
    );
  }

  /// True in the two states where the phone, not the download, is what stopped
  /// the update: Android will not install from this app, or the installer would
  /// not open.
  bool _pageOffered() =>
      widget.release.pageUrl.isNotEmpty &&
      (_phase == _Phase.needsPermission ||
          (_phase == _Phase.failed && _failedAtTheInstall()));

  Future<void> _openThePage() async {
    await _openPage(widget.release.pageUrl);
  }

  /// The dialog has three things on it: the title, the action, and the two
  /// builds under them. He said so, twice, and the second time was after seeing
  /// a one-line version of this paragraph: the explanation is gone, not
  /// shortened.
  ///
  /// One state keeps a sentence, and it is not an explanation: a release
  /// published without a usable digest cannot be downloaded or installed at
  /// all, and the button there is Close. A dead end with no reason is the one
  /// thing worse than a paragraph.
  String _sentence() {
    if (!widget.release.hasVerifiableDigest) {
      return tr(
        'This release was published without a usable hash, so it will not be downloaded or installed.',
      );
    }
    return '';
  }

  String _confirmLabel() {
    if (!widget.release.hasVerifiableDigest) return tr('Close');
    return switch (_phase) {
      _Phase.offer => tr('Install'),
      // The button says what the bar says: a dead button with no number on it
      // reads as a hang.
      _Phase.downloading =>
        _total > 0
            ? trf('Downloading… {0}', [
                sym('${(_received / _total * 100).round()}%'),
              ])
            : tr('Downloading…'),
      _Phase.ready => tr('Install'),
      // Why the button opens a settings screen instead of installing: in the
      // label, because there is no paragraph left to say it in.
      _Phase.needsPermission => tr('Open settings to allow install'),
      _Phase.failed => tr('Retry'),
    };
  }

  VoidCallback? _confirmAction() {
    if (!widget.release.hasVerifiableDigest) {
      return () => Navigator.pop(context);
    }
    return switch (_phase) {
      _Phase.offer || _Phase.failed => _startDownload,
      _Phase.downloading => null,
      _Phase.ready => _handToInstaller,
      _Phase.needsPermission => _askForPermission,
    };
  }

  /// True when the file arrived and the phone would not open the install
  /// screen, which is a different sentence from a download that stopped.
  bool _failedAtTheInstall() =>
      _failure?.failure == DownloadFailure.unsupported;

  /// The cause, on its own line under the sentence. Empty when the sentence
  /// already said it.
  String _reason() {
    if (_failedAtTheInstall()) return '';
    if (_failure?.failure == DownloadFailure.corrupt) return '';
    if (_failure?.failure == DownloadFailure.size) return '';
    if (_failure?.failure == DownloadFailure.unverified) return '';
    return switch (_failure?.failure ?? DownloadFailure.server) {
      DownloadFailure.noNetwork => tr('No connection.'),
      DownloadFailure.notFound => tr('The release file is not there.'),
      DownloadFailure.disk => tr('No room on the phone for it.'),
      DownloadFailure.write => tr('The file could not be written.'),
      DownloadFailure.server ||
      DownloadFailure.none => tr('The server answered with an error.'),
      DownloadFailure.unsupported ||
      DownloadFailure.corrupt ||
      DownloadFailure.size ||
      DownloadFailure.unverified => '',
    };
  }

  /// The downloader's own words, when they say more than the sentence.
  ///
  /// A hash and a byte count are how a developer reads a failure; he asked for
  /// one sentence instead, so the two failures a person can do something about
  /// (a file that did not arrive, a file that arrived wrong) say their sentence
  /// and keep the digest off the screen. It is still in the log.
  String _detail() {
    if (_failure?.failure == DownloadFailure.corrupt ||
        _failure?.failure == DownloadFailure.size) {
      return '';
    }
    final text = (_failure?.detail ?? '').trim();
    if (text.isEmpty || text == _reason()) return '';
    return text;
  }

  Widget _progress() {
    final fraction = _total > 0 ? (_received / _total).clamp(0.0, 1.0) : null;
    final percent = _total > 0 ? '${(fraction! * 100).round()}%' : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 6,
            backgroundColor: context.palette.fill.withValues(alpha: 0.18),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          percent.isEmpty
              ? tr('Starting the download…')
              // The percentage first, because that is the number he asked for;
              // the sizes follow so a slow connection can be read too. Each side
              // is its own run: an Arabic sentence around "7.0 MB" otherwise
              // reorders the unit and the number.
              : trf('{0} · {1} of {2}', [
                  sym(percent),
                  sym(_mb(_received)),
                  sym(_mb(_total)),
                ]),
          style: _labelStyle,
        ),
      ],
    );
  }

  /// Bytes as the phone's own storage screen would write them.
  String _mb(int bytes) {
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(mb >= 10 ? 0 : 1)} MB';
  }

  TextStyle get _labelStyle => TextStyle(
    fontFamily: 'Manrope',
    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
    fontSize: 11,
    color: context.palette.muted,
  );

  TextStyle get _valueStyle => TextStyle(
    fontFamily: 'Manrope',
    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: context.palette.ink,
  );
}
