import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_version.dart';
import 'apk_download.dart';
import 'check_log.dart';
import 'install_apk.dart';
import 'release_check.dart';
import 'release_manifest.dart';
import 'release_source.dart';
import 'update_dialog.dart';

/// How the gate asks the network, so a test can answer for it.
typedef ReleaseCheckFn = Future<ReleaseCheck> Function();

/// The check inside the app, and the notice it can put in front of it.
///
/// It runs twice, and only twice: once when the app opens, and once when it
/// comes back from the background. It never holds the app up while it waits -
/// the splash and the home screen are already there when the answer comes back -
/// and when there is no answer at all, nothing happens beyond a line in the log.
///
/// The second run is what makes the notice dependable: a launch that was closed
/// inside the six-second timeout used to be a launch that said nothing, and he
/// would be told nothing while a newer release was published. It is not a poll:
/// a run that is already going, a notice that is already up, and a return within
/// [resumeGap] of the last answer all stop it.
///
/// The background half lives on the Android side: a scheduled alarm asks the
/// same question while the app is closed and posts a notification. Both read the
/// same release, and both write the same one-line record, so they cannot
/// disagree and the app can say afterwards which of them found nothing and why.
class UpdateGate {
  const UpdateGate._();

  /// A check is in the network right now.
  static bool _running = false;

  /// The notice is on screen. A second one would stack on top of it.
  static bool _noticeUp = false;

  /// When the last check finished, whatever it found.
  static DateTime? _lastFinishedAt;

  /// The version whose notice he closed in this run of the app. The notice
  /// comes back at the next launch - the app does have to say it - but not
  /// because he switched to another app for a minute.
  static String? _dismissedVersion;

  /// How long after an answer a return to the foreground is not a new question.
  static const Duration resumeGap = Duration(seconds: 30);

  /// The shortest gap between two checks on this phone, from either half of
  /// the check. His data is limited and the release list does not change every
  /// hour: one question a day is the whole budget, and it is the same day the
  /// alarm keeps. A build that is handed to other people must not spend their
  /// data either.
  ///
  /// The one exception is an attempt that never reached the server. A phone
  /// with no signal, or one that timed out, spent nothing, so it is allowed
  /// another try sooner rather than being silent for a day because it was
  /// in a lift when the app opened.
  static const Duration checkInterval = Duration(hours: 24);

  /// How soon a phone whose last attempt never reached the network may ask
  /// again. No bytes were spent on that attempt; this is only long enough that
  /// a launch loop cannot turn into a request loop.
  static const Duration offlineRetryGap = Duration(minutes: 15);

  /// Whether a check is allowed now, given the last one.
  ///
  /// The record is the one line both halves write (`check_log.dart`), so a
  /// background check an hour ago also holds back the in-app one: the rule is
  /// about the phone's data, not about which half asked.
  @visibleForTesting
  static bool checkDue(
    LastCheck? last,
    DateTime now, {
    Duration interval = checkInterval,
    Duration offlineRetry = offlineRetryGap,
  }) {
    if (last == null) return true;
    final age = now.difference(last.at);
    // A clock that moved backwards (a time zone change, a phone whose date was
    // set wrong) must not lock the check out for ever.
    if (age.isNegative) return true;
    if (!last.ok) {
      final offline =
          last.failure == CheckFailure.noNetwork ||
          last.failure == CheckFailure.timeout;
      if (offline) return age >= offlineRetry;
    }
    return age >= interval;
  }

  /// Asks what the newest release is and shows the notice when this build is
  /// older than it.
  ///
  /// [check] is the seam a test answers through: it stands in for the network so
  /// the decision - a newer release raises the notice, the same one raises
  /// nothing - can be read without a phone and without a release being
  /// published.
  static Future<void> check(
    GlobalKey<NavigatorState> navigator, {
    bool onResume = false,
    ReleaseCheckFn? check,
  }) async {
    if (_running || _noticeUp) return;
    if (onResume) {
      final last = _lastFinishedAt;
      if (last != null && DateTime.now().difference(last) < resumeGap) return;
    }
    // The phone's budget, before anything goes on the network: the newest line
    // in the log, whichever half wrote it. A launch an hour after the alarm
    // checked asks nothing.
    if (!checkDue(await CheckLog.read(), DateTime.now())) return;
    _running = true;
    try {
      await _run(navigator, check ?? checkForLatestRelease);
    } finally {
      _running = false;
      _lastFinishedAt = DateTime.now();
    }
  }

  /// Whether this answer is one the app has to put in front of him.
  ///
  /// Three things can make it no: an answer the app could not read, a release
  /// that is not newer than the build on the phone - the common case, every
  /// launch after an update - and a version he already closed the notice on in
  /// this run of the app. A notice about the version he is already running is
  /// the one failure that would make the notice worthless.
  @visibleForTesting
  static bool noticeDue(ReleaseCheck result, {String? dismissed}) {
    final latest = result.release;
    if (latest == null) return false;
    if (!_isNewer(latest)) return false;
    if (latest.stamp == dismissed) return false;
    return true;
  }

  /// Whether [release] is one this build does not have, build number included.
  ///
  /// The build is part of the answer because two builds can be published under
  /// one version, and a phone on the earlier one would otherwise be told it was
  /// current while it was a build behind.
  static bool _isNewer(ReleaseInfo latest) => isNewerRelease(
    latest.version,
    kAppVersion,
    latestBuild: latest.build,
    installedBuild: kAppBuild,
  );

  static Future<void> _run(
    GlobalKey<NavigatorState> navigator,
    ReleaseCheckFn ask,
  ) async {
    final result = await ask();
    // Written before anything is shown, so the trail exists even when the
    // notice is about to take the app away.
    await CheckLog.record(result);
    final latest = result.release;
    if (latest == null) return;
    if (!_isNewer(latest)) {
      // Nothing to offer this build, so a file an earlier attempt left is not an
      // update for it.
      unawaited(clearDownloadedApks());
      return;
    }
    if (!noticeDue(result, dismissed: _dismissedVersion)) return;
    // A file an earlier attempt downloaded is reused when it still matches the
    // published hash. His connection is not free, and closing the app before
    // installing should not cost him the same 25 MB twice. A file that no longer
    // matches is deleted here rather than offered.
    final ready = await verifiedApk(latest.sha256, expectedSize: latest.size);
    unawaited(clearDownloadedApks(keep: ready));
    final context = navigator.currentContext;
    if (context == null || !context.mounted) return;
    _noticeUp = true;
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => UpdateDialog(release: latest, downloadedPath: ready),
      );
    } finally {
      _noticeUp = false;
    }
    // Anything that closes the notice is a refusal, whichever way he did it: the
    // button, the back gesture or the barrier. It is what stops the
    // notification for this version, and it keeps the notice off a resume in
    // this same run. A successful install never returns here: the system
    // installer takes the app away.
    _dismissedVersion = latest.stamp;
    await recordDeclinedVersion(latest.stamp);
  }
}
