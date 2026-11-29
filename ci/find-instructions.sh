#!/usr/bin/env bash
# Writes the instruction files to process and the base commit to $GITHUB_OUTPUT.
# Env: EVENT, BEFORE, AFTER, MANUAL
set -euo pipefail

valid='^instructions/[A-Za-z0-9][A-Za-z0-9._-]*\.md$'

if [ "$EVENT" = "workflow_dispatch" ]; then
  candidates="$MANUAL"
else
  # A first push or a force push may leave BEFORE unusable.
  if ! git cat-file -e "${BEFORE}^{commit}" 2>/dev/null; then
    BEFORE=$(git rev-parse -q --verify "${AFTER}^" || git hash-object -t tree /dev/null)
  fi
  candidates=$(git diff --name-only --no-renames --diff-filter=AM "$BEFORE" "$AFTER" -- instructions/)
fi

files=""
while IFS= read -r f; do
  [ -n "$f" ] || continue
  [ "$f" != "instructions/README.md" ] || continue
  if [[ ! "$f" =~ $valid ]]; then
    echo "::warning::Skipping unsupported instruction file name: $f"
    continue
  fi
  if [ ! -f "$f" ] || [ -L "$f" ]; then
    echo "::warning::Skipping missing or non-regular file: $f"
    continue
  fi
  files="${files:+$files }$f"
done <<< "$(printf '%s\n' "$candidates" | LC_ALL=C sort)"

if [ "$EVENT" = "workflow_dispatch" ] && [ -z "$files" ]; then
  echo "::error::No valid instruction file found for: $MANUAL"
  exit 1
fi

echo "Instructions: ${files:-none}"
{
  echo "files=$files"
  echo "base=$(git rev-parse HEAD)"
} >> "$GITHUB_OUTPUT"
