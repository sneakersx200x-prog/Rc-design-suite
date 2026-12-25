import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_version.dart';

// The stamp is the only thing that says which file is on a phone. It printed
// 'local' on a build the workflow had stamped, because the commit came in as a
// --dart-define and never reached the constant. tool/gen_app_commit.py writes
// it into lib/app_commit.dart now, and CI runs the generator and then
// `--check` before the build.
void main() {
  test('the binary knows which commit it was built from', () {
    expect(kAppCommit, isNotEmpty);
    expect(buildStamp, contains(kAppCommit));
    expect(installedStamp, contains('$kAppBuild'));
  });
}
