# Agentic Coding Playbook

A portable reference for production-quality AI-assisted development. Drop this into any workspace's `~/.claude/` directory for consistent quality standards.

**Last updated:** 2026-03-11
**Review schedule:** Quarterly (next: 2026-06-11)

---

## 1. Core Principles

**Hooks are policy; prompts are requests.** CLAUDE.md instructions say "never do X" — hooks *enforce* "never do X". Anything truly dangerous should be blocked by a PreToolUse hook, not just written in a doc.

**Pre-commit is the earliest quality gate.** Catch issues before they enter git history. Every repo should run: secret scan, dependency audit, lint, typecheck, architecture check, tests, build.

**TDD is a superpower with AI agents.** Deterministic feedback loops (red-green-refactor) are exactly what agents need. Write the failing test first, then implement.

**CLAUDE.md is infrastructure, not documentation.** Well-structured context compounds agent performance across sessions. Poorly structured context degrades it.

**Security scanning is non-negotiable.** Research shows AI-generated code has 38-70% vulnerability rates depending on language. Secret scanning and dependency audits are the lowest-effort, highest-return measures.

**Never bypass quality gates.** No `--no-verify`, no direct deploys, no force-push to main. These are blocked by hooks, not just requested in docs.

---

## 2. Global Hook Template

Place at `~/.claude/hooks/block-dangerous-commands.sh`:

```bash
#!/bin/bash
# Global PreToolUse hook — blocks dangerous commands across ALL workspaces

INPUT=$(cat)

# Extract command from JSON
if command -v jq &>/dev/null; then
  COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // ""')
elif command -v python3 &>/dev/null; then
  COMMAND=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('tool_input',{}).get('command',''))" 2>/dev/null)
else
  COMMAND=$(echo "$INPUT" | grep -oP '"command"\s*:\s*"\K[^"]+' 2>/dev/null || echo "")
fi

# Block git commit --no-verify
if echo "$COMMAND" | grep -qE 'git\s+commit' && echo "$COMMAND" | grep -q '\-\-no-verify'; then
  echo "BLOCKED: Do not bypass pre-commit hooks with --no-verify." >&2
  exit 2
fi

# Block wrangler deploy / publish
if echo "$COMMAND" | grep -qE '(wrangler\s+deploy|wrangler\s+publish)'; then
  echo "BLOCKED: All deployments must go through CI/CD." >&2
  exit 2
fi

# Block git push --force to main/master
if echo "$COMMAND" | grep -qE 'git\s+push' && echo "$COMMAND" | grep -qE '(\-\-force|\-f)' && echo "$COMMAND" | grep -qE '(main|master)'; then
  echo "BLOCKED: Do not force-push to main/master." >&2
  exit 2
fi

exit 0
```

Wire into `~/.claude/settings.json`:
```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          {
            "type": "command",
            "command": "bash ~/.claude/hooks/block-dangerous-commands.sh",
            "timeout": 5000
          }
        ]
      }
    ]
  }
}
```

---

## 3. Pre-commit Checklist

Every repo should run these checks in `.husky/pre-commit` (or equivalent):

| # | Check | Command | Why |
|---|-------|---------|-----|
| 1 | Secret scan | `gitleaks git --staged --no-banner --exit-code 1` | Catches API keys, tokens before they enter history |
| 2 | Dependency audit | `npm audit --omit=dev --audit-level=moderate` | Catches known vulnerabilities in dependencies |
| 3 | Lint (staged files) | `npx lint-staged` | ESLint + Prettier on changed files only |
| 4 | Type check | `npm run typecheck` or `tsc --noEmit` | Catches type errors across the project |
| 5 | Architecture check | `npx depcruise --config ...` | Enforces layer boundaries, no circular deps |
| 6 | Tests | `npm run test` | Catches regressions |
| 7 | Build | `npm run build` | Catches bundling/runtime errors |

Order matters — fast checks first (secret scan, audit), slow checks last (build).

---

## 4. CLAUDE.md Template

Copy-paste this into any new repo and customize:

```markdown
# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## CRITICAL: Ask Before Pushing to Main

**ALWAYS ask the user before pushing.** Default to feature branch + PR.

## CRITICAL: Never Deploy Directly

All deployments go through CI/CD. Never run deploy commands directly.

## CRITICAL: Never Merge Without Permission

After pushing to a PR:
1. Wait for CI to pass
2. Run the `claude-code-review` subagent
3. Fix ALL issues (Critical, High, Medium, Low)
4. Re-run review until clean
5. ASK the user before merging

## Git Commit Rules

1. Author: `--author="Claude <claude@anthropic.com>"`
2. Include both subject AND description
3. Pre-commit must pass — never use `--no-verify`
4. Never suppress warnings without asking

## Before Writing Any Code

1. State how you will verify the change works
2. Write the test first
3. Implement the code
4. Run verification and iterate

## After Every Push

1. Monitor CI (`gh pr checks` or `gh run list`)
2. Create PR if none exists
3. Report results to user

## Development Commands

- `npm run dev` — Start dev server
- `npm run build` — Production build
- `npm run lint` — ESLint (zero warnings)
- `npm run typecheck` — TypeScript check

## Pre-commit Hooks

[List what runs on pre-commit for this repo]
```

---

## 5. Permission Model

