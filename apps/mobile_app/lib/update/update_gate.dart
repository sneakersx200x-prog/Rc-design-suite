import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_version.dart';
import 'apk_download.dart';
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
    // The APK from an earlier attempt goes here and not after the install: the
    // installer reads the file after the app has handed it over, so deleting it
    // on the way out would pull it out from under the install.
    unawaited(clearDownloadedApks());
    final latest = await latestRelease();
    if (latest == null) return;
    if (!isNewerRelease(latest.version, kAppVersion)) return;
    final context = navigator.currentContext;
    if (context == null || !context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UpdateDialog(release: latest),
    );
  }
}
