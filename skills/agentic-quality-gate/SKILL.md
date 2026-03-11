---
name: agentic-quality-gate
description: Use when starting implementation work, before writing code, or before first commit in a session. Checks repo quality infrastructure and enforces the verify-test-implement-verify workflow. Invoke with /agentic-quality-gate or automatically when beginning feature work.
---

# Quality Gate Check

Before writing any implementation code, run through this checklist.

## Step 1: Verify Repo Infrastructure

Check that this repo has the expected quality setup. Use Bash/Glob/Read to verify:

1. **`.claude/settings.json` exists** and does NOT contain `"bypassPermissions"` — should use explicit allowlists
2. **`CLAUDE.md` exists** and contains these sections:
   - "Ask Before Pushing to Main"
   - "Never Deploy Directly"
   - "Never Merge Without Permission"
   - "Git Commit Rules"
3. **`.husky/pre-commit` exists** and includes: secret scan (gitleaks), lint-staged, typecheck, build
4. **CI workflow exists** (`.github/workflows/ci.yml`) and includes a secret-scan job

For any missing item, warn the user:
> "This repo is missing [X]. See ~/.claude/AGENTIC-CODING-PLAYBOOK.md Section [N] for setup instructions."

## Step 2: Confirm the Workflow

Before writing code, state your plan:

1. **What you will change** — files and approach
2. **How you will verify** — specific tests, commands, or checks
3. **Write the test first** — if tests exist in this repo, write a failing test before implementing
4. **Implement minimally** — only what's needed, no over-engineering
5. **Run verification** — execute the tests/checks you stated in step 2
6. **Iterate** — if verification fails, fix and re-run

## Step 3: Pre-commit Readiness

Before your first commit:
- Run `npm run lint` (or `pnpm lint`) — zero warnings
- Run `npm run typecheck` (or `pnpm check`) — no errors
- Run `npm run build` (or `pnpm build`) — clean build
- If the repo has tests: `npm test` (or `pnpm test`) — all passing

Do NOT use `--no-verify`. If pre-commit fails, fix the issue and try again.

## Remember

- Default to feature branch + PR, not pushing to main
- Run `claude-code-review` subagent before discussing merge
- Fix all medium+ issues before merge
- Ask user before merging — never auto-merge
