#!/usr/bin/env bash
# Triggers a Render deploy of one exact image and, if an API key is set, waits for it.
# Env: RENDER_DEPLOY_HOOK_URL, RENDER_API_KEY (optional), IMAGE
set -euo pipefail

if [ -z "${RENDER_DEPLOY_HOOK_URL:-}" ]; then
  echo "::warning::RENDER_DEPLOY_HOOK_URL is not set. Image pushed, nothing redeployed."
  exit 0
fi

encoded=$(jq -rn --arg v "$IMAGE" '$v|@uri')
body=$(mktemp)
code=$(curl -sS --max-time 60 -o "$body" -w '%{http_code}' -X POST "${RENDER_DEPLOY_HOOK_URL}&imgURL=${encoded}")

case "$code" in
  200) echo "Render deploy started for $IMAGE" ;;
  202) echo "Render queued the deploy behind a running one"; exit 0 ;;
  *)   echo "::error::Render deploy hook returned HTTP $code"; cat "$body"; exit 1 ;;
esac

deploy_id=$(jq -r '.deploy.id // empty' "$body")
service_id=$(printf '%s' "$RENDER_DEPLOY_HOOK_URL" | sed -n 's#.*/deploy/\(srv-[A-Za-z0-9]*\).*#\1#p')
if [ -z "${RENDER_API_KEY:-}" ] || [ -z "$deploy_id" ] || [ -z "$service_id" ]; then
  echo "Not waiting for the result (add RENDER_API_KEY to enable that)."
  exit 0
fi

for _ in $(seq 1 90); do
  status=$(curl -sS --max-time 30 -H "Authorization: Bearer $RENDER_API_KEY" \
    "https://api.render.com/v1/services/$service_id/deploys/$deploy_id" | jq -r '.status // "unknown"') || status=unknown
  echo "Deploy $deploy_id: $status"
  case "$status" in
    live) exit 0 ;;
    *_failed | canceled | deactivated) echo "::error::Render deploy ended as $status"; exit 1 ;;
  esac
  sleep 10
done

echo "::error::Timed out waiting for Render"
exit 1
