import 'package:flutter/services.dart';

/// What the phone did with the APK the app handed it.
enum InstallOutcome {
  /// The system's install screen is up. Whether he taps install there is the
  /// system's business and not something the app can see.
  started,

  /// Android will not install from this app until he allows it once.
  needsPermission,

  /// Nothing on the phone can open a package, which is unusual and means the
  /// file is still there for another try.
  noInstaller,

  /// Anything else, including a build with no Android side at all.
  failed,
}

const MethodChannel _channel = MethodChannel('astruct/update');

/// Hands the downloaded file to Android's own installer.
///
/// The app cannot install it itself: no ordinary app can, on any Android
/// version, and that is the platform rather than a gap here. What the app can do
/// is put the file in front of the system installer with one tap left, which is
/// what this does.
Future<InstallOutcome> installApk(String path) async {
  try {
    final status = await _channel
        .invokeMethod<String>('installApk', {'path': path})
        .timeout(const Duration(seconds: 10));
    switch (status) {
      case 'started':
        return InstallOutcome.started;
      case 'needsPermission':
        return InstallOutcome.needsPermission;
      case 'noInstaller':
        return InstallOutcome.noInstaller;
      default:
        return InstallOutcome.failed;
    }
  } catch (_) {
    return InstallOutcome.failed;
  }
}

/// Whether Android will actually show the update notification.
///
/// False means he turned notifications off for this app, and then the notice
/// inside the app is the only signal there is. An answer the app cannot get
/// counts as true, so a platform with no Android side never shows the warning.
Future<bool> notificationsEnabled() async {
  try {
    final enabled = await _channel
        .invokeMethod<bool>('notificationsEnabled')
        .timeout(const Duration(seconds: 3));
    return enabled ?? true;
  } catch (_) {
    return true;
  }
}

/// Remembers the version he dismissed, so the background check does not post
/// the same notification again. It is the Android side that runs that check, so
/// the memory has to live there.
Future<void> recordDeclinedVersion(String version) async {
  try {
    await _channel.invokeMethod<void>('declineVersion', {'version': version});
  } catch (_) {
    // Nothing depends on this landing: the worst case is one repeated
    // notification, not a broken update.
  }
}

/// Opens the release page in the phone's browser.
///
/// The way out when Android will not install from this app and he does not want
/// to grant that: the same APK is on the page, and a download from a browser is
/// the route every phone understands. No dependency: the Android side opens it
/// with an intent, the way the installer is opened.
Future<bool> openReleasePage(String url) async {
  try {
    final opened = await _channel
        .invokeMethod<bool>('openUrl', {'url': url})
        .timeout(const Duration(seconds: 5));
    return opened ?? false;
  } catch (_) {
    return false;
  }
}

/// Opens the one Android screen that turns on "install unknown apps" for this
/// app. It is a settings screen, not a browser, and the setting is per app on
/// Android 8 and later.
Future<bool> openInstallPermissionSettings() async {
  try {
    final opened = await _channel
        .invokeMethod<bool>('openInstallSettings')
        .timeout(const Duration(seconds: 5));
    return opened ?? false;
  } catch (_) {
    return false;
  }
}
