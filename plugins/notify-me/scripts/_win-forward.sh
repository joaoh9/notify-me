#!/usr/bin/env bash
# _win-forward.sh - sourced by the *.sh hook entry points to hand a hook off to its .ps1 counterpart
# on Windows (Git Bash/MSYS/Cygwin), where the native macOS/Linux notifiers don't exist. Not meant to
# be run directly.
#
#   win_forward <ps1-basename> [args...]
#
# The caller must have set $ROOT (the plugin root). win_forward locates a PowerShell interpreter,
# resolves the .ps1 to a Windows path, and exec's it - so the hook JSON on the caller's stdin is
# inherited by the child. When no PowerShell is found it returns 0 (silent no-op), matching the
# plugin's fail-quiet behaviour.

win_forward() {
  # Prefer Windows PowerShell 5.1 (powershell.exe): notify.ps1's WinRT toast APIs need it, and it
  # self-relaunches under 5.1 when started from pwsh anyway. pwsh is the last resort.
  ps="$(command -v powershell.exe 2>/dev/null || command -v powershell 2>/dev/null || command -v pwsh 2>/dev/null)" || return 0

  # cygpath -w gives powershell.exe a real Windows path. Hooks can run with a minimal PATH that omits
  # cygpath, so fall back to rewriting an MSYS "/c/..." prefix into "C:/..." by hand.
  ps1="$ROOT/scripts/$1"; shift
  if command -v cygpath >/dev/null 2>&1; then
    ps1="$(cygpath -w "$ps1")"
  else
    ps1="$(printf '%s' "$ps1" | sed -E 's#^/([a-zA-Z])/#\1:/#')"
  fi

  exec "$ps" -NoProfile -ExecutionPolicy Bypass -File "$ps1" "$@"
}
