# claude-config

Portable agentic coding config kit. Quality guardrails for AI coding tools — works with Claude Code, Gemini CLI, OpenAI Codex, and Cursor.

## Quick Start

### Any AI tool (30 seconds)

Copy the matching template to your repo root:

```bash
# Claude Code
cp templates/CLAUDE.md /path/to/repo/CLAUDE.md

# Gemini CLI
cp templates/GEMINI.md /path/to/repo/GEMINI.md

# OpenAI Codex
cp templates/AGENTS.md /path/to/repo/AGENTS.md

# Cursor
cp templates/cursorrules /path/to/repo/.cursorrules
```

Each template is self-contained — it includes safety rules, workflow, quality gates, and git discipline. Customize the placeholder sections for your project.

### Claude Code (full setup, 2 minutes)

```bash
git clone https://github.com/bmw/claude-config.git
cd claude-config
./install.sh
```

This installs the guard hook, quality gate skill, and principles reference to `~/.claude/`. Then copy the template to each repo.

## What's Included

| Component | For | Description |
|-----------|-----|-------------|
| `templates/` | All tools | Self-contained instruction files with safety rules, workflow, quality gates |
| `hooks/block-dangerous-commands.sh` | Claude Code | Blocks 13 dangerous commands (force-push, deploy, rm -rf, sudo, etc.) |
| `claude/skills/agentic-quality-gate/` | Claude Code | Pre-implementation checklist with ecosystem detection (Node, Python, Rust, Go) |
| `AGENTIC-CODING-PRINCIPLES.md` | Reference | Canonical source of truth — the templates are derived from this |
| `claude/settings-fragment.json` | Claude Code | Hook wiring and permission allowlist examples |

## How It Works

Every template embeds the same core rules: safety constraints, a standard workflow loop (understand, plan, implement, verify, reflect, package), and language-aware quality gates.

Claude Code users get an extra layer: a `PreToolUse` hook that programmatically blocks dangerous commands before they execute. This catches things that prompt-level rules alone cannot.

The quality gate table auto-detects your language ecosystem by checking for marker files (`package.json`, `pyproject.toml`, `Cargo.toml`, `go.mod`) and runs the right checks in order.

## Supported Ecosystems

| Check | Node (`package.json`) | Python (`pyproject.toml`) | Rust (`Cargo.toml`) | Go (`go.mod`) |
|-------|----------------------|--------------------------|--------------------|--------------------|
| Secrets | `gitleaks detect` | `gitleaks detect` | `gitleaks detect` | `gitleaks detect` |
| Deps | `npm audit` | `pip-audit` | `cargo audit` | `govulncheck ./...` |
| Lint | `npm run lint` | `ruff check .` | `cargo fmt --check` | `golangci-lint run` |
| Types | `tsc --noEmit` | `pyright` / `mypy` | `cargo check` | `go vet ./...` |
| Test | `npm test` | `pytest` | `cargo test` | `go test ./...` |
| Build | `npm run build` | `python -m build` | `cargo build` | `go build ./...` |

These are defaults. The agent checks your project's own config (`package.json` scripts, `Makefile`, `justfile`) for overrides.

## For Existing Projects

Already have a `CLAUDE.md` or `GEMINI.md`? Each template has a clearly marked rules block between `<!-- AGENTIC CODING RULES -->` and `<!-- END AGENTIC CODING RULES -->` comments. Copy just that block and append it to your existing file.

## What the Installer Does

- Copies hook, skill, and principles doc to `~/.claude/`
- Smart-merges the `PreToolUse` hook into existing `settings.json` (won't clobber your config)
- Creates a minimal `settings.json` only if none exists
- Never touches your `CLAUDE.md`

Use `./install.sh --merge-settings` to only merge the hook into an existing `settings.json` without reinstalling other files.

## Dependencies

- **jq** (recommended) or **python3** (fallback) — for the guard hook's JSON parsing
- **gitleaks** (recommended) — for secret scanning in pre-commit and CI

## License

MIT
