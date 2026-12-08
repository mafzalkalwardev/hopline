# Issue tracker: GitHub

Issues and specs for this repo live as GitHub issues. Use the `gh` CLI for all operations.

## Conventions

- **Create an issue**: `gh issue create --title "..." --body "..."`. Use a heredoc for multi-line bodies.
- **Read an issue**: `gh issue view --json number,title,body,labels,comments`.
- **List issues**: `gh issue list --state open --json number,title,body,labels,comments`.
- **Blocking**: `gh issue create --blocked-by <number>` when the CLI supports it. Otherwise put `Blocked by: #n` at the top of the body.
- **Close**: `gh issue comment` with the evidence, then `gh issue close`.

File issues only into `mafzalkalwardev/hopline`. Confirm `gh repo view --json nameWithOwner` before the first create.

## Pull requests as a triage surface

**PRs as a request surface: no.**

## Publication on this run

The approved tracer bullets are listed in `PROJECT_STATUS.md`. Creating them was blocked: `gh repo edit` returned HTTP 403, and this environment's GitHub CLI is not allowed to open issues. The build continued from the PRD.
