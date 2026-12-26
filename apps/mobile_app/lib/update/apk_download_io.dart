import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'download_report.dart';
import 'sha256.dart';

/// One name, so the sweep at launch knows which files are ours.
const String kApkName = 'astruct-update.apk';

/// A file that arrived and is not the published one. It is kept, under a name
/// nothing can install and nothing offers: he asked to be told what happened,
/// not to have the evidence swept before he could look at it. The next launch
/// sweeps it.
const String kBadSuffix = '.bad';

/// The digest of a file, computed in its own isolate.
///
/// Twenty-five megabytes of SHA-256 on the main isolate is a stutter in the
/// middle of a download, and nothing this updater does may freeze the screen he
/// is working on. `Isolate.run` hands the file to a second isolate and the UI
/// keeps drawing while it hashes.
Future<String> sha256OfFile(String path) =>
    Isolate.run(() => sha256OfFileSync(path));

/// The same digest, synchronously, for the isolate that runs it. Exposed so the
/// digest can be checked against the published one without a phone.
String sha256OfFileSync(String path) {
  final hasher = Sha256();
  final raf = File(path).openSync();
  try {
    final buffer = Uint8List(64 * 1024);
    while (true) {
      final n = raf.readIntoSync(buffer);
      if (n <= 0) break;
      hasher.add(n == buffer.length ? buffer : buffer.sublist(0, n));
    }
  } finally {
    raf.closeSync();
  }
  return hasher.close();
}

/// The APK is written here and handed to the installer from here. The phone's
/// temporary folder, because it is the one place a phone lets an app write a
/// file it then hands to another app.
/// A full disk and a write that was refused for another reason are two
/// different problems with two different answers, and the phone's storage being
/// full is only the first. ENOSPC is the errno for it.
/// Exposed so the four branches can be tested without a phone.
DownloadFailure fsFailure(FileSystemException e) {
  final code = e.osError?.errorCode;
  final text = '${e.message} ${e.osError?.message ?? ''}'.toLowerCase();
  if (code == 28 || text.contains('no space left') || text.contains('enospc')) {
    return DownloadFailure.disk;
  }
  return DownloadFailure.write;
}

Future<Directory> _downloadDir() async {
  final dir = Directory('${(await getTemporaryDirectory()).path}/update');
  if (!await dir.exists()) await dir.create(recursive: true);
  return dir;
}

/// Downloads [url] into the app's own temporary folder, reporting progress.
///
/// The bytes go to a `.part` file and only become the real name once the whole
/// file has arrived, so a connection that dies halfway leaves nothing that could
/// be handed to the installer as an update.
Future<DownloadResult> downloadApk(
  String url, {
  required void Function(int received, int total) onProgress,
  String expectedSha256 = '',
  int expectedSize = 0,
  String? intoPath,
  Duration bodyStall = const Duration(seconds: 30),
}) async {
  // No usable hash, no download. There is no path in this app that installs a
  // file it could not verify, so the attempt stops before it starts.
  if (!_usableSha256(expectedSha256)) {
    return const DownloadResult.failed(DownloadFailure.unverified);
  }
  final Directory dir;
  try {
    dir = intoPath == null ? await _downloadDir() : Directory(intoPath);
    if (!await dir.exists()) await dir.create(recursive: true);
  } on FileSystemException catch (e) {
    return DownloadResult.failed(fsFailure(e), '$e');
  } catch (e) {
    return DownloadResult.failed(DownloadFailure.write, '$e');
  }
  final target = File('${dir.path}/$kApkName');
  final partial = File('${dir.path}/$kApkName.part');
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  IOSink? sink;
  try {
    final request = await client
        .getUrl(Uri.parse(url))
        .timeout(const Duration(seconds: 20));
    request.headers.set(HttpHeaders.userAgentHeader, 'ASTRUCT-update-check');
    final response = await request.close().timeout(const Duration(seconds: 20));
    if (response.statusCode == HttpStatus.notFound) {
      await response.drain<void>();
      return const DownloadResult.failed(DownloadFailure.notFound);
    }
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      return DownloadResult.failed(
        DownloadFailure.server,
        'HTTP ${response.statusCode}',
      );
    }
    final total = response.contentLength;
    var received = 0;
    sink = partial.openWrite();
    onProgress(0, total);
    // The bytes go to disk as they arrive; nothing is hashed here. The hash
    // runs on the finished file, in its own isolate, so the bar keeps moving and
    // the screen keeps drawing.
    //
    // The stream itself has a timeout, and it is the one that was missing: a
    // connection that goes silent mid-file (a phone that changed network, a
    // socket nobody closed) delivered nothing for ever, so this future never
    // finished, the sink and the client were never closed, and a retry started a
    // second writer on the same `.part` file. Thirty seconds of silence is a
    // dead connection, and it fails as one.
    await for (final chunk in response.timeout(bodyStall)) {
      sink.add(chunk);
      received += chunk.length;
      onProgress(received, total);
    }
    await sink.flush();
    await sink.close();
    sink = null;
    if (total > 0 && received != total) {
      await _keepAsBad(partial);
      return DownloadResult.failed(
        DownloadFailure.server,
        'stopped at $received of $total bytes',
      );
    }
    // The length the release published, before the hash: a file that stopped
    // short is that, and saying so is more use than "the hash did not match".
    // The response's own Content-Length is the server's word; this one is the
    // release's, and they are two different claims.
    if (expectedSize > 0 && received != expectedSize) {
      await _keepAsBad(partial);
      return DownloadResult.failed(
        DownloadFailure.size,
        'got $received of $expectedSize bytes',
      );
    }
    // The hash, on the finished file, off the main isolate.
    final actual = await sha256OfFile(partial.path);
    if (actual != expectedSha256.toLowerCase()) {
      // The bytes are not the published file. They are kept under a name
      // nothing installs and nothing offers, so the failure has evidence.
      await _keepAsBad(partial);
      return DownloadResult.failed(DownloadFailure.corrupt, 'sha256 $actual');
    }
    if (await target.exists()) await target.delete();
    await partial.rename(target.path);
    return DownloadResult.done(target.path);
  } on SocketException catch (e) {
    return DownloadResult.failed(DownloadFailure.noNetwork, e.message);
  } on HandshakeException catch (e) {
    return DownloadResult.failed(DownloadFailure.noNetwork, e.message);
  } on TimeoutException catch (e) {
    return DownloadResult.failed(DownloadFailure.noNetwork, '$e');
  } on FileSystemException catch (e) {
    return DownloadResult.failed(fsFailure(e), e.message);
  } catch (e) {
    return DownloadResult.failed(DownloadFailure.server, '$e');
  } finally {
    try {
      await sink?.close();
    } catch (_) {
      // The file is already gone or the socket died; nothing to add.
    }
    client.close(force: true);
    try {
      // Only a file that was not kept as evidence: a failure that kept the
      // bytes renamed them, so there is nothing here to sweep.
      if (await partial.exists()) await partial.delete();
    } catch (_) {
      // A partial file that will not delete is swept at the next launch.
    }
  }
}

