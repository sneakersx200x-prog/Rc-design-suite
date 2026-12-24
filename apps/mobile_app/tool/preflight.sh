#!/usr/bin/env bash
# Everything CI checks, in the order CI checks it, so a push is not the first
# time we learn. Run from apps/mobile_app:  bash tool/preflight.sh
#
# The format check runs first here, unlike CI, because locally the point is to
# stop before the push and it costs two seconds. In CI it runs last so a
# whitespace problem cannot suppress analyze.
#
# Every step runs even when an earlier one fails. The first version used
# `set -e`, and the citation check - which is knowingly red while the register
# is being read - sat above the test suite, so preflight stopped at citations
# and the suite was never reached. A gate that stops before the step that
# exercises behaviour certifies a tree it has not tried to run. The suite is
# also above the citations now, so a red register cannot hide a red test.
set -uo pipefail
cd "$(dirname "$0")/.."
FLUTTER=${FLUTTER:-flutter}
# `dart` is not always on PATH - on this box it is only inside the SDK that
# ships beside the flutter script. The old script ran a bare `dart format` and
# died with 127 on line 13, so on any machine without dart on PATH the gate
# stopped at its first step and analyze and the tests never ran at all.
if [ -z "${DART:-}" ]; then
  flutter_path=$(command -v "$FLUTTER" 2>/dev/null || true)
  if [ -n "$flutter_path" ]; then
    DART="$(dirname "$flutter_path")/dart"
  else
    DART=dart
  fi
fi
failed=()
step() {
  local name="$1"
  shift
  echo "== $name"
  if "$@"; then
    return 0
  fi
  echo "!! $name FAILED"
  failed+=("$name")
  return 0
}
step format "$DART" format --output=none --set-exit-if-changed .
step generated-pending-clauses python3 tool/gen_pending_clauses.py --check
step generated-read-clauses python3 tool/gen_read_clauses.py --check
step generated-app-version python3 tool/gen_app_version.py --check
step analyze "$FLUTTER" analyze --no-fatal-infos
step tests "$FLUTTER" test --exclude-tags golden
step citations python3 tool/citecheck.py
step citations-selftest python3 tool/citecheck.py --selftest
if [ ${#failed[@]} -gt 0 ]; then
  echo "preflight: FAILED ${failed[*]}"
  exit 1
fi
echo "preflight: all green"
