// What the newest published release is, read from the app's own releases.
//
// The APK he installs is published as a release on the app's repository, so
// publishing a release is the whole update: the app asks for the newest one at
// launch, and nothing else has to be edited and no new build has to go out for
// the app to learn about it. Everything here is parsing and comparison, so it
// is tested without a network and without a phone.

import 'dart:convert';

/// A published release, as much of it as the app acts on.
class ReleaseInfo {
  const ReleaseInfo({
    required this.version,
    required this.downloadUrl,
    this.sha256 = '',
    this.notes = '',
    this.pageUrl = '',
  });

  /// The version without the tag's leading "v": "1.13.0".
  final String version;

  /// The APK itself, as the release publishes it.
  final String downloadUrl;

  /// The published SHA-256 of the APK, lower-case hex, empty when the release
  /// does not publish one. A file that does not match it is never installed.
  final String sha256;

  /// True when the release published a hash the app can actually check a
  /// download against. A missing or malformed one means nothing can be
  /// verified, and nothing unverified is installed.
  bool get hasVerifiableDigest => RegExp(r'^[0-9a-f]{64}$').hasMatch(sha256);

  /// What the release says changed. Empty when it says nothing.
  final String notes;

  /// The release page, for a reader who wants to see the notes.
  final String pageUrl;

  /// Reads the JSON of GitHub's latest-release response.
  ///
  /// Null for anything the app cannot act on: a body that is not an object, a
  /// tag with no version in it, or a release with no APK attached. A null is
  /// never shown to him; it is the app carrying on exactly as it did.
  static ReleaseInfo? fromLatestReleaseJson(String body) {
    Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      return null;
    }
    if (decoded is! Map) return null;
    final tag = decoded['tag_name'];
    if (tag is! String || parseVersion(tag) == null) return null;
    final assets = decoded['assets'];
    if (assets is! List) return null;
    String? apk;
    var digest = '';
    for (final asset in assets) {
      if (asset is! Map) continue;
      final name = asset['name'];
      final url = asset['browser_download_url'];
      if (name is! String || url is! String) continue;
      if (!name.toLowerCase().endsWith('.apk')) continue;
      if (!url.startsWith('https://')) continue;
      apk = url;
      // GitHub publishes "sha256:<hex>" beside every asset it stores. It is
      // what makes a downloaded file checkable before it is installed.
      final published = asset['digest'];
      if (published is String && published.startsWith('sha256:')) {
        digest = published.substring('sha256:'.length).toLowerCase();
      }
      break;
    }
    if (apk == null) return null;
    final notes = decoded['body'];
    final page = decoded['html_url'];
    return ReleaseInfo(
      version: bareVersion(tag),
      downloadUrl: apk,
      sha256: digest,
      notes: notes is String ? notes : '',
      pageUrl: page is String ? page : '',
    );
  }
}

/// The numeric parts of a version: "v1.12.3", "1.12.3" and "1.12.3+13" all
/// give [1, 12, 3]. Null when there is no number in it.
List<int>? parseVersion(String text) {
  var s = text.trim();
  if (s.startsWith('v') || s.startsWith('V')) s = s.substring(1);
  final plus = s.indexOf('+');
  if (plus >= 0) s = s.substring(0, plus);
  if (s.isEmpty) return null;
  final parts = <int>[];
  for (final piece in s.split('.')) {
    final n = int.tryParse(piece);
    if (n == null || n < 0) return null;
    parts.add(n);
  }
  return parts;
}

/// The version as it is written on screen: "v1.12.3" gives "1.12.3".
String bareVersion(String text) {
  final s = text.trim();
  if (s.startsWith('v') || s.startsWith('V')) return s.substring(1);
  return s;
}

/// Positive when [a] is a newer release than [b], zero when they are the same
/// release, negative when [a] is older.
///
/// Compared as numbers and not as text: 1.12.10 is newer than 1.12.9, which a
/// string comparison gets backwards. A missing part counts as zero, so 1.13 and
/// 1.13.0 are the same release. Two strings with no version in them compare
/// equal, so nothing is ever gated on a number the app could not read.
int compareVersions(String a, String b) {
  final pa = parseVersion(a);
  final pb = parseVersion(b);
  if (pa == null || pb == null) return 0;
  final length = pa.length > pb.length ? pa.length : pb.length;
  for (var i = 0; i < length; i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x > y ? 1 : -1;
  }
  return 0;
}

/// True when [latest] is a release the installed build does not have.
bool isNewerRelease(String latest, String installed) =>
    compareVersions(latest, installed) > 0;
