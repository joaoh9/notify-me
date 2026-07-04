# notify-me

**Native desktop notifications for [Claude Code](https://www.claude.com/product/claude-code) — on Windows, macOS, and Linux.**
Know the moment a prompt finishes, Claude asks you something, or something goes wrong — without babysitting the terminal.

When Claude is working on a long task you usually switch to something else. `notify-me` pops a native
desktop notification the instant Claude needs you or finishes, showing **which project** it is and a
**short summary of your prompt**, so you can tell sessions apart at a glance.

It runs the right native mechanism for your OS automatically: **Windows toast**, **macOS notifications**, or
**Linux `notify-send`** — no configuration needed.

---

## What you get

| When it fires | Hook event | Status icon |
|---|---|---|
| A prompt finishes | `Stop` | ✅ green check |
| Claude asks you a question | `PreToolUse` / `AskUserQuestion` | ❓ yellow question |
| Claude needs permission or goes idle | `Notification` | ❓ yellow question |
| A turn is aborted by an API error | `StopFailure` | ❌ red cross |

Each notification shows the Claude logo in the header, the status icon, and two lines of context —
the folder and a short prompt summary:

```
●  Claude Code
   Prompt finished!
   my-project:
   fix the login bug and add tests
```

> **Messages are localized automatically** to your Windows display language. See
> **[Language](#language)** for the supported languages and how to override the choice.

### Click a notification to jump back to it (macOS, Terminal.app / iTerm2)

On macOS, clicking a notification switches you straight back to the exact tab (and, in iTerm2, the
exact split pane) that fired it — keyboard focus lands right on the prompt, ready to type.

This needs [`terminal-notifier`](https://github.com/julienXX/terminal-notifier) installed
(`brew install terminal-notifier`) — plain `osascript` notifications have no click-action support at
all, so without it notifications still work exactly as before, just aren't clickable. Terminal.app and
iTerm2 both expose each tab/pane's `tty` over AppleScript, which is how the exact match is made. Other
terminals (Warp, Hyper, Alacritty, ...) just get brought to the front on click — no tab/pane targeting,
since they don't expose a scripting dictionary for it.

VS Code's integrated terminal isn't covered yet — no reliable way to target the right terminal tab was
in scope for this change; that's planned as a follow-up.

---

## Requirements

- **Claude Code**
- One of:
  - **Windows 10 or 11** — notifications enabled (*Settings → System → Notifications*), plus
    **Git Bash** (from [Git for Windows](https://gitforwindows.org/)) installed and on `PATH`,
    since the hooks run through `bash` and hand off to PowerShell for the toast.
  - **macOS** — works out of the box via `osascript`. For the Claude logo on the notification, and to
    make notifications clickable (jump back to the exact tab/pane that fired them — see
    [below](#click-a-notification-to-jump-back-to-it-macos-terminalapp--iterm2)), install
    [`terminal-notifier`](https://github.com/julienXX/terminal-notifier) (`brew install terminal-notifier`);
    it's optional and detected automatically.
  - **Linux** — `notify-send` available (package `libnotify-bin` on Debian/Ubuntu, `libnotify` on Fedora/Arch),
    plus a running notification daemon (standard on GNOME/KDE and most desktops).

---

## Install

In Claude Code, add this repository as a plugin marketplace and install the plugin:

```
/plugin marketplace add EvandroLucas/notify-me
/plugin install notify-me@notify-me
```

Then **restart Claude Code** (or start a new session). On the next session start the app is registered
and the hooks begin firing automatically — no per-session approval.

Check it is enabled with:

```
/plugin list
```

---

## How it works

It's a **pure plugin** — it does **not** touch your `settings.json`. Everything ships inside the plugin.

- **Hooks** (`hooks/hooks.json`) fire on `Stop`, `StopFailure`, `Notification`, and
  `PreToolUse`/`AskUserQuestion`.
- Each event has a **single hook entry**, with no `shell` field, so Claude Code runs it under `bash`
  on every platform — macOS, Linux, and Windows with Git Bash. On Windows the `.sh` script detects
  the environment (`MINGW`/`MSYS`/`CYGWIN`) and forwards to its `.ps1` counterpart via `powershell.exe`,
  so the existing WinRT toast code still runs. This also removes the shell-not-found error that a
  declared `"shell": "powershell"` entry caused on macOS/Linux.
- **`SessionStart` → `register-app.sh`** runs on every platform and forwards to `register-app.ps1` on
  Windows, which registers a Windows App User Model ID
  (`HKCU\Software\Classes\AppUserModelId\ClaudeCode.NotifyMe`) so the Claude logo can appear in the
  notification header. It's per-user, idempotent, and needs no administrator rights.
- **`UserPromptSubmit` → `capture-prompt.sh`** runs on every platform and forwards to
  `capture-prompt.ps1` on Windows, saving your prompt for the session so the notification can show a
  short summary.
- **`notify.ps1` (Windows) / `notify.sh` (macOS, Linux)** builds and shows each notification, reading the
  hook's JSON from stdin to get the current working folder. Both share the same `messages.json` for
  localization. On macOS, `notify.sh` also captures the firing tab's tty and `$TERM_PROGRAM` to a
  per-session context file, and (when `terminal-notifier` is available) wires the notification's click
  action to **`focus-source.sh`**, which reads that file and jumps back to the exact tab/pane.

Icons are bundled with the plugin and referenced through `${CLAUDE_PLUGIN_ROOT}`, so nothing is copied
into your profile.

### Per-OS notification mechanism

| OS | Mechanism | Icon support |
|---|---|---|
| Windows | WinRT toast (`Windows.UI.Notifications`) | Claude logo in header + status icon |
| macOS | `terminal-notifier` if installed, else `osascript` | Claude logo + status thumbnail with `terminal-notifier` (none with `osascript`) |
| Linux | `notify-send` (libnotify) | Status icon via `-i` |

---

## Language

The notification text is **localized automatically** based on your Windows display language
(`CurrentUICulture`). If your language isn't available, it falls back to **English**.

**Supported languages:**

English · Português (Brasil) · 中文 (Mandarin) · हिन्दी (Hindi) · Español · العربية (Arabic) ·
Français · বাংলা (Bengali) · Bahasa Indonesia · اردو (Urdu) · 日本語 (Japanese) · Deutsch ·
Русский (Russian) · Italiano · Nederlands · Polski · Türkçe · 한국어 (Korean)

### Force a specific language

Set the `NOTIFY_ME_LANG` environment variable to a two-letter code
(`en`, `pt`, `zh`, `hi`, `es`, `ar`, `fr`, `bn`, `id`, `ur`, `ja`, `de`, `ru`, `it`, `nl`, `pl`, `tr`, `ko`).
For example, to force Japanese:

```powershell
# Windows (PowerShell)
setx NOTIFY_ME_LANG ja
```

```bash
# macOS / Linux — add to your shell profile (~/.zshrc, ~/.bashrc, ...)
export NOTIFY_ME_LANG=ja
```

Then restart Claude Code. Remove the variable to go back to auto-detection. Auto-detection reads
your **macOS** preferred UI language (`defaults read -g AppleLanguages`) first, then falls back to the
`LC_ALL` / `LC_MESSAGES` / `LANG` locale on macOS/Linux.

### Edit or add translations

All strings live in [`plugins/notify-me/scripts/messages.json`](plugins/notify-me/scripts/messages.json),
keyed by language code and then by message (`finished`, `error`, `attention`, `question`). Edit a value
to reword it, or add a new top-level language block to support another language. Save the file as
**UTF-8** and restart Claude Code.

---

## Uninstall

```
/plugin uninstall notify-me@notify-me
```

To also remove the Windows app registration (optional, Windows only):

```powershell
Remove-Item 'HKCU:\SOFTWARE\Classes\AppUserModelId\ClaudeCode.NotifyMe' -Recurse
```

---

## Repository layout

```
notify-me/
├── .claude-plugin/
│   └── marketplace.json            # marketplace manifest (this repo)
├── plugins/
│   └── notify-me/
│       ├── .claude-plugin/
│       │   └── plugin.json          # plugin manifest
│       ├── hooks/
│       │   └── hooks.json           # the notification hooks
│       ├── scripts/
│       │   ├── notify.ps1           # builds and shows the toast (Windows)
│       │   ├── notify.sh            # macOS (terminal-notifier/osascript) + Linux (notify-send)
│       │   ├── register-app.ps1     # registers the app id (SessionStart, Windows)
│       │   ├── register-app.sh      # SessionStart bash entry; forwards to register-app.ps1 on Windows
│       │   ├── capture-prompt.ps1   # saves the prompt (UserPromptSubmit, Windows)
│       │   ├── capture-prompt.sh    # saves the prompt (UserPromptSubmit, macOS/Linux)
│       │   ├── focus-source.sh      # click handler (macOS): jumps back to the firing tab/pane
│       │   └── messages.json        # localized strings (shared by both)
│       └── icons/                   # logo + status icons
└── README.md
```

---

## License

[MIT](LICENSE) © Evandro Teixeira
