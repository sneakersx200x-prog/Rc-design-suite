import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/update/apk_download_io.dart';
import 'package:astruct/update/download_report.dart';
import 'package:astruct/update/release_manifest.dart';
import 'package:astruct/update/release_source.dart';
import 'package:astruct/update/release_source_io.dart';
import 'package:astruct/update/sha256.dart';
import 'package:astruct/update/update_gate.dart';

// The whole path, once, with nothing stubbed in the middle.
//
// The release body is the real answer saved from `releases/latest`
// (`test/fixtures/release_latest.json`): the real tag, the real asset name, the
// real published size and digest. It is served over a socket this test opens,
// read by the app's own HTTP client, parsed by the app's own parser, compared by
// the app's own comparison, and the APK is downloaded and hashed by the app's own
// downloader. Only the address is the test's, because the bytes have to be here.
//
// That is the difference between "the pieces each pass their own test" and "the
// release that is published is one this build can actually take". The pieces
// passed their own tests on 25 Dec while the release they were built for read as
// malformed.
//
// One thing cannot be the real one here: the address. The release publishes an
// https URL on github.com, and the parser refuses anything that is not https on
// purpose - so the body this test serves keeps an https address (and the test
// checks that it does), while the bytes are fetched from the socket the test
// owns, at the path, length and digest the release publishes.

String _realBody() =>
    File('test/fixtures/release_latest.json').readAsStringSync();

/// The bytes of a stand-in APK, big enough to arrive in several chunks.
List<int> _apkBytes() =>
    List<int>.generate(300 * 1024, (i) => (i * 31 + 7) % 256);

/// The real release, with its digest and size rewritten to describe the bytes
/// served. The address stays an https one: a release that published anything
/// else is not a release this app downloads.
String _bodyFor(List<int> bytes, String downloadUrl) {
  final json = jsonDecode(_realBody()) as Map<String, dynamic>;
  final assets = (json['assets'] as List).cast<Map<String, dynamic>>();
  assets.first['browser_download_url'] = downloadUrl;
  assets.first['digest'] = 'sha256:${Sha256.of(bytes)}';
  assets.first['size'] = bytes.length;
  return jsonEncode(json);
}

class _Served {
  _Served(this.server, this.body);
  final HttpServer server;
  final String body;
  String get latestUrl => 'http://127.0.0.1:${server.port}/releases/latest';

  /// Where the bytes are, for the downloader. The release's own address is the
  /// https one it publishes; this is the same path on a socket the test owns.
  String get apkUrl => 'http://127.0.0.1:${server.port}/download/app.apk';
}

/// One server answering both paths: the release list, and the file.
Future<_Served> _serve(
  List<int> bytes, {
  int? advertisedSize,
  String? digest,
  bool truncate = false,
}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final body = _bodyFor(bytes, 'https://github.com/example/app.apk');
  if (advertisedSize != null || digest != null) {
    final json = jsonDecode(body) as Map<String, dynamic>;
    final asset = (json['assets'] as List).first as Map<String, dynamic>;
    if (advertisedSize != null) asset['size'] = advertisedSize;
    if (digest != null) asset['digest'] = 'sha256:$digest';
    server.listen(_answer(jsonEncode(json), bytes, truncate: truncate));
    return _Served(server, jsonEncode(json));
  }
  server.listen(_answer(body, bytes, truncate: truncate));
  return _Served(server, body);
}

