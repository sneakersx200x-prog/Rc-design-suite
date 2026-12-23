import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/update/release_check.dart';
import 'package:astruct/update/release_source.dart';

// The check has two halves that used to be one: asking, and reading the answer.
// What this pins is the second half - every way of failing keeps its own name,
// so the line in Settings can say which one happened instead of "it did not
// work". A name that collapsed into another would make a phone with no signal
// look like a repository with no release.

final String _digest = List<String>.filled(64, 'a').join();

String _body({String tag = 'v1.15.0', String? digest}) =>
    '''
{"tag_name":"$tag",
 "html_url":"https://github.com/o/r/releases/tag/$tag",
 "body":"notes",
 "assets":[{"name":"ASTRUCT-v1.15.0.apk",
   "browser_download_url":"https://github.com/o/r/releases/download/$tag/ASTRUCT-v1.15.0.apk",
   "digest":"sha256:${digest ?? _digest}"}]}
''';

Future<ReleaseCheck> _run(FetchBody answer) => checkForLatestRelease(
  fetch: (url, timeout) async {
    expect(url, kLatestReleaseUrl);
    expect(timeout, kReleaseCheckTimeout);
    return answer;
  },
);

void main() {
  test('an answer the app can read becomes a release', () async {
    final result = await _run(FetchBody.answer(_body()));
    expect(result.isOk, isTrue);
    expect(result.release!.version, '1.15.0');
    expect(result.release!.sha256, _digest);
    expect(result.release!.hasVerifiableDigest, isTrue);
  });

  test('every way of failing keeps its own name', () async {
    for (final reason in <String>[
      CheckFailure.noNetwork,
      CheckFailure.timeout,
      CheckFailure.notFound,
      CheckFailure.server,
      CheckFailure.unsupported,
    ]) {
      final result = await _run(FetchBody.failed(reason));
      expect(result.isOk, isFalse, reason: reason);
      expect(result.failure, reason);
    }
  });

  test('an answer that is not the release is malformed, not a crash', () async {
    for (final body in <String>['', '{}', 'not json at all', '[]']) {
      final result = await _run(FetchBody.answer(body));
      expect(result.isOk, isFalse, reason: body);
      expect(result.failure, CheckFailure.malformed, reason: body);
    }
  });

  test('a fetch that throws is malformed and never escapes', () async {
    final result = await checkForLatestRelease(
      fetch: (url, timeout) async => throw StateError('boom'),
    );
    expect(result.isOk, isFalse);
    expect(result.failure, CheckFailure.malformed);
  });

  test('no release still answers null through the old entry point', () async {
    final result = await checkForLatestRelease(
      fetch: (url, timeout) async =>
          const FetchBody.failed(CheckFailure.timeout),
    );
    expect(result.release, isNull);
    expect(result.failure, CheckFailure.timeout);
  });
}
