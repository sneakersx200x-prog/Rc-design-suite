// The one thing the app asks the network.
//
// THE REPOSITORY HAS TO STAY PUBLIC. The app asks `releases/latest` with no
// token, on purpose: a token in a binary is a token on every phone that installs
// it. A private repository answers an unauthenticated request with 404, so
// making this repository private does not break the check loudly - it turns the
// feature off in silence, and the notice simply never comes again. If the
// repository has to be private, this endpoint has to be replaced with something
// public first (a published release list, or a signed manifest somewhere else).
//
// The answer only ever adds a gate to the app. Every failure - no network, a
// timeout, an HTTP error, a rate limit, a body that is not what was expected, a
// platform whose build has no network stack - leaves the app opening and
// working exactly as it did. He works on sites with no signal, and a version
// check must never be able to stop a working build from starting.

import 'release_check.dart';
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

/// How a fetch is made. The default is the real network; a test passes its own
/// so the mapping from an answer to a result can be read without a phone.
typedef ReleaseFetcher = Future<FetchBody> Function(
  String url,
  Duration timeout,
);

/// Asks what the newest release is, and says why when it cannot find out.
Future<ReleaseCheck> checkForLatestRelease({ReleaseFetcher? fetch}) async {
  final ask = fetch ?? impl.fetchLatestRelease;
  try {
    final fetched = await ask(kLatestReleaseUrl, kReleaseCheckTimeout);
    final body = fetched.body;
    if (body == null) {
      return ReleaseCheck.failed(fetched.failure ?? CheckFailure.noNetwork);
    }
    final info = ReleaseInfo.fromLatestReleaseJson(body);
    if (info == null) return const ReleaseCheck.failed(CheckFailure.malformed);
    return ReleaseCheck.ok(info);
  } catch (_) {
    return const ReleaseCheck.failed(CheckFailure.malformed);
  }
}

/// The newest published release, or null when the app could not find out.
Future<ReleaseInfo?> latestRelease() async =>
    (await checkForLatestRelease()).release;
