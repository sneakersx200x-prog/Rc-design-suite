#!/usr/bin/env bash
# Read the gate's state on the head that ships, in a clean worktree, and print
# that head in the same breath as the verdict.
#
# Three agents in one night reported "train is red" and were wrong about which
# tree they were standing in: `git checkout origin/train` carries uncommitted
# files across, so the gate reads a branch's ledger against the head's floor and
# calls it a red on train. The gate was green on the head the whole time, and a
# wrong "train is red" is the sentence that stops every build.
#
# Usage, from anywhere:
#   bash tool/gate_state.sh              origin/train
#   bash tool/gate_state.sh <sha>        any ref
set -uo pipefail

HERE=$(cd "$(dirname "$0")/.." && pwd)
REPO=$(git -C "$HERE" rev-parse --show-toplevel)
REF=${1:-origin/train}

if ! git -C "$REPO" rev-parse --verify --quiet "$REF" >/dev/null; then
  echo "no $REF in this clone: run git fetch origin train"
  exit 2
fi
SHA=$(git -C "$REPO" rev-parse --short "$REF")

DIR=$(mktemp -d)
cleanup() { git -C "$REPO" worktree remove --force "$DIR" >/dev/null 2>&1; }
trap cleanup EXIT

if ! git -C "$REPO" worktree add -q --detach "$DIR" "$REF" 2>/dev/null; then
  echo "could not make a clean worktree at $REF"
  exit 2
fi

cd "$DIR/apps/mobile_app" || exit 2
echo "gate state on $REF ($SHA), clean worktree"
failed=0
for step in \
  "python3 tool/capability_gate.py" \
  "python3 tool/capability_gate.py --selftest" \
  "python3 tool/tree_regression.py" \
  "python3 tool/test_state.py"
do
  echo "== $step"
  if ! $step; then
    failed=1
  fi
done

if [ "$failed" -eq 0 ]; then
  echo "gate state on $REF ($SHA): green"
else
  echo "gate state on $REF ($SHA): RED"
fi
exit "$failed"