/// Renames a file that failed its check to a name nothing installs.
Future<void> _keepAsBad(File partial) async {
  try {
    if (!await partial.exists()) return;
    final bad = File('${partial.parent.path}/$kApkName$kBadSuffix');
    if (await bad.exists()) await bad.delete();
    await partial.rename(bad.path);
  } catch (_) {
    // If it cannot be renamed it is swept like a partial at the next launch.
  }
}

/// True when [value] is a SHA-256 the app can compare against.
bool _usableSha256(String value) =>
    RegExp(r'^[0-9a-f]{64}$').hasMatch(value.toLowerCase());

/// The APK an earlier attempt downloaded, if it is still the file the release
/// published.
///
/// A file that does not match is deleted here, so a stale one can never be
/// installed and a good one does not cost 25 MB again on a phone that may be on
/// a metered connection.
Future<String?> verifiedApk(
  String expectedSha256, {
  String? intoPath,
  int expectedSize = 0,
}) async {
  if (!_usableSha256(expectedSha256)) return null;
  try {
    final dir = intoPath == null ? await _downloadDir() : Directory(intoPath);
    final file = File('${dir.path}/$kApkName');
    if (!await file.exists()) return null;
    // The length first: it is one number, and a file of the wrong length is
    // not the published one whatever its bytes hash to.
    if (expectedSize > 0 && await file.length() != expectedSize) {
      await file.delete();
      return null;
    }
    // Off the main isolate: this runs at launch, over a file that may be 25 MB,
    // and the app is already drawing by then.
    if (await sha256OfFile(file.path) == expectedSha256.toLowerCase()) {
      return file.path;
    }
    await file.delete();
    return null;
  } catch (_) {
    return null;
  }
}

/// Deletes every APK an earlier attempt left behind, except [keep].
///
/// It runs at launch, not after the install screen: the installer reads the
/// file after the app has handed it over, so deleting it on the way out would
/// pull the file out from under the install.
Future<void> clearDownloadedApks({String? keep}) async {
  try {
    final dir = Directory('${(await getTemporaryDirectory()).path}/update');
    if (!await dir.exists()) return;
    await for (final entity in dir.list()) {
      if (entity is! File) continue;
      // Only what a download writes. The check log lives in the same folder and
      // is not a download.
      if (!entity.path.endsWith('.apk') &&
          !entity.path.endsWith('.part') &&
          !entity.path.endsWith(kBadSuffix)) {
        continue;
      }
      if (keep != null && entity.path == keep) continue;
      try {
        await entity.delete();
      } catch (_) {
        // Locked by another process; it goes at the next launch.
      }
    }
  } catch (_) {
    // No temporary folder this run: nothing to sweep.
  }
}
