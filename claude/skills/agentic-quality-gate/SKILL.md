---
name: agentic-quality-gate
description: Use when starting implementation work, before writing code, or before first commit in a session. Checks repo quality infrastructure and enforces the verify-test-implement-verify workflow. Invoke with /agentic-quality-gate or automatically when beginning feature work.
---

# Quality Gate Check

Before writing any implementation code, run through this checklist.

## Step 1: Detect Ecosystem

Check repo root for marker files and report which ecosystem(s) are present:

| Marker file | Ecosystem |
|---|---|
| `package.json` | Node.js / TypeScript |
| `pyproject.toml`, `setup.py`, `requirements.txt` | Python |
| `Cargo.toml` | Rust |
| `go.mod` | Go |
| `pom.xml`, `build.gradle` | Java / Kotlin |
| `Makefile` (fallback) | Generic / Make-based |

Monorepos may match multiple ecosystems — report all detected.

## Step 2: Verify Repo Infrastructure

Use Bash/Glob/Read to check. Warn for each missing item:
> "This repo is missing [X]. See AGENTIC-CODING-PRINCIPLES.md Section [N] for setup instructions."

**Universal (all ecosystems):**
- Instruction file exists (`CLAUDE.md`, `GEMINI.md`, `AGENTS.md`, or `.cursorrules`)
- CI workflow exists (`.github/workflows/*.yml`)
- `.gitignore` exists and covers ecosystem-specific artifacts
- No `bypassPermissions` in `.claude/settings.json` (if file exists)

**Node.js:** pre-commit hooks (`.husky/`, `.lefthook/`, or `.pre-commit-config.yaml`), linter (eslint or biome config), TypeScript (`tsconfig.json`)

**Python:** linter (`ruff.toml` or `[tool.ruff]` in pyproject.toml or `.flake8`), type checker (`pyrightconfig.json` or `[tool.mypy]` in pyproject.toml), pre-commit (`.pre-commit-config.yaml`)

**Rust:** `clippy` referenced in CI or Makefile, formatter config (`rustfmt.toml` or `.rustfmt.toml`)

**Go:** linter config (`.golangci.yml` or `.golangci.yaml`)

## Step 3: Confirm the Workflow

Before writing code, state your plan:
1. **What you will change** — files and approach
2. **How you will verify** — specific tests, commands, or checks
3. **Write the test first** — if tests exist in this repo, write a failing test before implementing
4. **Implement minimally** — only what's needed, no over-engineering
5. **Run verification** — execute the tests/checks you stated in step 2
6. **Iterate** — if verification fails, fix and re-run

## Step 4: Pre-commit Readiness

Before first commit, run ecosystem-appropriate commands. Check project config (Makefile targets, package.json scripts) for actual command names.

| Ecosystem | Commands |
|---|---|
| Node.js | `npm run lint`, `npm run typecheck` (or `tsc --noEmit`), `npm run build`, `npm test` |
| Python | `ruff check .`, `pyright` (or `mypy .`), `pytest` |
| Rust | `cargo fmt --check`, `cargo clippy`, `cargo test`, `cargo build` |
| Go | `golangci-lint run`, `go vet ./...`, `go test ./...`, `go build ./...` |

Do NOT use `--no-verify`. If pre-commit fails, fix the issue and try again.

## Remember

- Default to feature branch + PR, not pushing to main
- Ask user before merging — never auto-merge
- Fix all medium+ issues before merge
