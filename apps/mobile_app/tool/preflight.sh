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
# A file a tool generates, compared with what the tool writes now. The copy is
# saved and put back, so a stale file is reported and left as the reader had it:
# a gate that edits the tree it is judging is a gate whose next answer is about
# a tree nobody committed.
generated_matches() {
  local path="$1"
  shift
  local tmp
  tmp=$(mktemp)
  cp "$path" "$tmp"
  if ! "$@"; then
    cp "$tmp" "$path"
    rm -f "$tmp"
    return 1
  fi
  if cmp -s "$tmp" "$path"; then
    rm -f "$tmp"
    return 0
  fi
  cp "$tmp" "$path"
  rm -f "$tmp"
  echo "$path is stale: run $* and commit the result"
  return 1
}

step commit-matches-tree message_matches_tree
# A committed conflict marker is a data file that is two files stapled together.
# The clause indexes parse anyway (markers carry no tab), so nothing downstream
# complains - the index just quietly holds every disputed row twice.
step conflicts python3 tool/conflict_guard.py
step format "$DART" format --output=none --set-exit-if-changed .
step generated-pending-clauses python3 tool/gen_pending_clauses.py --check
step generated-read-clauses python3 tool/gen_read_clauses.py --check
step generated-app-version python3 tool/gen_app_version.py --check
# The code each file cites, generated from tool/citation-codes.txt. A screen
# that prints a code it guessed is how an ECP 201 project came to be labelled
# 203 on the home card. CI compares this; preflight did not, so the capability
# was on the register with no proof on the tree that ships.
step generated-citation-codes generated_matches lib/citation_codes.dart python3 tool/gen_citation_codes.py
# The assistant prints each clause with whether it was read on the page or only
# taken from an index, and that answer is a copy of tool/citations.txt. A copy
# that drifts is an app telling the engineer a clause was read when nobody read
# it, which is the one thing the assistant must not do.
step generated-citation-status python3 tool/gen_citation_status.py --check
# A reason's sentence is a template the screens pass to trf(), which the l10n
# key test cannot see: a missing key printed English under an Arabic heading,
# which is what he reported on the site layout. The script fails when a sentence
# has no Arabic, so running it is the proof.
step layout-reason-keys python3 tool/layout_reason_keys.py lib/layout_engine.dart LayoutReason LayoutWarning
step analyze "$FLUTTER" analyze --no-fatal-infos
# 'live' is the socket test: it measures this machine's network, not the tree
# being committed. Excluded here and in both workflows, run on demand with
# `flutter test --tags live`.
step tests "$FLUTTER" test --exclude-tags "golden,live"
# The design system's own specimen, and the one golden file that runs here.
# Its subject is fixed - the component set in both themes - so it changes only
# when the design system changes, which is exactly when someone should look at
# it. The screen goldens are not in this gate: they photograph screens that move
# every day, and a suite that has to be re-cut for every change is a suite
# nobody reads.
step design-system-golden "$FLUTTER" test --tags golden test/design_system_golden_test.dart
# A test that is green in the suite and red on its own is a test leaning on
# another one's state, and the suite's green says nothing about it. One test did
# exactly that on 24 Dec. Each changed file is run in its own process, which is
# where the leak was and costs a minute; `bash tool/tests_alone.sh --all` is the
# full sweep and belongs in a nightly run, not in front of every push.
step tests-alone bash tool/tests_alone.sh
# A test file that uses one of the four objects that outlive a widget - the
# footing project, the pile-cap project, the store's timer, the opening's played
# flag - has to reset it. A file that leaves one set is a test that passes in
# the suite and fails alone.
step test-state python3 tool/test_state.py
step row-sources python3 tool/row_sources.py --check lib/walls_screen.dart
# The register of everything the app carries, and the proof of each. This is the
# guard for «مش عايز حاجة من اللي عملناها تضيع»: a capability that loses its test,
# or a screen that loses its way in, fails here instead of being noticed later.
step capabilities python3 tool/capability_gate.py
step capabilities-selftest python3 tool/capability_gate.py --selftest
# The reader that finds the numbers, checked against the lines that broke it:
# 1e-9 read as a 1 and a 9 stopped the tree for three hours on ci39, and every
# rule test was green while it did.
step numbers-selftest python3 tool/number_guard.py --selftest
# A merge brought citecheck.py and gen_pending_clauses.py back 87 lines and the
# citation register then reported 61 citations that were not there. The checkers
# are not the app, so no test failed. This compares every file under tool/ with
# origin/train and names the ones that are older.
step tree-regression python3 tool/tree_regression.py
step citations python3 tool/citecheck.py
step citations-selftest python3 tool/citecheck.py --selftest
if [ ${#failed[@]} -gt 0 ]; then
  echo "preflight: FAILED ${failed[*]}"
  exit 1
fi
echo "preflight: all green"
