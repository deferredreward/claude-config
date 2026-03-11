# Agentic Coding Principles

> Last updated: 2026-03-11
> Review schedule: Quarterly

Canonical source of truth for the claude-config kit. Tool-agnostic, language-agnostic.
Tool-specific templates (CLAUDE.md, settings files, hooks) are derived from this document.

---

## 1. Core Principles

- **Enforce programmatically, not just via prompts.** Hooks, CI, and linters catch what instructions alone cannot.
- **Pre-commit is the earliest quality gate.** Catch secrets, lint errors, and type failures before they enter history.
- **TDD accelerates AI agents.** Deterministic red-green-refactor gives agents an unambiguous feedback loop.
- **Instruction files are infrastructure, not documentation.** `CLAUDE.md`, `.cursorrules`, etc. shape agent behavior the way config shapes a compiler.
- **Security scanning is non-negotiable.** AI-generated code has 38-70% vulnerability rates in published studies. Scan every commit.
- **Never bypass quality gates.** No `--no-verify`, no force-push to main, no direct deploy.
- **Work in small, reversible steps.** Atomic commits. Feature branches. Easy rollback.
- **Human-in-the-loop at decision gates.** Merges, deploys, schema migrations, and destructive operations require explicit human approval.

---

## 2. Standard Workflow Loop

Every AI coding session follows this loop:

1. **Understand & Clarify** -- Read context files, ticket, and relevant code. If requirements are ambiguous, ask before proceeding.
2. **Plan** -- State what you will change, which files, and how you will verify. For tasks estimated >30 min, write a plan artifact and wait for human approval before implementing.
3. **Implement** -- Write the test first, then the minimal implementation. One file or function at a time. If auto-fix loops fail 3 times on the same issue, stop and escalate to the human.
4. **Verify** -- Run the full quality gate for the detected ecosystem (see Section 4). Fast checks first, slow checks last.
5. **Reflect** -- Self-review the diff. Rate correctness, security, and style 1-10. Be brutally honest. Fix anything below 7.
6. **Package** -- Atomic commit with subject + description. Feature branch. PR with summary and test plan. Ask the human before merging.

---

## 3. Prompt-Level Safety Rules

These rules MUST be embedded inline in every tool's instruction file. They are the defense-in-depth layer for tools that lack programmatic hooks.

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

---

## 4. Language-Agnostic Quality Gate

Detect ecosystem by checking for marker files. Run matching checks in order (fast first, slow last).

| Check | Node (`package.json`) | Python (`pyproject.toml`) | Rust (`Cargo.toml`) | Go (`go.mod`) |
|---------|----------------------|--------------------------|--------------------|--------------------|
| Secrets | `gitleaks detect` | `gitleaks detect` | `gitleaks detect` | `gitleaks detect` |
| Deps | `npm audit` | `pip-audit` | `cargo audit` | `govulncheck ./...` |
| Lint | `npm run lint` | `ruff check .` | `cargo fmt --check` | `golangci-lint run` |
| Types | `tsc --noEmit` | `pyright` / `mypy .` | `cargo check` | `go vet ./...` |
| Test | `npm test` | `pytest` | `cargo test` | `go test ./...` |
| Build | `npm run build` | `python -m build` | `cargo build` | `go build ./...` |

Commands above are defaults. Always check the project's own config (`package.json` scripts, `Makefile`, `justfile`, etc.) for project-specific overrides.

---

## 5. Permission Model

- **Never use `bypassPermissions`** or equivalent "trust all" settings in any tool.
- **Use explicit allowlists** for shell commands the agent may run without prompting.
- **Scope narrowly.** Only allow commands the project actually needs.

Sample allowlist (Claude Code `settings.json`):

```json
{
  "permissions": {
    "allow": [
      "Bash(npm run lint)",
      "Bash(npm run typecheck)",
      "Bash(npm run build)",
      "Bash(npm test)",
      "Bash(npx gitleaks detect --no-banner)",
      "Bash(git status)",
      "Bash(git diff*)",
      "Bash(git log*)",
      "Bash(git add*)",
      "Bash(git commit*)",
      "Bash(git checkout -b *)",
      "Bash(git push -u origin *)"
    ]
  }
}
```

Adapt patterns and commands for your tool and ecosystem.

---

## 6. CI Quality Gates

Language-agnostic pipeline structure. Implement in your CI system (GitHub Actions, GitLab CI, etc.).

