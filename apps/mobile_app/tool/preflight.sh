#!/usr/bin/env bash
# Everything CI checks, in the order CI checks it, so a push is not the first
# time we learn. Run from apps/mobile_app:  bash tool/preflight.sh
#
# The format check runs first here, unlike CI, because locally the point is to
# stop before the push and it costs two seconds. In CI it runs last so a
# whitespace problem cannot suppress analyze.
set -euo pipefail
cd "$(dirname "$0")/.."
FLUTTER=${FLUTTER:-flutter}
echo "== format"
"$FLUTTER" pub global list >/dev/null 2>&1 || true
dart format --output=none --set-exit-if-changed .
echo "== generated files"
python3 tool/gen_pending_clauses.py --check
python3 tool/gen_app_version.py --check
echo "== citations"
python3 tool/citecheck.py
python3 tool/citecheck.py --selftest
echo "== analyze"
"$FLUTTER" analyze --no-fatal-infos
echo "== tests"
"$FLUTTER" test --exclude-tags golden
echo "preflight: all green"
