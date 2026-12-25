import 'download_report.dart';
import 'apk_download_io.dart'
    if (dart.library.html) 'apk_download_web.dart'
    as impl;

/// Fetches the update's APK into the app's own temporary folder, reporting how
/// far it has got.
///
/// It runs inside the app and not in a browser: the file has to be on the phone
/// for the package installer to see it, and a browser download leaves it in a
/// folder the app cannot hand over.
/// [expectedSha256] is the digest the release published for this file. When it
/// is not empty the bytes are hashed as they arrive and a file that does not
/// match is deleted instead of offered: an APK that fails its hash is never
/// handed to the installer.
/// [expectedSize] is the length the release published, or 0 when it published
/// none. A file of any other length is deleted before it is hashed, so a
/// download that stopped early is named as that and not as a corrupt file.
/// [intoPath] is the folder the file goes in; null means the app's own cache
/// folder, and a test passes its own so the real download path can be exercised
/// without a phone.
/// [bodyStall] is how long the stream may go silent before the connection is
/// called dead. A test passes a short one; the app uses thirty seconds.
Future<DownloadResult> downloadApk(
  String url, {
  required void Function(int received, int total) onProgress,
  String expectedSha256 = '',
  int expectedSize = 0,
  String? intoPath,
  Duration bodyStall = const Duration(seconds: 30),
}) => impl.downloadApk(
  url,
  onProgress: onProgress,
  expectedSha256: expectedSha256,
  expectedSize: expectedSize,
  intoPath: intoPath,
  bodyStall: bodyStall,
);

/// The APK an earlier attempt downloaded, if it is still the published file.
Future<String?> verifiedApk(
  String expectedSha256, {
  String? intoPath,
  int expectedSize = 0,
}) => impl.verifiedApk(
  expectedSha256,
  intoPath: intoPath,
  expectedSize: expectedSize,
);

/// Removes APKs left by an earlier attempt, so a finished install does not
/// leave a 24 MB file behind on his phone for ever.
Future<void> clearDownloadedApks({String? keep}) =>
    impl.clearDownloadedApks(keep: keep);
