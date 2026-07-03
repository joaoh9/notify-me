#!/usr/bin/env bash
# register-app.sh - SessionStart entry point. On Windows (Git Bash) it forwards to register-app.ps1,
# which registers the "Claude Code" AppUserModelID so the logo shows in the toast header. On
# macOS/Linux there is nothing to register, so it exits silently.
set -u

case "$(uname -s 2>/dev/null || echo unknown)" in
  MINGW*|MSYS*|CYGWIN*) ;;
  *) exit 0 ;;
esac

ROOT="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
. "$ROOT/scripts/_win-forward.sh"
win_forward register-app.ps1
