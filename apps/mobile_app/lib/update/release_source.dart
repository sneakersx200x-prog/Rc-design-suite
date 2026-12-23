// The one thing the app asks the network.
//
// The answer only ever adds a gate to the app. Every failure - no network, a
// timeout, an HTTP error, a rate limit, a body that is not what was expected, a
// platform whose build has no network stack - comes back as null, and the app
// opens and works exactly as it did. He works on sites with no signal, and a
// version check must never be able to stop a working build from starting.

import 'release_manifest.dart';
import 'release_source_io.dart'
    if (dart.library.html) 'release_source_web.dart'
    as impl;

/// Where the newest release is published. The releases on the app's own
/// repository are also where the APK he installs comes from, so this is one
/// place to look rather than two, and publishing a release is the only step an
/// update needs.
const String kLatestReleaseUrl =
    'https://api.github.com/repos/sneakersx200x-prog/Rc-design-suite/releases/latest';

/// How long the app waits before it decides it does not know.
const Duration kReleaseCheckTimeout = Duration(seconds: 6);

/// The newest published release, or null when the app could not find out.
Future<ReleaseInfo?> latestRelease() async {
  try {
    final body = await impl.fetchLatestRelease(
      kLatestReleaseUrl,
      kReleaseCheckTimeout,
    );
    if (body == null) return null;
    return ReleaseInfo.fromLatestReleaseJson(body);
  } catch (_) {
    return null;
  }
}
