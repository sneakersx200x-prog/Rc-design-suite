import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/update/apk_download_io.dart';
import 'package:astruct/update/download_report.dart';
import 'package:astruct/update/sha256.dart';

// The download path itself, against a server this test runs. Two properties
// matter and they are the two the notice depends on: a file that matches the
// published hash becomes installable, and a file that does not is deleted and
// reported rather than handed to the installer.

/// A body big enough to arrive in several chunks, with a known hash.
List<int> _payload() =>
    List<int>.generate(200 * 1024, (i) => (i * 7 + 13) % 256);

Future<HttpServer> _serve(List<int> bytes, {int status = 200}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    request.response.statusCode = status;
    request.response.headers.contentType = ContentType.binary;
    request.response.contentLength = bytes.length;
    request.response.add(bytes);
    await request.response.close();
  });
  return server;
}

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('apk-download-test');
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  test(
    'a file that matches the published hash is kept and is installable',
    () async {
      final bytes = _payload();
      final expected = Sha256.of(bytes);
      final server = await _serve(bytes);
      var lastReceived = 0;
      var lastTotal = 0;
      try {
        final result = await downloadApk(
          'http://127.0.0.1:${server.port}/astruct.apk',
          expectedSha256: expected,
          intoPath: tmp.path,
          onProgress: (received, total) {
            lastReceived = received;
            lastTotal = total;
          },
        );
        expect(result.ok, isTrue, reason: '${result.failure} ${result.detail}');
        expect(File(result.path).existsSync(), isTrue);
        expect(await File(result.path).length(), bytes.length);
        expect(Sha256.of(await File(result.path).readAsBytes()), expected);
        expect(lastReceived, bytes.length);
        expect(lastTotal, bytes.length);
        // Nothing half-written is left beside it.
        expect(
          File('${tmp.path}/astruct-update.apk.part').existsSync(),
          isFalse,
        );
      } finally {
        await server.close(force: true);
      }
    },
  );

  test('one changed byte is refused, kept as evidence, and nothing '
      'installable is left', () async {
    final bytes = _payload();
    final expected = Sha256.of(bytes);
    // The server sends a file whose last byte is different: the classic case of
    // a truncated or rewritten download.
    final tampered = List<int>.of(bytes);
    tampered[tampered.length - 1] = (tampered.last + 1) % 256;
    final server = await _serve(tampered);
    try {
      final result = await downloadApk(
        'http://127.0.0.1:${server.port}/astruct.apk',
        expectedSha256: expected,
        intoPath: tmp.path,
        onProgress: (_, _) {},
      );
      expect(result.ok, isFalse);
      expect(result.failure, DownloadFailure.corrupt);
      expect(result.detail, startsWith('sha256 '));
      // The whole point: no installable file survives. The bytes are kept under
      // a name nothing installs and nothing offers, because he asked to be told
      // what happened rather than to have it swept before he could look.
      expect(File('${tmp.path}/astruct-update.apk').existsSync(), isFalse);
      expect(File('${tmp.path}/astruct-update.apk.part').existsSync(), isFalse);
      expect(
        File('${tmp.path}/astruct-update.apk.bad').existsSync(),
        isTrue,
        reason: 'the refused file is kept as evidence',
      );
    } finally {
      await server.close(force: true);
    }
  });

  test(
    'a release with no usable hash is refused before anything is fetched',
    () async {
      final bytes = _payload();
      final server = await _serve(bytes);
      var asked = false;
      try {
        final result = await downloadApk(
          'http://127.0.0.1:${server.port}/astruct.apk',
          intoPath: tmp.path,
          onProgress: (_, _) => asked = true,
        );
        expect(result.ok, isFalse);
        expect(result.failure, DownloadFailure.unverified);
        expect(asked, isFalse, reason: 'no bytes should be fetched at all');
        expect(tmp.listSync(), isEmpty);
      } finally {
        await server.close(force: true);
      }
    },
  );

  test(
    'a file from an earlier attempt is reused when it still matches',
    () async {
      final bytes = _payload();
      final expected = Sha256.of(bytes);
      final server = await _serve(bytes);
      try {
        final first = await downloadApk(
          'http://127.0.0.1:${server.port}/astruct.apk',
          expectedSha256: expected,
          intoPath: tmp.path,
          onProgress: (_, _) {},
        );
        expect(first.ok, isTrue);
        expect(
          await verifiedApk(expected, intoPath: tmp.path),
          first.path,
          reason: 'a good file is not downloaded again',
        );
        // A different hash means what is on disk is not the published file: it
        // is deleted rather than offered.
        expect(await verifiedApk('b' * 64, intoPath: tmp.path), isNull);
        expect(tmp.listSync(), isEmpty);
      } finally {
        await server.close(force: true);
      }
    },
  );

  test('a connection that dies in the middle is a failure, not a file', () async {
    // What a dropped connection looks like: the headers promise the whole file
    // and the socket closes halfway through it. This is the case he asked
    // about, so it is a test and not a sentence in a document.
    final bytes = _payload();
    final expected = Sha256.of(bytes);
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((socket) {
      socket.listen((_) {}, onDone: () {});
      socket.write(
        'HTTP/1.1 200 OK\r\n'
        'Content-Type: application/octet-stream\r\n'
        'Content-Length: ${bytes.length}\r\n\r\n',
      );
      socket.add(bytes.sublist(0, bytes.length ~/ 2));
      socket.flush().then((_) => socket.close());
    });
    try {
      final result = await downloadApk(
        'http://127.0.0.1:${server.port}/astruct.apk',
        expectedSha256: expected,
        expectedSize: bytes.length,
        intoPath: tmp.path,
        onProgress: (_, _) {},
      );
      expect(result.ok, isFalse);
      expect(
        result.failure,
        anyOf(
          DownloadFailure.server,
          DownloadFailure.size,
          DownloadFailure.noNetwork,
        ),
      );
      // Nothing that can be installed, whatever the reason.
      expect(File('${tmp.path}/astruct-update.apk').existsSync(), isFalse);
      expect(File('${tmp.path}/astruct-update.apk.part').existsSync(), isFalse);
    } finally {
      await server.close();
    }
  });

  test('a connection that goes silent mid-file gives up instead of hanging', () async {
    // The half-open socket: headers arrive, one chunk arrives, and then nothing
    // for ever. Before the stream had a timeout this future never completed, the
    // sink and the client were never closed, and a retry started a second writer
    // on the same .part file.
    final bytes = _payload();
    final expected = Sha256.of(bytes);
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((socket) {
      socket.listen((_) {}, onDone: () {});
      socket.write(
        'HTTP/1.1 200 OK\r\n'
        'Content-Type: application/octet-stream\r\n'
        'Content-Length: ${bytes.length}\r\n\r\n',
      );
      socket.add(bytes.sublist(0, 4096));
      socket.flush();
      // The socket stays open and silent: no more bytes, no close.
    });
    try {
      final watch = Stopwatch()..start();
      final result = await downloadApk(
        'http://127.0.0.1:${server.port}/astruct.apk',
        expectedSha256: expected,
        expectedSize: bytes.length,
        intoPath: tmp.path,
        bodyStall: const Duration(seconds: 1),
        onProgress: (_, _) {},
      );
      watch.stop();
      expect(result.ok, isFalse);
      expect(result.failure, DownloadFailure.noNetwork);
      expect(
        watch.elapsed,
        lessThan(const Duration(seconds: 20)),
        reason: 'the download has to give up on its own',
      );
      // Nothing installable, and no half-written file left behind.
      expect(File('${tmp.path}/astruct-update.apk').existsSync(), isFalse);
      expect(File('${tmp.path}/astruct-update.apk.part').existsSync(), isFalse);
    } finally {
      await server.close();
    }
  });

  test('a missing file is reported as missing, not as a corrupt one', () async {
    final server = await _serve(const <int>[], status: 404);
    try {
      final result = await downloadApk(
        'http://127.0.0.1:${server.port}/astruct.apk',
        expectedSha256: 'a' * 64,
        intoPath: tmp.path,
        onProgress: (_, _) {},
      );
      expect(result.failure, DownloadFailure.notFound);
      expect(tmp.listSync(), isEmpty);
    } finally {
      await server.close(force: true);
    }
  });
}
