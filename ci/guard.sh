#!/usr/bin/env bash
# Fails if the staged changes touch anything the agent must not modify.
set -euo pipefail

protected='(^|/)(CLAUDE(\.local)?\.md$|\.claude(/|$)|\.mcp\.json$)|^(\.github|ci|instructions)(/|$)'
bad=0

while IFS= read -r -d '' path; do
  if [[ "$path" =~ $protected ]]; then
    echo "::error::Protected path changed: $path"
    bad=1
  fi
done < <(git diff --cached --name-only --no-renames -z)

# No symlinks (120000) or submodules (160000).
if git diff --cached --raw --no-renames | awk '$2 == "120000" || $2 == "160000" { found = 1 } END { exit !found }'; then
  echo "::error::Symlinks and submodules are not allowed"
  bad=1
fi

exit "$bad"
