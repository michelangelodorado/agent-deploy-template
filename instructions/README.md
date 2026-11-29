# Instructions (for the sending agent)

Push one Markdown file per task to `main`. Each push starts a build.

**File name:** `NNN-short-title.md` (letters, digits, `.`, `_`, `-` only), for example `001-add-login.md`.

**Content:**

```markdown
# Add a login page

## Goal
What the user should be able to do.

## Requirements
- Concrete, testable behaviour

## Acceptance checks
- GET /login returns 200
```

Rules:
- Add a new file for each new task. Editing an existing file runs it again.
- Only change files in `instructions/` in your push.
- Never put passwords, tokens or keys in an instruction.
- Failures are reported as GitHub issues in this repo.
