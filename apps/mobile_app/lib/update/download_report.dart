// What a download attempt came to, in the words the dialog has to say out loud.
//
// The point of naming the failure is that "it did not work" is not something he
// can act on: no signal is his to fix by moving, a full disk is his to fix by
// clearing something, and a 404 is ours to fix by publishing the asset. They
// read differently on the screen and they lead to different next steps.

/// Why an update download did not finish.
enum DownloadFailure {
  /// It finished.
  none,

  /// The phone has no usable connection, or the host could not be reached.
  noNetwork,

  /// The release exists but its APK is not there any more.
  notFound,

  /// The server answered, and not with the file.
  server,

  /// There was nowhere to put the file: the phone's storage is full.
  disk,

  /// The file could not be written, and not because the storage is full. This
  /// is the case that used to be reported as [disk]: a permission, a path that
  /// does not exist, a file held open by something else. Telling the engineer
  /// his phone is full when it is not sends him looking in the wrong place.
  write,

  /// The file arrived and is not the file that was published: the hash did not
  /// match. It is deleted and never offered.
  corrupt,

  /// The file arrived and its length is not the length the release published
  /// beside it. A download that stopped early, or a server that answered with
  /// something else, is caught here as well as in the hash: the file is deleted
  /// and never offered.
  size,

  /// The release published no usable hash, so there was nothing to check the
  /// file against. Nothing is downloaded and nothing is installed: a file that
  /// cannot be verified is never offered to the installer.
  unverified,

  /// This build has no downloader at all, which is the browser build.
  unsupported,
}

/// A finished or failed download.
class DownloadResult {
  const DownloadResult.done(this.path)
    : failure = DownloadFailure.none,
      detail = '';

  const DownloadResult.failed(this.failure, [this.detail = '']) : path = '';

  /// Where the APK landed, empty when it did not.
  final String path;

  final DownloadFailure failure;

  /// The exception's own words, for the line under the sentence.
  final String detail;

  bool get ok => failure == DownloadFailure.none;
}
