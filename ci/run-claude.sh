#!/usr/bin/env bash
# Runs Claude Code headlessly against a Claude deployment in Microsoft Foundry,
# with file tools only (no shell, no network tools).
# Env: FOUNDRY_RESOURCE, FOUNDRY_MODEL, FOUNDRY_SMALL_MODEL (optional),
#      ANTHROPIC_FOUNDRY_API_KEY or an Azure sign-in (AZURE_CLIENT_ID),
#      FILES, MAX_BUDGET_USD
set -euo pipefail

die() { echo "::error::$1"; exit 1; }

[ -n "${FOUNDRY_RESOURCE:-}" ] || die "Set the FOUNDRY_RESOURCE variable"
[[ "$FOUNDRY_RESOURCE" =~ ^[A-Za-z0-9-]+$ ]] || die "FOUNDRY_RESOURCE must be the resource name only, not a URL or host name"
[ -n "${FOUNDRY_MODEL:-}" ] || die "Set the FOUNDRY_MODEL variable to your Claude deployment name"

if [ -z "${ANTHROPIC_FOUNDRY_API_KEY:-}" ]; then
  unset ANTHROPIC_FOUNDRY_API_KEY
  [ -n "${AZURE_CLIENT_ID:-}" ] || die "Set the ANTHROPIC_FOUNDRY_API_KEY secret, or the AZURE_CLIENT_ID variable for Entra ID"
fi

# Never fall back to the Anthropic API.
unset ANTHROPIC_API_KEY CLAUDE_CODE_OAUTH_TOKEN
export CLAUDE_CODE_USE_FOUNDRY=1
export ANTHROPIC_FOUNDRY_RESOURCE="$FOUNDRY_RESOURCE"
# Point every model alias at your deployments, so no request asks for one you lack.
export ANTHROPIC_DEFAULT_OPUS_MODEL="$FOUNDRY_MODEL"
export ANTHROPIC_DEFAULT_SONNET_MODEL="$FOUNDRY_MODEL"
export ANTHROPIC_DEFAULT_HAIKU_MODEL="${FOUNDRY_SMALL_MODEL:-$FOUNDRY_MODEL}"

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
  --model "$FOUNDRY_MODEL"
)
[ -z "${MAX_BUDGET_USD:-}" ] || args+=(--max-budget-usd "$MAX_BUDGET_USD")

claude "${args[@]}" | tee "$RUNNER_TEMP/out/summary.md"
