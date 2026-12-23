import 'package:flutter/services.dart';

/// Hands a link to whatever the phone opens links with.
///
/// The app has no URL-opener plugin, and adding one means a new dependency and
/// a lockfile resolved on the build machine, which this build refuses: it
/// restores the committed lock and stops if the pubspec moved. So the Android
/// side answers one method on one channel instead, and the rest of the app is
/// left as it is.
const MethodChannel _channel = MethodChannel('astruct/update');

/// True when the link was handed off, false when it could not be.
///
/// False is not silent: the gate then prints the link itself, so a button that
/// did nothing never leaves him with no way to update.
Future<bool> openDownload(String url) async {
  try {
    // A phone answers in milliseconds. The ceiling is there so a hand-off that
    // never answers prints the link instead of leaving a button that looks
    // dead.
    final opened = await _channel
        .invokeMethod<bool>('openUrl', {'url': url})
        .timeout(const Duration(seconds: 3));
    return opened ?? false;
  } catch (_) {
    return false;
  }
}
