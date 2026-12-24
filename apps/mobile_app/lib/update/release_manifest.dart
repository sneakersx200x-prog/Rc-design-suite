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
    this.build,
  });

  /// The version without the tag's leading "v" and without its build:
  /// "v1.13.0+14" gives "1.13.0".
  final String version;

  /// The build number the tag carries after "+", or null when it carries
  /// none. The app compares it when the versions are equal: a release is a
  /// build as well as a version, and a phone that is one build behind is a
  /// phone that has to hear about it.
  final int? build;

  /// The release as one string, build included: "1.13.0+14", or "1.13.0"
  /// when the tag carried no build. This is what the log line records and what
  /// a dismissal remembers, so closing one build's notice does not silence the
  /// next build's.
  String get stamp => build == null ? version : '$version+$build';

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
    // The tag is the release's own name for itself, and it is what the check has
    // always read. A tag with no number in it - v1.18.0-rc1, a date, a word -
    // would silence the notice for that whole release, and silence is the one
    // failure nobody sees. So the title is read next: "ASTRUCT v1.18.0+22"
    // carries the same two numbers. If neither has a version, the answer is no
    // notice, which is what an unreadable release has always meant.
    final tag = decoded['tag_name'];
    String? source = tag is String && parseVersion(tag) != null ? tag : null;
    if (source == null) {
      final title = decoded['name'];
      final found = title is String ? versionInTitle(title) : null;
      if (found != null && parseVersion(found) != null) source = found;
    }
    if (source == null) return null;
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
      version: tagVersion(source),
      build: parseBuild(source),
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

/// The tag without its leading "v" and without its build: "v1.13.0+14" gives
/// "1.13.0", which is what the screens print and what the version comparison
/// reads.
String tagVersion(String tag) => bareVersion(tag.split('+').first);

/// A version written inside a title, or null when there is none.
///
/// Three parts and an optional build, so "ASTRUCT v1.17.0+22" gives
/// "1.17.0+22" while a date or a year in a title is not mistaken for a
/// version.
final RegExp _versionInTitle = RegExp(r'[vV]?(\d+\.\d+\.\d+(?:\+\d+)?)');

/// The version a title carries: "ASTRUCT v1.17.0+22" gives "1.17.0+22".
String? versionInTitle(String title) {
  final match = _versionInTitle.firstMatch(title);
  return match?.group(1);
}

/// The build a tag carries after "+", or null when it carries none or the
/// number cannot be read. "v1.13.0+14" gives 14, "v1.13.0" gives null.
int? parseBuild(String text) {
  final plus = text.indexOf('+');
  if (plus < 0) return null;
  final rest = text.substring(plus + 1).trim();
  if (rest.isEmpty) return null;
  final n = int.tryParse(rest);
  if (n == null || n < 0) return null;
  return n;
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
///
/// The version decides first, as it always has. When the versions are equal
/// the build number decides, because two builds can be published under one
/// version and a phone on the earlier one is a phone that has to be told. A
/// tag that carries no build is build 0, so it can never claim to be ahead of
/// a phone that has one; and a phone that cannot say its own build falls back
/// to the version alone rather than going quiet for ever.
bool isNewerRelease(
  String latest,
  String installed, {
  int? latestBuild,
  int? installedBuild,
}) {
  if (parseVersion(latest) == null || parseVersion(installed) == null) {
    return false;
  }
  final byVersion = compareVersions(latest, installed);
  if (byVersion != 0) return byVersion > 0;
  if (installedBuild == null) return false;
  return (latestBuild ?? 0) > installedBuild;
}
