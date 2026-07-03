#!/usr/bin/env bash
# register-app.sh - SessionStart entry point. On Windows (Git Bash) it forwards to register-app.ps1,
# which registers the "Claude Code" AppUserModelID so the logo shows in the toast header. On
# macOS/Linux there is nothing to register, so it exits silently. capture-prompt.sh / notify.sh use
# the same pattern to reach their .ps1 counterparts.
set -u

case "$(uname -s 2>/dev/null || echo unknown)" in
  MINGW*|MSYS*|CYGWIN*) ;;
  *) exit 0 ;;
esac

PS="$(command -v powershell.exe 2>/dev/null || command -v powershell 2>/dev/null || command -v pwsh 2>/dev/null)" || exit 0
ROOT="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
PS1="$ROOT/scripts/register-app.ps1"
command -v cygpath >/dev/null 2>&1 && PS1="$(cygpath -w "$PS1")"
exec "$PS" -NoProfile -ExecutionPolicy Bypass -File "$PS1"
