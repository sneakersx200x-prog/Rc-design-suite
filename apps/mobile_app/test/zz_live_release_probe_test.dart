@Tags(['live'])
// Tagged 'live' because it opens a real socket to the release endpoint: it
// measures the runner's network, not this commit. The gate excludes the tag;
// run it on demand with: flutter test --tags live
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/update/release_check.dart';
import 'package:astruct/update/release_source.dart';

// The app's own socket against the live endpoint: the one question a machine
// can ask here without pinning an answer.
//
// This file used to carry a second test that read a captured /releases/latest
// body from a file in the working directory. Nothing in the repository or in
// CI ever wrote that file, so the test could only pass on the machine where it
// was written; it also asserted build 22, which is wrong the day a build is
// published. It was a probe of a moment, not a check of the code, and it is
// gone rather than skipped. What is left asks the endpoint itself.

void main() {
  test('the app own socket against the live endpoint', () async {
    final check = await checkForLatestRelease();
    // ignore: avoid_print
    print(
      'SOCKET ok=${check.isOk} failure=${check.failure} '
      'version=${check.release?.version} build=${check.release?.build}',
    );
    // No network and no answer are facts about this machine, not about the
    // commit: report them as skipped so a laptop in a tunnel and a runner
    // behind a rate limit do not read as a broken build. Every other failure
    // (notfound, server, malformed) is the endpoint answering wrongly, and
    // that stays a failure.
    if (check.failure == CheckFailure.noNetwork ||
        check.failure == CheckFailure.timeout) {
      markTestSkipped(
        'this machine could not reach the endpoint (${check.failure})',
      );
      return;
    }
    expect(check.isOk, isTrue, reason: 'socket: ${check.failure}');
  });
}
