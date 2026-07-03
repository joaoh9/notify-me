#!/usr/bin/env bash
# _win-forward.sh - sourced by the *.sh hook entry points to hand a hook off to its .ps1 counterpart
# on Windows (Git Bash/MSYS/Cygwin), where the native macOS/Linux notifiers don't exist. Not meant to
# be run directly.
#
#   win_forward <ps1-basename> [args...]
#
# The .ps1 is resolved next to this helper, so the caller passes only a basename. win_forward locates
# a PowerShell interpreter and exec's it - so the hook JSON on the caller's stdin is inherited by the
# child. When no PowerShell is found it returns WITHOUT exec'ing; the caller must then exit, since
# there is nothing more it can do on Windows (falling through would run the mac/linux path).

win_forward() {
  # Prefer Windows PowerShell 5.1 (powershell.exe): notify.ps1's WinRT toast APIs need it, and it
  # self-relaunches under 5.1 when started from pwsh anyway. pwsh is the last resort.
  local ps ps1
  ps="$(command -v powershell.exe 2>/dev/null || command -v powershell 2>/dev/null || command -v pwsh 2>/dev/null)" || return 0

  # Resolve the target .ps1 sitting next to this helper. BASH_SOURCE points at this file (not the
  # caller), so entry scripts don't need to pass a path or set $ROOT.
  ps1="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$1"; shift

  # cygpath -w gives powershell.exe a real Windows path. Hooks can run with a minimal PATH that omits
  # cygpath, so fall back to rewriting an MSYS "/c/..." prefix into "C:/..." by hand.
  if command -v cygpath >/dev/null 2>&1; then
    ps1="$(cygpath -w "$ps1")"
  else
    ps1="$(printf '%s' "$ps1" | sed -E 's#^/([a-zA-Z])/#\1:/#')"
  fi

  exec "$ps" -NoProfile -ExecutionPolicy Bypass -File "$ps1" "$@"
}
