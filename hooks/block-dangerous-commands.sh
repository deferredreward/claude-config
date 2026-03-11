#!/bin/bash
# Global PreToolUse hook — blocks dangerous commands across ALL workspaces
# Part of: https://github.com/bmw/claude-config
#
# Blocks:
#   1.  git commit --no-verify        (bypasses pre-commit hooks)
#   2.  git push --force to main/master (destructive to shared branches)
#   3.  git reset --hard               (destructive — use git stash instead)
#   4.  wrangler deploy/publish         (must go through CI/CD)
#   5.  vercel deploy                   (must go through CI/CD)
#   6.  netlify deploy                  (must go through CI/CD)
#   7.  fly deploy                      (must go through CI/CD)
#   8.  railway up                      (must go through CI/CD)
#   9.  rm -rf / or ~ or $HOME         (catastrophic delete)
#   10. curl/wget piped to shell        (remote code execution)
#   11. sudo                            (requires user approval)
#   12. chmod 777                       (overly permissive)
#   13. docker --privileged             (container escape risk)

INPUT=$(cat)

# --- Escape hatch ---
if [ "${ALLOW_AGENT_FORCE:-0}" = "1" ]; then
  exit 0
fi

# --- Parse JSON (fail closed) ---
# Try jq first (fastest), then python3. If neither is available, block
# the command entirely — we cannot safely inspect it.
if command -v jq &>/dev/null; then
  COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // ""')
elif command -v python3 &>/dev/null; then
  COMMAND=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('tool_input',{}).get('command',''))" 2>/dev/null)
else
  echo "BLOCKED: Neither jq nor python3 available. Install one to enable command execution." >&2
  exit 2
fi

# --- Empty command = nothing to check ---
if [ -z "$COMMAND" ]; then
  exit 0
fi

# --- Strip commit messages to prevent false positives ---
# Remove -m "..." / -m '...' / --message "..." / --message '...' content
# so that patterns inside commit messages don't trigger blocks.
CLEAN=$(echo "$COMMAND" \
  | sed -E 's/--message[= ]+'"'"'[^'"'"']*'"'"'//g' \
  | sed -E 's/--message[= ]+"[^"]*"//g' \
  | sed -E "s/-m[[:space:]]+'[^']*'//g" \
  | sed -E 's/-m[[:space:]]+"[^"]*"//g')

# ============================================================
# BLOCKED COMMANDS — each block is independent; all checks run
# ============================================================

# 1. git commit --no-verify
if echo "$CLEAN" | grep -qE 'git\s+commit' && echo "$CLEAN" | grep -q -- '--no-verify'; then
  echo "BLOCKED: Do not bypass pre-commit hooks with --no-verify." >&2
  exit 2
fi

# 2. git push --force to main/master
if echo "$CLEAN" | grep -qE 'git\s+push' \
  && echo "$CLEAN" | grep -qE '(--force|-f)\b' \
  && echo "$CLEAN" | grep -qE '\b(main|master)\b'; then
  echo "BLOCKED: Do not force-push to main/master." >&2
  exit 2
fi

# 3. git reset --hard
if echo "$CLEAN" | grep -qE 'git\s+reset\s+--hard'; then
  echo "BLOCKED: git reset --hard is destructive. Use git stash or ask the user." >&2
  exit 2
fi

# 4. wrangler deploy / wrangler publish
if echo "$COMMAND" | grep -qE 'wrangler\s+(deploy|publish)'; then
  echo "BLOCKED: All deployments must go through CI/CD." >&2
  exit 2
fi

# 5. vercel deploy
if echo "$COMMAND" | grep -qE 'vercel\s+deploy'; then
  echo "BLOCKED: All deployments must go through CI/CD." >&2
  exit 2
fi

# 6. netlify deploy
if echo "$COMMAND" | grep -qE 'netlify\s+deploy'; then
  echo "BLOCKED: All deployments must go through CI/CD." >&2
  exit 2
fi

# 7. fly deploy
if echo "$COMMAND" | grep -qE 'fly\s+deploy'; then
  echo "BLOCKED: All deployments must go through CI/CD." >&2
  exit 2
fi

# 8. railway up
if echo "$COMMAND" | grep -qE 'railway\s+up'; then
  echo "BLOCKED: All deployments must go through CI/CD." >&2
  exit 2
fi

# 9. rm -rf / or ~ or $HOME or /*
if echo "$COMMAND" | grep -qE 'rm\s+(-[a-zA-Z]*r[a-zA-Z]*f|-[a-zA-Z]*f[a-zA-Z]*r)\s+(/\s*$|/\*|~|"?\$HOME"?)'; then
  echo "BLOCKED: Recursive delete of root/home directory." >&2
  exit 2
fi

# 10. curl/wget piped to shell
if echo "$COMMAND" | grep -qE '(curl|wget)\s.*\|\s*(bash|sh|zsh|dash)'; then
  echo "BLOCKED: Do not pipe remote scripts to shell." >&2
  exit 2
fi

# 11. sudo (trailing space avoids matching "pseudo", etc.)
if echo "$COMMAND" | grep -qE '(^|[;&|]\s*)sudo\s'; then
  echo "BLOCKED: Do not use sudo. Ask the user if elevated permissions are needed." >&2
  exit 2
fi

# 12. chmod 777
if echo "$COMMAND" | grep -qE 'chmod\s+(-[a-zA-Z]*\s+)*777'; then
  echo "BLOCKED: chmod 777 is dangerous. Use specific permissions." >&2
  exit 2
fi

# 13. docker --privileged
if echo "$COMMAND" | grep -qE 'docker\s.*--privileged'; then
  echo "BLOCKED: Do not run privileged containers." >&2
  exit 2
fi

# All checks passed
exit 0
