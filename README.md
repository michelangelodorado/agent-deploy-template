# Agent deploy template

An agent pushes an instruction, Claude Code (using a Claude deployment in Microsoft Foundry) writes the code, GitHub Actions tests it, pushes an image to Docker Hub and redeploys it on Render.

## Flow

```
instructions/NNN-*.md pushed to main
  -> prepare   check sender, find new instructions
  -> code      Claude Code edits files           (Foundry access only)
  -> verify    tests, docker build, smoke test   (no secrets)
  -> publish   pull request  (or commit to main if AUTO_DEPLOY=true)
  -> deploy    verify, push image, Render deploy hook with the exact commit tag
```

In pull request mode, deploy starts when you merge. Failures open a GitHub issue.

## Make this a template (once)

1. Create an empty GitHub repo, for example `agent-deploy-template`.
2. Push these files to `main`.
3. In the repo settings, tick **Template repository**.

## Prepare Azure Foundry (once)

1. In the [Microsoft Foundry portal](https://ai.azure.com/), deploy a **Claude** model and note the resource name and deployment name. Name the deployment after the model ID, and pin the model version.
2. Choose how the workflow signs in:
   - **API key:** copy it from the resource's **Endpoints and keys** page.
   - **Entra ID (no stored key):** create an app registration, give it the `Azure AI User` or `Cognitive Services User` role on the resource, and add a federated credential for each app repo. `ci/setup-repo.sh` prints the subject to use.

Claude Code supports Claude models only; other models in Foundry will not work with this template.

## Start a new app

1. On the template, choose **Use this template**, then clone the new repo.
2. Create a Docker Hub repository and an access token with read and write access.
3. Run `bash ci/setup-repo.sh` (needs `gh`, logged in as a repo admin).
4. In **Actions > Deploy**, choose **Run workflow**. This pushes the placeholder image.
5. In Render, create a **Web Service** from an **Existing Image**: `docker.io/<user>/<app>:latest`. For a private image, add a Docker Hub credential in Render.
6. Copy the service's deploy hook URL: `gh secret set RENDER_DEPLOY_HOOK_URL`.
7. Fill in "App notes" in `CLAUDE.md`, then push your first instruction.

## Settings

| Name | Type | Required | Purpose |
|---|---|---|---|
| `FOUNDRY_RESOURCE` | variable | yes | Foundry resource name, not the URL |
| `FOUNDRY_MODEL` | variable | yes | Claude deployment name |
| `FOUNDRY_SMALL_MODEL` | variable | no | Haiku deployment for background tasks |
| `ANTHROPIC_FOUNDRY_API_KEY` | secret | for key auth | Foundry API key. Takes precedence over Entra ID. |
| `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID` | variable | for Entra ID | Sign in with GitHub OIDC |
| `DOCKERHUB_TOKEN` | secret | yes | Push images |
| `RENDER_DEPLOY_HOOK_URL` | secret | after step 5 | Redeploy |
| `RENDER_API_KEY` | secret | no | Wait for the deploy result. This key has broad account access. |
| `DOCKERHUB_USERNAME` | variable | yes | Docker login |
| `DOCKERHUB_IMAGE` | variable | yes | `user/app`. Deploy is skipped while empty. |
| `AUTO_DEPLOY` | variable | no | `true` commits straight to `main` and deploys |
| `ALLOWED_ACTORS` | variable | recommended | GitHub logins allowed to start builds, e.g. `me,my-agent[bot]` |
| `HEALTH_PATH` | variable | no | Default `/healthz` |
| `CLAUDE_MAX_BUDGET_USD` | variable | no | Per-run cap on Claude Code's own cost estimate; set Azure budgets too |
| `CLAUDE_CODE_VERSION` | variable | no | Override the pinned CLI version |

## Connecting the sending agent

- Give it its own identity: a GitHub App, or a fine-grained token limited to this repo with **Contents: read and write**. Add **Issues: read** so it can see failures.
- Such a token can also edit code on `main`, which would deploy without Claude. A branch ruleset can limit who changes paths or branches where your plan supports it.
- It must not push using a workflow's `GITHUB_TOKEN`; GitHub will not start a new run from that.

## Security notes

- Treat whoever can push instructions as able to change your app. Start with pull request mode.
- Claude gets file tools only. The patch is rejected if it touches protected paths.
- Generated code runs in `verify` (no secrets) and in production (whatever env vars you set in Render). Review pull requests with that in mind.
- Claude can edit `scripts/test.sh`, so passing tests do not replace review.
- In `AUTO_DEPLOY` mode, `main` must allow pushes from GitHub Actions.

## Limits

- In pull request mode, each run starts from current `main`. Merge one pull request before sending a dependent instruction.
- Claude cannot run commands, so it does not self-correct after a failed test. Push a follow-up instruction or re-run.
- Updating the template does not update apps already created from it.
