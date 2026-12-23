import 'release_check.dart';

/// A browser build has nothing to install: the page it is running is already
/// whatever the server last published. There is no version to compare and no
/// download to offer, so the check answers nothing and the gate never appears.
Future<FetchBody> fetchLatestRelease(String url, Duration timeout) async =>
    const FetchBody.failed(CheckFailure.unsupported);
