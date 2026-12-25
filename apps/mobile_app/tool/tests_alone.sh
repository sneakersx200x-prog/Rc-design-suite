#!/usr/bin/env bash
# A test that passes in the suite and fails on its own is a test leaning on
# another one's state.
#
# It happened on 24 Dec: one test was green in the full run and red when run
# alone, because a test before it in the same file had left a singleton set. The
# suite says "green" and the file, on its own, says nothing works.
#
# `flutter test` runs one file per process, so this cannot see across files: it
# runs each changed file on its own, which is where the leak was. The full sweep
# is `--all`, and it is slow - 530 files, one process each - so it belongs in a
# nightly run, not in front of every push.
#
# Usage, from apps/mobile_app:
#   bash tool/tests_alone.sh                 the test files this branch changed
#   bash tool/tests_alone.sh test/a_test.dart ...   the files named
#   bash tool/tests_alone.sh --all           every file (slow)
#   BASE=origin/main bash tool/tests_alone.sh       another base
set -uo pipefail
cd "$(dirname "$0")/.."
FLUTTER=${FLUTTER:-flutter}
BASE=${BASE:-origin/train}

files=()
mode=changed
for arg in "$@"; do
  case "$arg" in
    --all) mode=all ;;
    *) files+=("$arg") ;;
  esac
done

if [ "$mode" = all ]; then
  while IFS= read -r f; do files+=("$f"); done < <(ls test/*_test.dart 2>/dev/null)
elif [ ${#files[@]} -eq 0 ]; then
  # What this branch changed: against the base when it is here, and against the
  # last commit when it is not, so a machine with no remote still checks
  # something rather than nothing.
  if git rev-parse --verify --quiet "$BASE" >/dev/null; then
    range="$BASE...HEAD"
  elif git rev-parse --verify --quiet HEAD~1 >/dev/null; then
    echo "tests-alone: $BASE is not in this clone; checking the last commit only"
    range="HEAD~1..HEAD"
  else
    echo "tests-alone: no base and no parent commit; checking the working tree only"
    range="HEAD"
  fi
  while IFS= read -r f; do
    [ -f "$f" ] && files+=("$f")
  done < <(git diff --name-only --relative "$range" -- 'test/*_test.dart' 2>/dev/null)
  while IFS= read -r f; do
    [ -f "$f" ] && files+=("$f")
  done < <(git diff --name-only --relative -- 'test/*_test.dart' 2>/dev/null)
fi

# One file named twice is one run.
if [ ${#files[@]} -gt 0 ]; then
  mapfile -t files < <(printf '%s\n' "${files[@]}" | sort -u)
fi

if [ ${#files[@]} -eq 0 ]; then
  echo "tests-alone: no test file changed, nothing to run on its own"
  exit 0
fi

echo "tests-alone: ${#files[@]} file(s), each in its own process"
failed=()
for f in "${files[@]}"; do
  echo "== $f"
  if ! "$FLUTTER" test "$f" --exclude-tags "golden,live" --reporter compact; then
    failed+=("$f")
  fi
done

if [ ${#failed[@]} -gt 0 ]; then
  echo "tests-alone: FAILED ${failed[*]}"
  echo "  A file that is green in the suite and red here is a test that depends"
  echo "  on another test's state. Find what it leaves behind, do not skip it."
  exit 1
fi
echo "tests-alone: all green"
