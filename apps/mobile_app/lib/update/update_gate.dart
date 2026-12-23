import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_version.dart';
import 'apk_download.dart';
import 'install_apk.dart';
import 'release_manifest.dart';
import 'release_source.dart';
import 'update_dialog.dart';

/// The launch check, and the notice it can put in front of the app.
///
/// It runs once, at launch, and it never holds the app up while it waits: the
/// splash and the home screen are already there when the answer comes back.
/// When the answer is a newer release the notice appears and offers to download
/// it. When there is no answer at all, nothing happens.
///
/// The background check is the other half, and it lives on the Android side:
/// a scheduled alarm asks the same question while the app is closed and posts a
/// notification. Both read the same release, so they cannot disagree.
class UpdateGate {
  const UpdateGate._();

  /// Asks what the newest release is and shows the notice when this build is
  /// older than it.
  static Future<void> check(GlobalKey<NavigatorState> navigator) async {
    final latest = await latestRelease();
    if (latest == null) return;
    if (!isNewerRelease(latest.version, kAppVersion)) {
      // Nothing to offer this build, so a file an earlier attempt left is not an
      // update for it.
      unawaited(clearDownloadedApks());
      return;
    }
    // A file an earlier attempt downloaded is reused when it still matches the
    // published hash. His connection is not free, and closing the app before
    // installing should not cost him the same 25 MB twice. A file that no longer
    // matches is deleted here rather than offered.
    final ready = await verifiedApk(latest.sha256);
    unawaited(clearDownloadedApks(keep: ready));
    final context = navigator.currentContext;
    if (context == null || !context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UpdateDialog(release: latest, downloadedPath: ready),
    );
    // Anything that closes the notice is a refusal, whichever way he did it: the
    // button, the back gesture or the barrier. It is what stops the
    // notification for this version. A successful install never returns here:
    // the system installer takes the app away.
    await recordDeclinedVersion(latest.version);
  }
}
