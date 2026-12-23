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
Future<DownloadResult> downloadApk(
  String url, {
  required void Function(int received, int total) onProgress,
}) => impl.downloadApk(url, onProgress: onProgress);

/// Removes APKs left by an earlier attempt, so a finished install does not
/// leave a 24 MB file behind on his phone for ever.
Future<void> clearDownloadedApks({String? keep}) =>
    impl.clearDownloadedApks(keep: keep);
