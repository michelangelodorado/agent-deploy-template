# Build rules

You are building this app from files in `instructions/`. You run unattended in CI with file tools only.

## Contract (the pipeline checks this)
- `Dockerfile` at the repo root builds the app.
- The app listens on `0.0.0.0` at the port in the `PORT` environment variable (default 10000).
- A health endpoint answers 200 (default `/healthz`).
- `scripts/test.sh` runs the tests on an Ubuntu runner. Add or update tests with every change, and install any test dependencies in that script.

## Design document
- Read `DESIGN.md` before any change, and update it when behaviour changes. If it does not exist, create it.

## Limits
- Do not edit `.github/`, `ci/`, `instructions/`, `.claude/`, `CLAUDE.md` or `.mcp.json`. The pipeline rejects such changes.
- Never write secrets into files. Read configuration from environment variables.
- You cannot run commands, so check your code carefully by reading it.
- Finish with a short summary: what changed, new environment variables needed, anything left undone.

## App notes
<!-- Per app: stack, conventions, things Claude should know. -->