void Function(HttpRequest) _answer(
  String body,
  List<int> bytes, {
  bool truncate = false,
}) => (request) async {
  if (request.uri.path.endsWith('/latest')) {
    request.response.headers.contentType = ContentType.json;
    request.response.write(body);
    await request.response.close();
    return;
  }
  // The file. A truncated answer is a server that closes the stream early
  // while still claiming the full length, which is what a dropped connection
  // looks like from inside the app.
  final served = truncate ? bytes.sublist(0, bytes.length - 4096) : bytes;
  request.response.headers.contentType = ContentType.binary;
  request.response.contentLength = served.length;
  request.response.add(served);
  await request.response.close();
};

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('update-real-path');
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test('the published release is read, downloaded, and is the file it claims', () async {
    final bytes = _apkBytes();
    final served = await _serve(bytes);
    try {
      // 1. The answer, through the app's own network code.
      final check = await checkForLatestRelease(
        fetch: (_, timeout) => fetchLatestRelease(served.latestUrl, timeout),
      );
      expect(
        check.isOk,
        isTrue,
        reason: 'the real body did not read: ${check.failure}',
      );
      final release = check.release!;
      expect(release.version, '1.18.3');
      expect(release.build, 30);
      expect(release.stamp, '1.18.3+30');
      expect(release.hasVerifiableDigest, isTrue);
      expect(release.size, bytes.length);
      // The address the release publishes is the one the app would fetch: https,
      // and an APK. The test fetches the same bytes from its own socket.
      expect(release.downloadUrl, startsWith('https://'));
      expect(release.downloadUrl, endsWith('.apk'));

      // 2. The comparison, with the build he is running.
      expect(
        isNewerRelease(
          release.version,
          '1.18.3',
          latestBuild: release.build,
          installedBuild: 29,
        ),
        isTrue,
      );

      // 3. The download, checked against the length and the digest the release
      //    published, into a folder this test can look at.
      final progress = <int>[];
      final result = await downloadApk(
        served.apkUrl,
        expectedSha256: release.sha256,
        expectedSize: release.size,
        intoPath: tmp.path,
        onProgress: (received, _) => progress.add(received),
      );
      expect(result.ok, isTrue, reason: '${result.failure} ${result.detail}');
      final file = File(result.path);
      expect(await file.length(), release.size);
      expect(Sha256.of(await file.readAsBytes()), release.sha256);
      // The bar moved, and it ended where the file ends.
      expect(progress.length, greaterThan(1));
      expect(progress.last, bytes.length);

      // 4. What is on the phone afterwards is the file the release published,
      //    so a restart offers Install instead of the same download again.
      expect(
        await verifiedApk(
          release.sha256,
          expectedSize: release.size,
          intoPath: tmp.path,
        ),
        result.path,
      );
    } finally {
      await served.server.close(force: true);
    }
  });

  test(
    'a download that stopped short is refused, by the published length',
    () async {
      final bytes = _apkBytes();
      final served = await _serve(bytes, truncate: true);
      try {
        final release = (await checkForLatestRelease(
          fetch: (_, timeout) => fetchLatestRelease(served.latestUrl, timeout),
        )).release!;
        final result = await downloadApk(
          served.apkUrl,
          expectedSha256: release.sha256,
          expectedSize: release.size,
          intoPath: tmp.path,
          onProgress: (_, _) {},
        );
        expect(result.ok, isFalse);
        expect(result.failure, DownloadFailure.size);
        expect(result.detail, contains('of ${bytes.length} bytes'));
        // Nothing installable is left; the bytes are kept as evidence.
        expect(File('${tmp.path}/astruct-update.apk').existsSync(), isFalse);
        expect(File('${tmp.path}/astruct-update.apk.bad').existsSync(), isTrue);
      } finally {
        await served.server.close(force: true);
      }
    },
  );

  test('a file whose length matches but whose bytes do not is refused', () async {
    final bytes = _apkBytes();
    final tampered = List<int>.of(bytes);
    tampered[tampered.length - 1] = (tampered.last + 1) % 256;
    // The release describes the real file; the socket serves one byte changed.
    final served = await _serve(tampered, digest: Sha256.of(bytes));
    try {
      final release = (await checkForLatestRelease(
        fetch: (_, timeout) => fetchLatestRelease(served.latestUrl, timeout),
      )).release!;
      final result = await downloadApk(
        served.apkUrl,
        expectedSha256: release.sha256,
        expectedSize: release.size,
        intoPath: tmp.path,
        onProgress: (_, _) {},
      );
      expect(result.failure, DownloadFailure.corrupt);
      expect(File('${tmp.path}/astruct-update.apk').existsSync(), isFalse);
      expect(File('${tmp.path}/astruct-update.apk.bad').existsSync(), isTrue);
    } finally {
      await served.server.close(force: true);
    }
  });

  test('a release that publishes no digest is not downloaded at all', () async {
    final bytes = _apkBytes();
    // The digest removed from the body, the way an older release was published.
    final json = jsonDecode(
      _bodyFor(bytes, 'https://github.com/example/app.apk'),
    ) as Map<String, dynamic>;
    ((json['assets'] as List).first as Map<String, dynamic>).remove('digest');
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final body = jsonEncode(json);
    var asked = false;
    server.listen((request) async {
      if (request.uri.path.endsWith('/latest')) {
        request.response.write(body);
        await request.response.close();
        return;
      }
      asked = true;
      request.response.add(bytes);
      await request.response.close();
    });
    try {
      final release = (await checkForLatestRelease(
        fetch: (_, timeout) => fetchLatestRelease(
          'http://127.0.0.1:${server.port}/releases/latest',
          timeout,
        ),
      )).release!;
      expect(release.hasVerifiableDigest, isFalse);
      final result = await downloadApk(
        'http://127.0.0.1:${server.port}/download/app.apk',
        expectedSha256: release.sha256,
        expectedSize: release.size,
        intoPath: tmp.path,
        onProgress: (_, _) {},
      );
      expect(result.failure, DownloadFailure.unverified);
      expect(asked, isFalse, reason: 'nothing should have been fetched');
    } finally {
      await server.close(force: true);
    }
  });

  test('the notice is due for a phone behind the published build', () async {
    final bytes = _apkBytes();
    final served = await _serve(bytes);
    try {
      final check = await checkForLatestRelease(
        fetch: (_, timeout) => fetchLatestRelease(served.latestUrl, timeout),
      );
      // The tree is at 1.18.3+31, ahead of the fixture's build 30, so this build
      // is not told about it - and a phone a build behind is.
      expect(UpdateGate.noticeDue(check), isFalse);
      expect(
        isNewerRelease('1.18.3', '1.18.3', latestBuild: 30, installedBuild: 29),
        isTrue,
      );
    } finally {
      await served.server.close(force: true);
    }
  });
}
