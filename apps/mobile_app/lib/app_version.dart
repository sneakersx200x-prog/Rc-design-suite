// The build he is running, in one place. He reads it on the home screen, and a
// defect report can name the build it came from instead of "the latest one".
// app_version_test.dart fails if this and pubspec.yaml ever disagree.
const String kAppVersion = '1.15.1';
const int kAppBuild = 17;

/// The commit this binary was built from, passed in by the build script. He
/// could not tell which file was on his phone and there was no way to ask him
/// again, so the binary now says it itself: the version, the build number and
/// the first characters of the commit, on the home and the settings screens.
const String kAppCommit = String.fromEnvironment(
  'BUILD_COMMIT',
  defaultValue: 'local',
);

/// "v1.13.0 · 14", what fits in the home header without an ellipsis. The full
/// stamp, with the commit, stays on the settings screen.
String get buildStampShort => 'v$kAppVersion · $kAppBuild';

/// "v1.11.1 (build 9) · 545c04a", the one line that identifies a binary.
String get buildStamp {
  final c = kAppCommit.length > 7 ? kAppCommit.substring(0, 7) : kAppCommit;
  return 'v$kAppVersion (build $kAppBuild) · $c';
}