```
secret-scan -----> (independent, runs on every push)

security-audit --> lint --------\
                   typecheck ----+--> build
                   test --------/
```

- **Secret scan** runs independently on every push and PR. Blocks merge on failure.
- **Security audit** (dependency vulnerabilities) gates all other jobs.
- **Lint, typecheck, test** run in parallel after audit passes.
- **Build** runs last (most expensive). Only after all other checks pass.

---

## 7. Code Review Workflow

Severity handling for review findings:

| Severity | Action | Examples |
|----------|--------|----------|
| Critical | MUST fix. No exceptions. Block merge. | Secrets in code, SQL injection, auth bypass |
| High | MUST fix before merge. | Missing input validation, race conditions, broken error handling |
| Medium | MUST fix before merge. | Real bugs, incorrect logic, missing edge cases |
| Low | Fix now OR add `TODO` with issue reference. | Style nits, minor naming, optional refactors |

**Never merge with unresolved medium+ issues.**

---

## 8. New Repo Setup Checklist

**First: detect your ecosystem** by checking for `package.json`, `pyproject.toml`, `Cargo.toml`, or `go.mod`.

### Universal (all repos)

- [ ] Create instruction file (`CLAUDE.md`, `.cursorrules`, etc.) with safety rules from Section 3
- [ ] Add `.gitignore` appropriate for the ecosystem
- [ ] Configure secret scanning (`gitleaks` in pre-commit and CI)
- [ ] Set up CI pipeline matching Section 6 structure
- [ ] Configure permission allowlist per Section 5

### Node (`package.json`)

- [ ] `husky` + `lint-staged` for pre-commit hooks
- [ ] `eslint` (or `biome`) for lint
- [ ] `typescript` + `tsc --noEmit` for type checking
- [ ] `npm audit` in CI for dependency scanning
- [ ] Test runner (`vitest`, `jest`, etc.)

### Python (`pyproject.toml`)

- [ ] `pre-commit` framework for hooks
- [ ] `ruff` for lint and format
- [ ] `pyright` or `mypy` for type checking
- [ ] `pip-audit` in CI for dependency scanning
- [ ] `pytest` for testing

### Rust (`Cargo.toml`)

- [ ] `cargo fmt --check` for formatting
- [ ] `clippy` for lint (`cargo clippy -- -D warnings`)
- [ ] `cargo audit` for dependency scanning
- [ ] `cargo test` for testing

### Go (`go.mod`)

- [ ] `golangci-lint` for lint
- [ ] `go vet ./...` for static analysis
- [ ] `govulncheck ./...` for dependency scanning
- [ ] `go test ./...` for testing

---

## 9. Maintenance Schedule

| Cadence | Action |
|---------|--------|
| Monthly | Run dependency audits in each active repo. Update vulnerable packages. |
| Quarterly | Review this document. Tighten lint thresholds. Verify repo parity with this spec. Check for new AI tool features that affect workflow. |
| On new repo | Follow Section 8 setup checklist. |
| On tooling change | Review and update tool-specific templates. Revalidate hooks and CI. |

---

## 10. Sources & Further Reading

### AI Code Quality & Security

- [GitHub: AI in Software Development](https://github.blog/ai-and-ml/github-copilot/) -- GitHub's research on AI coding assistants
- [OWASP Top 10 for LLM Applications](https://owasp.org/www-project-top-10-for-large-language-model-applications/) -- Security risks in LLM-generated code
- [Snyk: AI Code Security](https://snyk.io/blog/ai-code-security/) -- Vulnerability rates in AI-generated code

### TDD & Agentic Workflows

- [Kent Beck: TDD By Example](https://www.oreilly.com/library/view/test-driven-development/0321146530/) -- Foundational TDD reference
- [Anthropic: Claude Code Best Practices](https://docs.anthropic.com/en/docs/claude-code) -- Official Claude Code documentation

### Secret Scanning & Supply Chain

- [gitleaks](https://github.com/gitleaks/gitleaks) -- Secret scanning tool used in this config
- [OpenSSF Scorecard](https://securityscorecards.dev/) -- Supply chain security assessment

### Pre-commit & CI

- [husky](https://typicode.github.io/husky/) -- Git hooks for Node projects
- [pre-commit](https://pre-commit.com/) -- Git hooks framework (Python ecosystem)
- [GitHub Actions Security Hardening](https://docs.github.com/en/actions/security-guides/security-hardening-for-github-actions) -- CI security best practices
