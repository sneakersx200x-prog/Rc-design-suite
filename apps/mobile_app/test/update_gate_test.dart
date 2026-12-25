import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_version.dart';
import 'package:astruct/update/release_check.dart';
import 'package:astruct/update/release_manifest.dart';
import 'package:astruct/update/update_gate.dart';

// When the notice appears, and - more important - when it does not.
//
// The app has to say there is a new version. It must not say it about the
// version already on the phone: a notice that is up every time he opens the app
// is a notice he learns to close without reading, and then it is worth nothing
// on the day it matters. The decision is one function, so it can be read here
// without a phone, a network or a release being published.

ReleaseInfo _release(String version, {int? build}) => ReleaseInfo(
  version: version,
  build: build,
  downloadUrl: 'https://example.test/app.apk',
  sha256: List<String>.filled(64, 'a').join(),
  notes: '',
  pageUrl: 'https://example.test/releases/$version',
);

void main() {
  test('the version already on the phone raises no notice', () {
    expect(
      UpdateGate.noticeDue(ReleaseCheck.ok(_release(kAppVersion))),
      isFalse,
    );
  });

  test('an older published version raises no notice either', () {
    expect(UpdateGate.noticeDue(ReleaseCheck.ok(_release('0.0.1'))), isFalse);
  });

  test('a newer version does raise it', () {
    expect(UpdateGate.noticeDue(ReleaseCheck.ok(_release('999.0.0'))), isTrue);
  });

  test('a check that could not answer raises nothing', () {
    for (final reason in <String>[
      CheckFailure.noNetwork,
      CheckFailure.timeout,
      CheckFailure.notFound,
      CheckFailure.server,
      CheckFailure.malformed,
      CheckFailure.unsupported,
    ]) {
      expect(
        UpdateGate.noticeDue(ReleaseCheck.failed(reason)),
        isFalse,
        reason: reason,
      );
    }
  });

  test('a version he already closed the notice on is not raised again', () {
    final newer = ReleaseCheck.ok(_release('999.0.0'));
    expect(UpdateGate.noticeDue(newer), isTrue);
    expect(UpdateGate.noticeDue(newer, dismissed: '999.0.0'), isFalse);
    // A different newer version is a different notice.
    expect(UpdateGate.noticeDue(newer, dismissed: '998.0.0'), isTrue);
  });

  test('a phone a build behind is told, under the same version', () {
    // Tonight's case: he runs kAppVersion at build kAppBuild, and the release
    // is the next build of the same version. Before the build counted, the app
    // told him he was current while he was a build behind.
    final next = ReleaseCheck.ok(_release(kAppVersion, build: kAppBuild + 1));
    expect(UpdateGate.noticeDue(next), isTrue);
    // Closing it silences that build, not the next one.
    expect(
      UpdateGate.noticeDue(next, dismissed: '$kAppVersion+${kAppBuild + 1}'),
      isFalse,
    );
  });

  test('a phone a long way behind is offered the newest release', () {
    // Someone he sent the app to can be many versions back. The comparison is
    // on the numbers, not on how far apart they are: any newer release is
    // offered, and the download is the whole file either way.
    expect(
      isNewerRelease('1.18.3', '1.9.0', latestBuild: 34, installedBuild: 5),
      isTrue,
    );
    // The release offered is the next build of this one, whatever build this
    // tree is at: the comparison is on the numbers, not on a fixed pair.
    expect(
      UpdateGate.noticeDue(
        ReleaseCheck.ok(_release(kAppVersion, build: kAppBuild + 1)),
      ),
      isTrue,
    );
  });

  test('the build he is on raises no notice for its own release', () {
    final same = ReleaseCheck.ok(_release(kAppVersion, build: kAppBuild));
    expect(UpdateGate.noticeDue(same), isFalse);
  });
}
