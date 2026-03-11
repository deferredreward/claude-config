# Claude Code Config

Portable agentic coding quality config for Claude Code. Works on any machine (Linux, macOS, Windows/WSL).

## What's Included

| File | Purpose |
|------|---------|
| `hooks/block-dangerous-commands.sh` | PreToolUse hook that blocks `--no-verify`, `wrangler deploy`, force-push to main |
| `skills/agentic-quality-gate/SKILL.md` | Skill that checks repo quality infrastructure before implementation work |
| `AGENTIC-CODING-PLAYBOOK.md` | Full reference doc: principles, templates, checklists, maintenance schedule |
| `settings-fragment.json` | The hooks config to merge into your `~/.claude/settings.json` |
| `install.sh` | One-command installer that copies everything into `~/.claude/` |

## Quick Start

```bash
git clone <this-repo>
cd claude-config
./install.sh
```

Then restart Claude Code.

## Dependencies

- **jq** — JSON parser for hook scripts (falls back to python3 if missing)
- **gitleaks** — Secret scanner for pre-commit hooks

## What This Does NOT Touch

- `~/.claude/CLAUDE.md` — your personal instructions (Jeeves, preferences, etc.)
- `~/.claude/settings.json` — only warns if the hook isn't present; never overwrites
- `~/.claude/projects/` — workspace-specific memory

## Per-Repo Setup

After installing the global config, each repo still needs its own quality gates. See `AGENTIC-CODING-PLAYBOOK.md` Section 8 (New Repo Setup Checklist) for the full list:

- `.claude/settings.json` with permission allowlists
- `CLAUDE.md` with guardrail sections
- `.husky/pre-commit` with secret scan, dep audit, lint, typecheck, tests, build
- CI workflow with `gitleaks/gitleaks-action@v2`
