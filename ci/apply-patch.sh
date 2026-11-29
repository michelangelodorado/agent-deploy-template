#!/usr/bin/env bash
# Verifies and applies the patch on a clean checkout. Env: EXPECTED (sha256)
set -euo pipefail

patch="$RUNNER_TEMP/out/change.patch"
echo "$EXPECTED  $patch" | sha256sum --check --strict

# Keep a trusted copy of the guard from before the patch is applied.
cp ci/guard.sh "$RUNNER_TEMP/guard.sh"
git apply --index --whitespace=nowarn "$patch"
bash "$RUNNER_TEMP/guard.sh"
