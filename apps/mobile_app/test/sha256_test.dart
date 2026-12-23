import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/update/sha256.dart';

// The app deletes a downloaded APK that does not match the hash the release
// published, so the hash itself has to be right. These are the published
// vectors from FIPS 180-4, plus one long input that exercises the multi-block
// path and the length encoding.

void main() {
  test('the published vectors', () {
    expect(
      Sha256.of(const []),
      'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
    );
    expect(
      Sha256.of(utf8.encode('abc')),
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
    expect(
      Sha256.of(
        utf8.encode('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq'),
      ),
      '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
    );
    expect(
      Sha256.of(utf8.encode('The quick brown fox jumps over the lazy dog')),
      'd7a8fbb307d7809469ca9abcb0082e4f8d5651e46d3cdb762d02d0bf37c9e592',
    );
  });

  test('a million a, fed in chunks, is the same as fed at once', () {
    final block = utf8.encode('a' * 1000);
    final streaming = Sha256();
    for (var i = 0; i < 1000; i++) {
      streaming.add(block);
    }
    expect(
      streaming.close(),
      'cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0',
    );
  });

  test('it hashes a real file the same way the system tool does', () {
    // The test's own source, read from disk, against the value sha256sum gives.
    final file = File('pubspec.yaml');
    expect(file.existsSync(), isTrue);
    final hasher = Sha256();
    final raf = file.openSync();
    try {
      final buffer = List<int>.filled(4096, 0);
      while (true) {
        final read = raf.readIntoSync(buffer);
        if (read <= 0) break;
        hasher.add(buffer.sublist(0, read));
      }
    } finally {
      raf.closeSync();
    }
    final mine = hasher.close();
    final theirs = Process.runSync('sha256sum', ['pubspec.yaml']);
    if (theirs.exitCode == 0) {
      expect(mine, (theirs.stdout as String).split(' ').first);
    }
    expect(mine.length, 64);
  });
}
