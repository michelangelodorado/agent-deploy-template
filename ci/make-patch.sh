#!/usr/bin/env bash
# Turns Claude's edits into a checked patch file.
set -euo pipefail

out="$RUNNER_TEMP/out"
git add -A

if git diff --cached --quiet; then
  echo "::error::Claude made no file changes. See the 'Run Claude Code' log."
  exit 1
fi

bash ci/guard.sh
git diff --cached --binary --no-renames > "$out/change.patch"

# Stop if a credential ended up in the output.
# (Diff to a file first: piping into "grep -q" can hide a match under pipefail.)
git diff --cached --text --no-renames > "$RUNNER_TEMP/plain.diff"
for secret in "${ANTHROPIC_API_KEY:-}" "${CLAUDE_CODE_OAUTH_TOKEN:-}"; do
  [ -n "$secret" ] || continue
  if grep -qF -- "$secret" "$RUNNER_TEMP/plain.diff" "$out/summary.md"; then
    echo "::error::A Claude credential appears in the output. Aborting."
    exit 1
  fi
done

{
  echo "has_changes=true"
  echo "sha256=$(sha256sum "$out/change.patch" | cut -d' ' -f1)"
} >> "$GITHUB_OUTPUT"
