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

ReleaseInfo _release(String version) => ReleaseInfo(
  version: version,
  downloadUrl: 'https://example.test/monsha.apk',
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
}
