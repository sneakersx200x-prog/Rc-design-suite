// The commit this binary was built from. Written by tool/gen_app_commit.py at
// build time, and 'local' in the tree: a binary that does not know its commit
// says so instead of borrowing one.
//
// It used to come from String.fromEnvironment('BUILD_COMMIT'), passed as a
// --dart-define on the build line. The stamp printed 'local' on a binary the
// workflow had built with the define set, so the value never reached the file:
// a constant in a generated source file has one path in and cannot be dropped
// on the way.
const String kAppCommit = 'local';
