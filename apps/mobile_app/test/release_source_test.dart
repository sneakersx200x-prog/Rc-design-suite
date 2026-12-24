import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_version.dart';
import 'package:astruct/update/release_check.dart';
import 'package:astruct/update/release_manifest.dart';
import 'package:astruct/update/release_source_io.dart';
import 'package:astruct/update/update_gate.dart';

// What the app does when the answer is not an answer.
//
// The API can be unreachable, can rate-limit, can answer 500, can answer
// something that is not a release at all - and none of those may show him
// anything, offer him an older version, or stop the app opening. These run the
// real network code against a real socket, so the mapping from a status code to
// the app's behaviour is measured rather than assumed.

final String _digest = List<String>.filled(64, 'a').join();

String _body(String tag) => jsonEncode({
  'tag_name': tag,
  'html_url': 'https://example.test/r',
  'body': '',
  'assets': [
    {
      'name': 'app-release.apk',
      'browser_download_url': 'https://example.test/app.apk',
      'digest': 'sha256:$_digest',
    },
  ],
});

/// One request, one canned answer, then the server goes away.
Future<(int, Future<FetchBody>)> _served(int status, String body) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final answer = fetchLatestRelease(
    'http://127.0.0.1:${server.port}/releases/latest',
    const Duration(seconds: 5),
  );
  server.listen((request) async {
    request.response.statusCode = status;
    request.response.headers.contentType = ContentType.json;
    request.response.write(body);
    await request.response.close();
    await server.close(force: true);
  });
  return (server.port, answer);
}

void main() {
  test('200 with a release is the newest version', () async {
    final (_, answer) = await _served(200, _body('v99.0.0'));
    final fetched = await answer;
    expect(fetched.failure, isNull);
    final check = ReleaseCheck.ok(
      ReleaseInfo.fromLatestReleaseJson(fetched.body!)!,
    );
    expect(UpdateGate.noticeDue(check), isTrue);
  });

  test('a status that is not 200 says nothing, whatever it is', () async {
    for (final status in <int>[403, 429, 500, 502, 503]) {
      final (_, answer) = await _served(status, '{"message":"rate limited"}');
      final fetched = await answer;
      expect(fetched.body, isNull, reason: '$status carried a body');
      expect(fetched.failure, isNotNull, reason: '$status has no reason');
      final check = ReleaseCheck.failed(fetched.failure!);
      expect(
        UpdateGate.noticeDue(check),
        isFalse,
        reason: '$status raised a notice',
      );
    }
  });

  test('404 is its own reason, and still raises nothing', () async {
    final (_, answer) = await _served(404, '{"message":"Not Found"}');
    final fetched = await answer;
    expect(fetched.failure, CheckFailure.notFound);
    expect(
      UpdateGate.noticeDue(ReleaseCheck.failed(fetched.failure!)),
      isFalse,
    );
  });

  test('an answer that is not a release raises nothing', () async {
    for (final body in <String>[
      '',
      'not json',
      '{}',
      '[]',
      '{"tag_name":""}',
    ]) {
      final (_, answer) = await _served(200, body);
      final fetched = await answer;
      final info = fetched.body == null
          ? null
          : ReleaseInfo.fromLatestReleaseJson(fetched.body!);
      final check = info == null
          ? ReleaseCheck.failed(fetched.failure ?? CheckFailure.malformed)
          : ReleaseCheck.ok(info);
      expect(UpdateGate.noticeDue(check), isFalse, reason: 'body: $body');
    }
  });

  test('an older release never offers him a downgrade', () async {
    final (_, answer) = await _served(200, _body('v0.0.1'));
    final fetched = await answer;
    final info = ReleaseInfo.fromLatestReleaseJson(fetched.body!)!;
    expect(UpdateGate.noticeDue(ReleaseCheck.ok(info)), isFalse);
    // And the same release he is running is not an update either.
    final same = ReleaseInfo.fromLatestReleaseJson(_body('v$kAppVersion'))!;
    expect(UpdateGate.noticeDue(ReleaseCheck.ok(same)), isFalse);
  });

  test('no network at all is a reason, not a crash', () async {
    // A port that was just closed: the connection is refused.
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    await server.close(force: true);
    final fetched = await fetchLatestRelease(
      'http://127.0.0.1:$port/releases/latest',
      const Duration(seconds: 3),
    );
    expect(fetched.body, isNull);
    expect(fetched.failure, isNotNull);
    expect(
      UpdateGate.noticeDue(ReleaseCheck.failed(fetched.failure!)),
      isFalse,
    );
  });
}
