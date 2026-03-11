#!/bin/bash
# Install Claude Code agentic-coding config into ~/.claude/
# Safe to re-run (idempotent). Never touches an existing CLAUDE.md.

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CLAUDE_DIR="$HOME/.claude"

# --- The hook entry to merge into settings.json ---
HOOK_JSON='{
  "matcher": "Bash",
  "hooks": [
    {
      "type": "command",
      "command": "bash ~/.claude/hooks/block-dangerous-commands.sh",
      "timeout": 5000
    }
  ]
}'

FULL_SETTINGS='{
  "$schema": "https://json.schemastore.org/claude-code-settings.json",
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
}'

# ─────────────────────────────────────────────────────────
# Settings merge logic (used by both full install and --merge-settings)
# ─────────────────────────────────────────────────────────
merge_settings() {
  if [ -f "$CLAUDE_DIR/settings.json" ]; then
    if grep -q "block-dangerous-commands" "$CLAUDE_DIR/settings.json"; then
      echo "  settings.json already has the guard hook -- skipping"
      return
    fi

    echo ""
    echo "~/.claude/settings.json already exists."
    echo "The guard hook is not yet configured. Options:"
    echo "  [m] Auto-merge the hook into your existing settings.json (backup created)"
    echo "  [s] Show me the JSON to add manually"
    echo "  [k] Skip -- I'll handle it myself"
    printf "Choice [m/s/k]: "
    read -r choice

    case "$choice" in
      m|M)
        merge_hook_auto
        ;;
      s|S)
        show_manual_instructions
        ;;
      k|K)
        echo "  Skipped settings.json merge."
        ;;
      *)
        echo "  Unknown choice '$choice' -- skipping."
        ;;
    esac
  else
    echo ""
    echo "  No settings.json found. Creating one with the PreToolUse guard hook."
    mkdir -p "$CLAUDE_DIR"
    echo "$FULL_SETTINGS" > "$CLAUDE_DIR/settings.json"
    echo "  Created ~/.claude/settings.json"
  fi
}

# ─────────────────────────────────────────────────────────
# Auto-merge: jq > python3 > manual fallback
# ─────────────────────────────────────────────────────────
merge_hook_auto() {
  cp "$CLAUDE_DIR/settings.json" "$CLAUDE_DIR/settings.json.bak"
  echo "  Backup saved to ~/.claude/settings.json.bak"

  if command -v jq &>/dev/null; then
    merge_with_jq
  elif command -v python3 &>/dev/null; then
    merge_with_python
  else
    echo "  Neither jq nor python3 found -- cannot auto-merge."
    show_manual_instructions
    return
  fi

  echo ""
  echo "  Diff of changes:"
  diff --color=auto "$CLAUDE_DIR/settings.json.bak" "$CLAUDE_DIR/settings.json" || true
}

merge_with_jq() {
  local tmp
  tmp=$(mktemp)

  # If .hooks.PreToolUse already exists, append the entry; otherwise create it.
  jq --argjson entry "$HOOK_JSON" '
    if .hooks.PreToolUse then
      .hooks.PreToolUse += [$entry]
    else
      .hooks = (.hooks // {}) + { PreToolUse: [$entry] }
    end
  ' "$CLAUDE_DIR/settings.json" > "$tmp"

  mv "$tmp" "$CLAUDE_DIR/settings.json"
  echo "  Merged guard hook into settings.json (via jq)."
}

merge_with_python() {
  python3 - "$CLAUDE_DIR/settings.json" "$HOOK_JSON" <<'PYEOF'
import json, sys

settings_path = sys.argv[1]
hook_entry = json.loads(sys.argv[2])

with open(settings_path) as f:
    settings = json.load(f)

hooks = settings.setdefault("hooks", {})
pre_tool = hooks.setdefault("PreToolUse", [])
pre_tool.append(hook_entry)

with open(settings_path, "w") as f:
    json.dump(settings, f, indent=2)
    f.write("\n")
PYEOF
  echo "  Merged guard hook into settings.json (via python3)."
}

show_manual_instructions() {
  echo ""
  echo "  Add the following entry to the \"hooks.PreToolUse\" array in ~/.claude/settings.json:"
  echo "  (If your file has no \"hooks\" key yet, add the entire hooks block.)"
  echo ""
  echo '  "hooks": {'
  echo '    "PreToolUse": ['
  echo "      $HOOK_JSON"
  echo '    ]'
  echo '  }'
  echo ""
}

# ─────────────────────────────────────────────────────────
# Handle --merge-settings flag (only merge, then exit)
# ─────────────────────────────────────────────────────────
if [ "${1:-}" = "--merge-settings" ]; then
  echo "Running settings.json merge only..."
  merge_settings
  exit 0
fi

# ─────────────────────────────────────────────────────────
# Full install
# ─────────────────────────────────────────────────────────
echo "Installing Claude Code agentic-coding config"
echo "  Source: $SCRIPT_DIR"
echo "  Target: $CLAUDE_DIR"
echo ""

# 1. Create directories
mkdir -p "$CLAUDE_DIR/hooks"
mkdir -p "$CLAUDE_DIR/skills/agentic-quality-gate"

# 2. Copy files
cp "$SCRIPT_DIR/hooks/block-dangerous-commands.sh" "$CLAUDE_DIR/hooks/"
chmod +x "$CLAUDE_DIR/hooks/block-dangerous-commands.sh"
echo "  Installed hooks/block-dangerous-commands.sh"

cp "$SCRIPT_DIR/claude/skills/agentic-quality-gate/SKILL.md" "$CLAUDE_DIR/skills/agentic-quality-gate/"
echo "  Installed skills/agentic-quality-gate/SKILL.md"

cp "$SCRIPT_DIR/AGENTIC-CODING-PRINCIPLES.md" "$CLAUDE_DIR/"
echo "  Installed AGENTIC-CODING-PRINCIPLES.md"

# 3. Settings merge
merge_settings

# 4. Dependency checks
echo ""
echo "Checking dependencies..."

if command -v jq &>/dev/null; then
  echo "  jq:       installed ($(jq --version 2>&1))"
else
  echo "  jq:       NOT FOUND -- install with: sudo apt install jq (Linux) or brew install jq (Mac)"
fi

if command -v python3 &>/dev/null; then
  echo "  python3:  installed ($(python3 --version 2>&1))"
else
  echo "  python3:  NOT FOUND -- install with: sudo apt install python3 (Linux) or brew install python3 (Mac)"
fi

if command -v gitleaks &>/dev/null; then
  echo "  gitleaks: installed ($(gitleaks version 2>/dev/null))"
else
  echo "  gitleaks: NOT FOUND -- install from https://github.com/gitleaks/gitleaks/releases"
fi

# 5. End message
echo ""
echo "Done. Restart Claude Code for changes to take effect."
echo ""
echo "To set up a specific repo, copy the matching template:"
echo "  Claude Code:  cp templates/CLAUDE.md /path/to/repo/CLAUDE.md"
echo "  Gemini CLI:   cp templates/GEMINI.md /path/to/repo/GEMINI.md"
echo "  OpenAI Codex: cp templates/AGENTS.md /path/to/repo/AGENTS.md"
echo "  Cursor:       cp templates/cursorrules /path/to/repo/.cursorrules"
