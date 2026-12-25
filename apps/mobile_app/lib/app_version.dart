// The build he is running, in one place. He reads it on the home screen, and a
// defect report can name the build it came from instead of "the latest one".
// Generated from pubspec.yaml by tool/gen_app_version.py, and checked by
// app_version_test.dart and by CI: one version is set, in the pubspec.
const String kAppVersion = '1.18.3';
const int kAppBuild = 32;

/// The commit this binary was built from, passed in by the build script. He
/// could not tell which file was on his phone and there was no way to ask him
/// again, so the binary now says it itself: the version, the build number and
/// the first characters of the commit, on the home and the settings screens.
const String kAppCommit = String.fromEnvironment(
  'BUILD_COMMIT',
  defaultValue: 'local',
);

/// The stamp a golden prints. The release number changes every release, so a
/// picture that carries it has to be re-cut every release and nobody looks at
/// the difference. The golden tests set a fixed one here; the app never does,
/// and zz_release_render stays the one guard on the real number.
String? _stampOverride;

/// Freeze the stamp for a render, or clear it with null. Tests only.
void setBuildStampForTest(String? stamp) => _stampOverride = stamp;

/// "v1.13.0 · 14", what fits in the home header without an ellipsis. The full
/// stamp, with the commit, stays on the settings screen.
String get buildStampShort => _stampOverride ?? 'v$kAppVersion · $kAppBuild';

/// "v1.15.2 (build 18)": the version and the build, and nothing else. This is
/// the one expression the settings footer and the update line both print, so
/// the two cannot disagree about which build he is running.
String get installedStamp => 'v$kAppVersion (build $kAppBuild)';

/// "v1.11.1 (build 9) · 545c04a", the one line that identifies a binary.
String get buildStamp {
  if (_stampOverride != null) return _stampOverride!;
  final c = kAppCommit.length > 7 ? kAppCommit.substring(0, 7) : kAppCommit;
  return '$installedStamp · $c';
}
