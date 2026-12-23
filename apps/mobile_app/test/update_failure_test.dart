import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/update/apk_download_io.dart';
import 'package:astruct/update/download_report.dart';

/// A refused write is not a full phone. Only ENOSPC means the storage is full;
/// every other refusal has a different answer, so it gets a different word.
void main() {
  FileSystemException withErrno(int code, String message) =>
      FileSystemException(
        'Cannot write to file',
        '/data/user/0/app/cache/update/astruct-update.apk',
        OSError(message, code),
      );

  test('ENOSPC is the disk', () {
    expect(
      fsFailure(withErrno(28, 'No space left on device')),
      DownloadFailure.disk,
    );
  });

  test('a message without a code still finds the disk', () {
    expect(
      fsFailure(
        FileSystemException(
          'write',
          '/x',
          const OSError('No space left on device', 0),
        ),
      ),
      DownloadFailure.disk,
    );
  });

  test('EACCES is a write that was refused, not a full disk', () {
    expect(
      fsFailure(withErrno(13, 'Permission denied')),
      DownloadFailure.write,
    );
  });

  test('EPERM is a write that was refused', () {
    expect(
      fsFailure(withErrno(1, 'Operation not permitted')),
      DownloadFailure.write,
    );
  });

  test('a path that is not there is a write that failed', () {
    expect(
      fsFailure(withErrno(2, 'No such file or directory')),
      DownloadFailure.write,
    );
  });

  test('a read-only file system is not a full disk', () {
    expect(
      fsFailure(withErrno(30, 'Read-only file system')),
      DownloadFailure.write,
    );
  });
}
