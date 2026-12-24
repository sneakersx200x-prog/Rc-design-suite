#!/usr/bin/env bash
# The gate before a push, in the order the CI runs it.
#
# Written after four pushes went red on a step that ran before the one being
# watched: `dart analyze` was clean locally and the branch was still red,
# because the Analyze workflow formats, checks the string table, checks the
# citations and regenerates two committed files before it ever compiles.
#
#   tool/preflight.sh          # the same steps CI runs, in the same order
#   tool/preflight.sh --deep   # and a full git fsck that reads every object
#
# --deep is for after anything that was interrupted, and for a weekly run. It
# is not for every push: it reads every object in the repository and takes
# about half a minute here, which is fine once and wasteful on each push.
#
# Why the deep check exists at all: `git fsck --connectivity-only` walks the
# graph and confirms that everything referenced exists, so a half-written object
# that is present and referenced passes it while holding garbage. A disk that
# fills truncates whatever was being written at that moment, not one object.
# docs/repo-incidents.md records the night that found one.
set -u
cd "$(dirname "$0")/.." || exit 1

fail=0
step() {
  printf '\n== %s\n' "$1"
  shift
  "$@" || { echo "FAILED: $*"; fail=1; }
}

step 'format' dart format --output=none --set-exit-if-changed .
step 'citations' python3 tool/citecheck.py
step 'citation checker selftest' python3 tool/citecheck.py --selftest

printf '\n== the generated pending list matches the committed one\n'
python3 tool/gen_pending_clauses.py || fail=1
git diff --exit-code -- lib/pending_clauses.dart || {
  echo 'lib/pending_clauses.dart is stale: run python3 tool/gen_pending_clauses.py and commit it'
  fail=1
}

printf '\n== the printed version matches the pubspec\n'
python3 tool/gen_app_version.py || fail=1
git diff --exit-code -- lib/app_version.dart || {
  echo 'lib/app_version.dart is stale: run python3 tool/gen_app_version.py and commit it'
  fail=1
}

step 'analyze' flutter analyze --no-fatal-infos

if [ "${1:-}" = '--deep' ]; then
  printf '\n== a full git fsck, reading every object\n'
  ( cd .. && git fsck ) || fail=1
fi

printf '\n'
if [ "$fail" -ne 0 ]; then
  echo 'preflight: something above failed; the CI will fail on the same step'
  exit 1
fi
echo 'preflight: every step the CI runs passed'
