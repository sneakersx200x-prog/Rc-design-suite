import 'download_report.dart';

/// A browser build has no APK to fetch and no installer to hand it to: the page
/// it is running is already whatever the server last published. The check
/// answers nothing on this platform, so this is never reached, and it says so
/// rather than pretending to download.
Future<DownloadResult> downloadApk(
  String url, {
  required void Function(int received, int total) onProgress,
  String expectedSha256 = '',
  int expectedSize = 0,
  String? intoPath,
  Duration bodyStall = const Duration(seconds: 30),
}) async => const DownloadResult.failed(DownloadFailure.unsupported);

/// Nothing is ever downloaded here, so there is never a file to reuse.
Future<String?> verifiedApk(
  String expectedSha256, {
  String? intoPath,
  int expectedSize = 0,
}) async => null;

/// Nothing was downloaded, so there is nothing to sweep.
Future<void> clearDownloadedApks({String? keep}) async {}
