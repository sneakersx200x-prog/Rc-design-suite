#!/usr/bin/env bash
set -euo pipefail

# The independent appearance release must be no worse than the release he is
# holding. Every other branch still compares to the live engine train.
case "${GITHUB_REF:-}" in
  refs/heads/shape-release)
    base=refs/tags/v1.18.3-35
    shipped=19a4db33d5532a235e1e13770e55cedff0a7779c
    if ! git show-ref --verify --quiet "$base"; then
      git fetch --no-tags origin "$base:$base"
    fi
    if [[ "$(git rev-parse --verify "$base^{commit}")" != "$shipped" ]]; then
      printf 'Appearance regression baseline %s does not point to shipped commit %s.\n' "$base" "$shipped" >&2
      exit 1
    fi
    ;;
  *)
    base=origin/train
    ;;
esac

exec python3 "${BASH_SOURCE[0]%/*}/tree_regression.py" --ref "$base"
