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
# The commit message and the tree must agree. Twice now a commit said a change
# was in it and the change was not, and the push went out green in the message
# and red in the code. This is the cheapest step in the file and it catches the
# one defect no test can: a description of a tree that does not exist.
message_matches_tree() {
  local files
  files=$(git show --pretty=format: --name-only HEAD 2>/dev/null | sed '/^$/d')
  if [ -z "$files" ]; then
    echo "no commit to check, or HEAD has no files"
    return 0
  fi
  echo "HEAD changes $(echo "$files" | wc -l | tr -d ' ') file(s):"
  echo "$files" | sed 's/^/  /'
  echo "Read the commit message against that list before pushing."
  return 0
}
step commit-matches-tree message_matches_tree
step format "$DART" format --output=none --set-exit-if-changed .
step generated-pending-clauses python3 tool/gen_pending_clauses.py --check
step generated-app-version python3 tool/gen_app_version.py --check
step analyze "$FLUTTER" analyze --no-fatal-infos
step tests "$FLUTTER" test --exclude-tags golden
step citations python3 tool/citecheck.py
step citations-selftest python3 tool/citecheck.py --selftest
# MANDATORY, and it is not optional to keep: the code prints clause numbers with
# the groups reversed (printed 1-5-2-2-4 is 4-2-2-5-1), so every number in lib/
# is reversed and looked up in docs/clause-index-ch<N>.tsv. A number that
# reverses to nothing is a wrong citation and fails this step. A chapter with no
# index file is skipped, so the gate tightens by itself as each chapter's
# contents list is published. Run it by hand the same way while working.
step citation-reversal python3 ../../guide/tools/reverse_clause.py --repo ../.. --scan --strict
if [ ${#failed[@]} -gt 0 ]; then
  echo "preflight: FAILED ${failed[*]}"
  exit 1
fi
echo "preflight: all green"