**Never use `bypassPermissions`.** It means Claude can run ANY command without confirmation — including `rm -rf`, accessing secrets, arbitrary network requests.

Use explicit allowlists instead:

```json
{
  "permissions": {
    "allow": [
      "Bash(npm run *)", "Bash(pnpm *)", "Bash(git *)",
      "Bash(gh *)", "Bash(npx *)", "Bash(ls *)",
      "Bash(mkdir *)", "Bash(cp *)", "Bash(mv *)",
      "Read", "Write", "Edit", "Glob", "Grep"
    ]
  }
}
```

This gives the same developer experience for legitimate operations while blocking dangerous ones. Adjust the list per-repo as needed (e.g., add `Bash(docker *)` for containerized projects).

Place in each repo's `.claude/settings.json`.

---

## 6. CI Quality Gates

Recommended CI pipeline structure:

```
secret-scan ──┐
              ├── (parallel) ──> lint
security-audit┤               ──> typecheck
              │               ──> architecture
              │               ──> test
              └── (sequential) ──> build
```

- **Secret scan** runs independently (no deps needed)
- **Security audit** gates other jobs (fail fast on vulnerable deps)
- **Lint, typecheck, architecture, test** run in parallel after audit
- **Build** runs last (most expensive)

Add to every CI workflow:
```yaml
secret-scan:
  name: Secret Scan
  runs-on: ubuntu-latest
  steps:
    - uses: actions/checkout@v4
      with:
        fetch-depth: 0
    - uses: gitleaks/gitleaks-action@v2
      env:
        GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

---

## 7. Code Review Workflow

Every PR follows this loop:

```
push → CI passes → run claude-code-review → fix issues → push fixes → re-review → repeat until clean → ask user → merge
```

Severity handling:

| Severity | Action |
|----------|--------|
| Critical | MUST fix. No exceptions. |
| High | MUST fix. |
| Medium | MUST fix. Real issues. |
| Low | Fix now OR add TODO with issue reference. |

Never merge with unresolved medium+ issues. Never merge without explicit user permission.

---

## 8. New Repo Setup Checklist

When starting a new repo or onboarding an existing one:

- [ ] Create `.claude/settings.json` with explicit permission allowlist
- [ ] Create `CLAUDE.md` from template (Section 4)
- [ ] Set up Husky: `npx husky init`
- [ ] Configure `.husky/pre-commit` with all 7 checks (Section 3)
- [ ] Install gitleaks: download binary to `~/.local/bin/`
- [ ] Set up lint-staged in `package.json`
- [ ] Enable TypeScript strict mode in `tsconfig.json`
- [ ] Add ESLint with zero-warning policy (`--max-warnings 0`)
- [ ] Add Prettier config
- [ ] Set up CI workflow with secret scan + quality gates (Section 6)
- [ ] Add dependency-cruiser for architecture enforcement (if layered architecture)
- [ ] Verify pre-commit hook runs all checks: `git commit --allow-empty`

---

## 9. Maintenance Schedule

### Monthly (5 minutes)
- Run `npm audit` / `pnpm audit` in each repo
- Update dependencies with known vulnerabilities

### Quarterly (30 minutes)
- Review this playbook for accuracy
- Check if ESLint fitness function thresholds can be tightened
- Verify all repos have pre-commit hook parity
- Review new Claude Code features (hooks, skills, agents) that could be leveraged
- Check that no repo has regressed to `bypassPermissions`
- Update gitleaks to latest version

### On each new repo
- Follow the New Repo Setup Checklist (Section 8)

### When AI tooling changes
- Check Anthropic's Claude Code changelog for new hook events or capabilities
- Review whether new PreToolUse patterns should be added to the global guard script
- Update this playbook with lessons learned

---

## 10. Sources & Further Reading

### Claude Code
- [Best Practices for Claude Code](https://docs.anthropic.com/en/docs/claude-code/best-practices)
- [Hooks Reference](https://docs.anthropic.com/en/docs/claude-code/hooks)
- [Skills Documentation](https://docs.anthropic.com/en/docs/claude-code/skills)
- [Settings Reference](https://docs.anthropic.com/en/docs/claude-code/settings)

### Agentic Coding (2026)
- [Anthropic: Claude Code Best Practices for Agentic Coding](https://www.anthropic.com/engineering/claude-code-best-practices)
- [Agentic AI Coding: Best Practice Patterns for Speed with Quality](https://codescene.com/blog/agentic-ai-coding-best-practice-patterns-for-speed-with-quality)
- [The Complete Guide to Agentic Coding in 2026](https://www.teamday.ai/blog/complete-guide-agentic-coding-2026)

### Security
- [Georgetown CSET: Cybersecurity Risks of AI-Generated Code](https://cset.georgetown.edu/publication/cybersecurity-risks-of-ai-generated-code/)
- [GitGuardian: Shifting Security Left for AI Agents](https://blog.gitguardian.com/shifting-security-left-for-ai-agents-enforcing-ai-generated-code-security-with-gitguardian-mcp/)
- [Gitleaks Documentation](https://github.com/gitleaks/gitleaks)

### Testing & Code Review
- [TDD with AI Agents (Agentic Coding Handbook)](https://tweag.github.io/agentic-coding-handbook/WORKFLOW_TDD/)
- [Builder.io: Test-Driven Development with AI](https://www.builder.io/blog/test-driven-development-ai)
