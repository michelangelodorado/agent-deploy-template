#!/usr/bin/env bash
# Commits the staged patch, then pushes to main or opens a pull request.
# Env: GH_TOKEN, AUTO_DEPLOY, FILES, RUN_ID, RUN_ATTEMPT, RUN_URL
set -euo pipefail

git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"

title="Implement: $FILES"
title="${title:0:200}"
git commit -q -m "$title" -m "Built by Claude Code. Run: $RUN_URL"

if [ "${AUTO_DEPLOY:-}" = "true" ]; then
  # main may have moved (for example a newer instruction). Rebase once, never force.
  if ! git push origin HEAD:main; then
    git fetch origin main
    moved=$(git diff --name-only HEAD~1 origin/main -- . ':(exclude)instructions')
    if [ -n "$moved" ]; then
      echo "::error::Code on main changed during this run. Re-run the instruction."
      exit 1
    fi
    git rebase origin/main
    git push origin HEAD:main
  fi
  echo "sha=$(git rev-parse HEAD)" >> "$GITHUB_OUTPUT"
else
  branch="claude/run-${RUN_ID}-${RUN_ATTEMPT}"
  git push origin "HEAD:refs/heads/$branch"
  body="$RUNNER_TEMP/pr-body.md"
  {
    printf 'Instructions: %s\n\nTests, Docker build and smoke test passed: %s\n\n' "$FILES" "$RUN_URL"
    printf '## Summary from Claude\n\n'
    head -c 30000 "$RUNNER_TEMP/out/summary.md"
  } > "$body"
  gh pr create --base main --head "$branch" --title "$title" --body-file "$body"
fi
