import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'release_check.dart';

/// The phone's own network stack, with no credential in it: the release list
/// and the APK are public, and a token inside a binary is a token on every
/// phone that installs it.
///
/// Every failure is named rather than swallowed. The caller still treats all of
/// them the same way - the app opens as it did - but the name is what the log
/// and the line in Settings show, so "no notice" can be explained later.
Future<FetchBody> fetchLatestRelease(String url, Duration timeout) async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final request = await client.getUrl(Uri.parse(url)).timeout(timeout);
    request.headers.set(HttpHeaders.userAgentHeader, 'ASTRUCT-update-check');
    request.headers.set(
      HttpHeaders.acceptHeader,
      'application/vnd.github+json',
    );
    final response = await request.close().timeout(timeout);
    if (response.statusCode == HttpStatus.notFound) {
      await response.drain<void>().timeout(timeout);
      return const FetchBody.failed(CheckFailure.notFound);
    }
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>().timeout(timeout);
      return const FetchBody.failed(CheckFailure.server);
    }
    final body = await response.transform(utf8.decoder).join().timeout(timeout);
    return FetchBody.answer(body);
  } on SocketException {
    return const FetchBody.failed(CheckFailure.noNetwork);
  } on HandshakeException {
    return const FetchBody.failed(CheckFailure.noNetwork);
  } on TimeoutException {
    return const FetchBody.failed(CheckFailure.timeout);
  } on HttpException {
    return const FetchBody.failed(CheckFailure.server);
  } catch (_) {
    // Anything else - a body that is not UTF-8, a closed socket mid-read - is
    // an answer the app cannot use, and it says so.
    return const FetchBody.failed(CheckFailure.malformed);
  } finally {
    client.close(force: true);
  }
}
