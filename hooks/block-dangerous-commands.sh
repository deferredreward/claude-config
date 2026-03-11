#!/bin/bash
# Global PreToolUse hook — blocks dangerous commands across ALL workspaces
# Installed: 2026-03-11
#
# Blocks:
#   1. git commit --no-verify (bypasses pre-commit hooks)
#   2. wrangler deploy / wrangler publish (must go through CI/CD)
#   3. git push --force to main/master (destructive to shared branches)

INPUT=$(cat)

# Extract command from JSON — use jq if available, fall back to python3, then grep
if command -v jq &>/dev/null; then
  COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // ""')
elif command -v python3 &>/dev/null; then
  COMMAND=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('tool_input',{}).get('command',''))" 2>/dev/null)
else
  # Last resort: extract with grep/sed (handles simple single-line commands)
  COMMAND=$(echo "$INPUT" | grep -oP '"command"\s*:\s*"\K[^"]+' 2>/dev/null || echo "")
fi

# 1. Block git commit --no-verify
# Strip out -m "..." message content to avoid false positives on commit messages
# that mention --no-verify as documentation text
COMMAND_NO_MSG=$(echo "$COMMAND" | sed -E 's/-m\s+"[^"]*"//g; s/-m\s+'\''[^'\'']*'\''//g; s/-m\s+\$\([^)]*\)//g')
if echo "$COMMAND_NO_MSG" | grep -qE 'git\s+commit' && echo "$COMMAND_NO_MSG" | grep -q '\-\-no-verify'; then
  echo "BLOCKED: Do not bypass pre-commit hooks with --no-verify." >&2
  echo "Commit normally and fix any pre-commit errors." >&2
  exit 2
fi

# 2. Block wrangler deploy / wrangler publish
if echo "$COMMAND" | grep -qE '(wrangler\s+deploy|wrangler\s+publish)'; then
  echo "BLOCKED: Do not deploy directly with wrangler." >&2
  echo "All deployments must go through the CI/CD pipeline." >&2
  exit 2
fi

# 3. Block git push --force to main/master
if echo "$COMMAND" | grep -qE 'git\s+push' && echo "$COMMAND" | grep -qE '(\-\-force|\-f)' && echo "$COMMAND" | grep -qE '(main|master)'; then
  echo "BLOCKED: Do not force-push to main/master." >&2
  echo "Use a feature branch and PR instead." >&2
  exit 2
fi

exit 0
