#!/bin/bash
# Install portable Claude Code config files into ~/.claude/
# Safe to re-run — overwrites only the managed files, never touches CLAUDE.md or settings.json

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CLAUDE_DIR="$HOME/.claude"

echo "Installing Claude Code config from $SCRIPT_DIR"
echo "Target: $CLAUDE_DIR"
echo ""

# Create directories
mkdir -p "$CLAUDE_DIR/hooks"
mkdir -p "$CLAUDE_DIR/skills/agentic-quality-gate"

# Copy hooks
cp "$SCRIPT_DIR/hooks/block-dangerous-commands.sh" "$CLAUDE_DIR/hooks/"
chmod +x "$CLAUDE_DIR/hooks/block-dangerous-commands.sh"
echo "  Installed hooks/block-dangerous-commands.sh"

# Copy skills
cp "$SCRIPT_DIR/skills/agentic-quality-gate/SKILL.md" "$CLAUDE_DIR/skills/agentic-quality-gate/"
echo "  Installed skills/agentic-quality-gate/SKILL.md"

# Copy playbook
cp "$SCRIPT_DIR/AGENTIC-CODING-PLAYBOOK.md" "$CLAUDE_DIR/"
echo "  Installed AGENTIC-CODING-PLAYBOOK.md"

# Check if settings.json needs the PreToolUse hook
if [ -f "$CLAUDE_DIR/settings.json" ]; then
  if grep -q "block-dangerous-commands" "$CLAUDE_DIR/settings.json"; then
    echo "  settings.json already has the PreToolUse hook — skipping"
  else
    echo ""
    echo "  WARNING: ~/.claude/settings.json exists but doesn't have the PreToolUse hook."
    echo "  Merge the contents of settings-fragment.json into your settings.json manually."
    echo "  See: $SCRIPT_DIR/settings-fragment.json"
  fi
else
  echo ""
  echo "  No settings.json found. Creating a minimal one with the PreToolUse hook."
  cat > "$CLAUDE_DIR/settings.json" << 'EOF'
{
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
}
EOF
  echo "  Created settings.json with PreToolUse hook"
fi

# Check for dependencies
echo ""
echo "Checking dependencies..."

if command -v jq &>/dev/null; then
  echo "  jq: installed ($(jq --version))"
else
  echo "  jq: NOT FOUND — install with: sudo apt install jq (Linux) or brew install jq (Mac)"
  echo "       Hooks will fall back to python3 if available, but jq is preferred."
fi

if command -v gitleaks &>/dev/null; then
  echo "  gitleaks: installed ($(gitleaks version 2>/dev/null))"
else
  echo "  gitleaks: NOT FOUND — install from https://github.com/gitleaks/gitleaks/releases"
  echo "       Download the binary for your platform and place it in ~/.local/bin/ or /usr/local/bin/"
fi

echo ""
echo "Done. Restart Claude Code for changes to take effect."
