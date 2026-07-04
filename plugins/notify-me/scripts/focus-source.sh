#!/usr/bin/env bash
# focus-source.sh - terminal-notifier click handler (macOS only). Reads the context file notify.sh
# wrote for this session (tty, TERM_PROGRAM) and brings the originating tab/pane to the front.
#   Terminal.app: exact tab match via tty.
#   iTerm2: exact tab AND split-pane match via tty (sessions are panes in iTerm2's object model).
#   Anything else: just activates the app by name (no tab/window targeting available).
# VS Code integrated-terminal support is intentionally out of scope here (separate PR).
set -u

SID="${1:-}"
[ -z "$SID" ] && exit 0

CTXFILE="${TMPDIR:-/tmp}/claude-toast-prompts/$SID.context"
[ -f "$CTXFILE" ] || exit 0

get_field() {
  awk -F= -v k="$1" '$1==k{sub(/^[^=]*=/,""); print; exit}' "$CTXFILE"
}
TTY="$(get_field TTY)"
TERM_APP="$(get_field TERM_PROGRAM)"

# esc: escapes backslashes and double quotes so values are safe inside AppleScript string literals.
esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }

case "$TERM_APP" in
  Apple_Terminal)
    [ -z "$TTY" ] && exit 0
    osascript -e "
      tell application \"Terminal\"
        activate
        set targetTTY to \"$(esc "$TTY")\"
        repeat with w in windows
          repeat with t in tabs of w
            if tty of t is targetTTY then
              set selected tab of w to t
              set index of w to 1
              return
            end if
          end repeat
        end repeat
      end tell
    " >/dev/null 2>&1
    ;;

  iTerm.app)
    [ -z "$TTY" ] && exit 0
    osascript -e "
      tell application id \"com.googlecode.iterm2\"
        activate
        set targetTTY to \"$(esc "$TTY")\"
        repeat with w in windows
          repeat with t in tabs of w
            repeat with s in sessions of t
              if tty of s is targetTTY then
                tell w
                  select
                  try
                    set index to 1
                  end try
                end tell
                tell t to select
                tell s to select
                return
              end if
            end repeat
          end repeat
        end repeat
      end tell
    " >/dev/null 2>&1
    ;;

  *)
    [ -n "$TERM_APP" ] && osascript -e "tell application \"$(esc "$TERM_APP")\" to activate" >/dev/null 2>&1
    ;;
esac
