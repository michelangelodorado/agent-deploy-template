#!/usr/bin/env bash
# Runs Claude Code headlessly with file tools only (no shell, no network tools).
# Env: ANTHROPIC_API_KEY or CLAUDE_CODE_OAUTH_TOKEN, FILES, CLAUDE_MODEL, MAX_BUDGET_USD
set -euo pipefail

[ -n "${ANTHROPIC_API_KEY:-}" ] || unset ANTHROPIC_API_KEY
[ -n "${CLAUDE_CODE_OAUTH_TOKEN:-}" ] || unset CLAUDE_CODE_OAUTH_TOKEN
if [ -z "${ANTHROPIC_API_KEY:-}${CLAUDE_CODE_OAUTH_TOKEN:-}" ]; then
  echo "::error::Set the ANTHROPIC_API_KEY or CLAUDE_CODE_OAUTH_TOKEN secret"
  exit 1
fi

mkdir -p "$RUNNER_TEMP/out"

prompt="Implement the instruction file(s) listed below, in the order given.
Read each file, then change the application code to satisfy it.
Follow the rules in CLAUDE.md.

Files: $FILES"

args=(
  -p "$prompt"
  --tools "Read,Glob,Grep,Edit,Write"
  --permission-mode acceptEdits
  --permission-prompts none
)
[ -z "${CLAUDE_MODEL:-}" ] || args+=(--model "$CLAUDE_MODEL")
[ -z "${MAX_BUDGET_USD:-}" ] || args+=(--max-budget-usd "$MAX_BUDGET_USD")

claude "${args[@]}" | tee "$RUNNER_TEMP/out/summary.md"
