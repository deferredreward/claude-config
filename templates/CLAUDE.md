# CLAUDE.md

<!-- Derived from AGENTIC-CODING-PRINCIPLES.md — update source first, then propagate -->
<!-- AGENTIC CODING RULES — append this block to an existing CLAUDE.md if you have one -->

## CRITICAL SAFETY RULES

The following are enforced by global hooks as a backstop, but you must also self-enforce:

**NEVER run without explicit human permission:**
- `rm -rf /`, `rm -rf ~`, `rm -rf $HOME`, or any broad recursive delete
- `curl`/`wget` piped to `sh`/`bash` (arbitrary code execution)
- `git push --force` to main/master
- `git commit --no-verify`
- `git reset --hard`
- Any deploy command (`wrangler deploy`, `vercel deploy`, `netlify deploy`, `fly deploy`, `railway up`, etc.)
- `sudo` or `chmod 777`
- `pip install --break-system-packages`
- `docker run --privileged`
- Reading, printing, or exposing `.env` files, credentials, API keys, or secrets
- Any command that sends data to external services not already used by the project

**If the task seems to require any of these, STOP and ask the human.**

## Workflow

Follow this loop for every task:

1. **Understand & Clarify** — Read context, ask if requirements are ambiguous
2. **Plan** — State what you'll change, which files, how you'll verify. For large tasks, write a plan and wait for approval.
3. **Implement** — Write the test first. One file/function at a time. If auto-fix fails 3x, escalate.
4. **Verify** — Run quality gates for this project's ecosystem (see below)
5. **Reflect** — Self-review the diff. Rate correctness, security, style 1-10. Fix anything below 7.
6. **Package** — Atomic commit with subject + description. Feature branch + PR. Ask before merging.

## Quality Gates

Detect this project's ecosystem and run the matching checks (fast first, slow last):

| Check | Node (`package.json`) | Python (`pyproject.toml`) | Rust (`Cargo.toml`) | Go (`go.mod`) |
|-------|----------------------|--------------------------|--------------------|--------------------|
| Secrets | `gitleaks detect` | `gitleaks detect` | `gitleaks detect` | `gitleaks detect` |
| Deps | `npm audit` | `pip-audit` | `cargo audit` | `govulncheck ./...` |
| Lint | `npm run lint` | `ruff check .` | `cargo fmt --check` | `golangci-lint run` |
| Types | `tsc --noEmit` | `pyright` / `mypy .` | `cargo check` | `go vet ./...` |
| Test | `npm test` | `pytest` | `cargo test` | `go test ./...` |
| Build | `npm run build` | `python -m build` | `cargo build` | `go build ./...` |

Check this project's config files for actual command names before running defaults.

## Git Rules

- Default to feature branch + PR — never push directly to main
- Always ask before pushing
- Include subject AND description in commits
- Never use `--no-verify` — fix the issue instead
- Never deploy directly — all deploys go through CI/CD

<!-- END AGENTIC CODING RULES -->

## Development Commands

<!-- Fill in your project-specific commands below -->
- `[command]` — Start dev server
- `[command]` — Production build
- `[command]` — Run linter
- `[command]` — Run type checker
- `[command]` — Run tests

## Pre-commit Hooks

<!-- Describe what runs on pre-commit in this repo -->

## Architecture Notes

<!-- Add project-specific architecture guidance here -->
