#!/usr/bin/env bash
# One-time setup for a new app repo. Run from inside the clone, with `gh` logged in.
# Secrets are typed into gh's hidden prompt and never written to disk.
set -euo pipefail

repo=$(gh repo view --json nameWithOwner -q .nameWithOwner)
echo "Configuring $repo"

read -rp "Docker Hub username: " user
read -rp "Docker Hub image (user/app): " image
read -rp "Health check path [/healthz]: " health
read -rp "GitHub logins allowed to send instructions (comma separated, blank = anyone with push access): " actors
read -rp "Deploy without a pull request? [y/N]: " auto

gh variable set DOCKERHUB_USERNAME --body "$user"
gh variable set DOCKERHUB_IMAGE --body "$image"
gh variable set HEALTH_PATH --body "${health:-/healthz}"
[ -z "$actors" ] || gh variable set ALLOWED_ACTORS --body "$actors"
if [[ "$auto" =~ ^[Yy]$ ]]; then
  gh variable set AUTO_DEPLOY --body true
else
  gh variable set AUTO_DEPLOY --body false
fi

read -rp "Claude auth: (1) API key  (2) subscription token [1]: " kind
if [ "$kind" = "2" ]; then
  gh secret set CLAUDE_CODE_OAUTH_TOKEN
else
  gh secret set ANTHROPIC_API_KEY
fi

echo "Docker Hub access token:"
gh secret set DOCKERHUB_TOKEN

read -rp "Set the Render deploy hook now? (you can do it after creating the service) [y/N]: " hook
if [[ "$hook" =~ ^[Yy]$ ]]; then gh secret set RENDER_DEPLOY_HOOK_URL; fi

read -rp "Set a Render API key so runs wait for the deploy result? [y/N]: " api
if [[ "$api" =~ ^[Yy]$ ]]; then gh secret set RENDER_API_KEY; fi

# Lets the workflow open pull requests. The default token stays read-only.
gh api -X PUT "repos/$repo/actions/permissions/workflow" \
  -f default_workflow_permissions=read \
  -F can_approve_pull_request_reviews=true

echo "Done."
