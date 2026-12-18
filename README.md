# dotfiles

> From factory reset to coding in five minutes.

My personal Mac setup. One command to go from zero to a fully configured machine.

```bash
curl -fsSL https://fmontes.com/install.sh | bash
```

This clones the repo to `~/.dotfiles` and runs the installer.

## What's included

- **Zsh** with Oh My Zsh, Starship prompt, autosuggestions, syntax highlighting, atuin history
- **Homebrew** packages and casks via `Brewfile`
- **Aliases** split by context. Work aliases stay local, not committed
- **Git** with delta for diffs, gh-dash for PR reviews
- **mise** for managing Node, Python, and Java versions
- **[OmniWM](https://omniwm.app/)** for an Omarchy-style tiling desktop with generic workspaces
- **[TTT](https://tttedit.dev/)** for terminal editing with familiar shortcuts and per-folder tab restoration
- **[herdr.app](https://herdr.dev/)** as the terminal: spaces, tabs, panes and coding agents in one native window
- **[AI](ai/)** skills and instructions for agentic coding harnesses
- **[Antigravity CLI](https://antigravity.google/cli/)** (`agy`) via its official native installer
- **macOS defaults** for Dock, Finder, keyboard

## Manual install

```bash
git clone https://github.com/fmontes/dotfiles ~/.dotfiles
cd ~/.dotfiles
./install.sh
```

The script will:

1. Install Xcode Command Line Tools
2. Install Homebrew and all packages from `Brewfile`
3. Symlink all dotfiles to `~/` and enable the repo's git hooks
4. Install Oh My Zsh
5. Set up mise and install Node and Python
6. Apply macOS defaults
7. Install gh-dash, Claude Code and Antigravity CLI, global npm packages, restore Tinycast settings, fix permissions, set up the VS Code CLI
8. Sync AI agent config to every platform with `chai`
9. Install the launch agents in [`launchd/`](launchd/), currently just [`herdr-sessions`](#agent-sessions-survive-a-reboot)

## Updating a machine

Run the same one-liner again, or `cd ~/.dotfiles && ./install.sh`. Every step is idempotent, so on a machine that is already set up a re-run only applies what changed in the repo:

- `bootstrap.sh` pulls (`--ff-only`) instead of cloning when `~/.dotfiles` exists
- Homebrew, Oh My Zsh and the Command Line Tools are skipped when present, and `brew bundle` installs only what the `Brewfile` added
- Symlinks already pointing at the repo are skipped. Links left by an older clone location, or dangling ones, are repointed. A real file in the way is moved to `<name>.bak` once
- The Dock is reset only while it still looks like the factory Dock (two or more of Apple's stock apps pinned), so apps pinned since are kept. The other macOS defaults are plain writes and safe to repeat
- Claude Code and Antigravity CLI install through their official native installers when their version checks fail; both use `~/.local/bin`, already on the shell PATH. Global npm packages install only when missing, and the VS Code CLI link asks for `sudo` only when it is not already in place
- Launch agents are rewritten and reloaded only when their template changed, and loaded if they are not running

Tinycast settings are the one deliberate overwrite: `07-post-install.sh` imports the repo's plist on every run, so the repo is the source of truth. Export from the machine whose settings you want to keep (the pre-commit hook does this) before updating the others.

## After running install.sh

These steps require human interaction and can't be automated:

- Install **herdr.app**: `curl -fsSL https://releases.herdr.dev/app/install.sh | sh`. It has no Homebrew cask, so the Brewfile cannot carry it. The script installs to `~/Applications`, checksums the download, and leaves an existing `herdr-core` alone; the app self-updates afterwards. Launch it once so it creates `~/.config/herdr-app/`, then re-run `scripts/03-symlinks.sh` to link `keys.json` and `settings.json`
- Install **1Password** and sign in first
- Generate SSH key: `ssh-keygen -t ed25519 -C "your@email.com"` and add to GitHub
- Write `~/.gitconfig.local` with your name, email, and the two signing paths. The tracked `home/.gitconfig` turns SSH commit signing on for everyone but deliberately holds no absolute path, so `commit.gpgsign = true` fails every commit until this file exists:

  ```ini
  [user]
  	name = Your Name
  	email = your@email.com
  	signingkey = /Users/you/.ssh/github_ed25519.pub
  [gpg "ssh"]
  	allowedSignersFile = /Users/you/.ssh/allowed_signers
  ```

  `allowed_signers` is a file you write, one `email key-type key` line per identity you trust, and it is what makes `git log --show-signature` say *Good signature* rather than *No principal matched*.
- Run `gh auth login`
- Run `atuin login` (optional, for cross-machine history sync)
- Launch Tinycast. Its hotkeys and aliases are restored by the installer, but grant it Accessibility access so the hyper key works
- Grant your terminal **App Management** access (System Settings → Privacy & Security → App Management) if `brew bundle` failed on a cask with `chgrp: … Operation not permitted`. macOS blocks one app from modifying another's bundle and `sudo` does not bypass it, so adopting an app installed by hand fails every time. Delete the app and let Homebrew install it fresh, or grant the permission and keep future `brew upgrade --cask` working.

## Aliases

Only things that have to live in the shell. Standalone commands are [CLI tools](#cli-tools); run `tools` to list them.

### Git

| Alias | Command |
|---|---|
| `g` | git |
| `gs` | git status |
| `ga` | git add |
| `gaa` | git add . |
| `gcm` | git commit -m |
| `gp` | git push |
| `gco` | git checkout |
| `gcb` | git checkout -b |
| `gbd` | git branch -d |
| `gl` | Git log graph (last 20) |
| `gll` | Git log graph (all branches) |

### CLI Replacements

| Alias | Replaces |
|---|---|
| `cat` | bat (syntax highlighted) |
| `f` | fd (faster find) |
| `ls` | eza (icons, dirs first) |
| `ll` | eza long view with git status |
| `lt` | eza tree view (2 levels) |

### Projects

| Alias | Command |
|---|---|
| `proj` | Fuzzy-jump to a project and open in VS Code |

### GitHub

| Alias | Command |
|---|---|
| `prs` | Open gh-dash PR dashboard |

### Dotfiles

| Alias | Command |
|---|---|
| `zreload` | Reload zsh config |

### Misc

| Alias | Command |
|---|---|
| `code` | Open VS Code in a new window |

## CLI Tools

| Tool | Description |
|---|---|
| `atuin` | Shell history with search and optional sync |
| `agy` | Antigravity CLI, installed by `07-post-install.sh` using the official installer |
| `bat` | `cat` with syntax highlighting |
| `btop` | Resource monitor (CPU, memory, processes) |
| `chai` | Sync AI agent config across platforms. `charliesbot/tap`, not the unrelated `chai` cask |
| `cloudflared` | Cloudflare tunnel client |
| `eza` | Modern `ls` with icons and git status |
| `fd` | Faster `find` |
| `ffmpeg` | Audio/video processing |
| `ffmpeg@7` | ffmpeg 7, force-linked over 8. `ffmpeg` on `PATH` is this one |
| `fzf` | Fuzzy finder (used by proj, atuin, zsh history) |
| `gh` | GitHub CLI |
| `herdr` | [herdr](https://herdr.dev), agent multiplexer that owns terminal tabs, panes, and workspaces |
| `git-delta` | Syntax-highlighted git diffs |
| `imagemagick` | Image processing |
| `jq` | JSON processor |
| `just` | Task runner (used in dotCMS project) |
| `mise` | Version manager for Node, Python, Java |
| `mkcert` | Local SSL certificates |
| `mole` | Deep clean and optimize your Mac ([mole.fit](https://mole.fit)) |
| `opencode` | AI coding agent for the terminal |
| `poppler` | PDF rendering, used by terminal file previews |
| `railway` | Railway CLI, deploys and service management |
| `ripgrep` | Fast grep replacement |
| `starship` | Cross-shell prompt |
| `ttt` | [TTT](https://tttedit.dev/), terminal editor with per-folder tab restoration |
| `zoxide` | Smart `cd` replacement |

### Apps (Casks)

| App | Description |
|---|---|
| `1password-cli` | 1Password CLI |
| `omniwm` | Tiling window manager, drives the desktop layout |
| `codex` | OpenAI Codex CLI |
| `google-chrome` | Browser, two profiles: Work and personal |
| `orbstack` | Lightweight Docker alternative |
| `tinycast` | Command launcher, hotkeys, and clipboard history |
| `slack` | Chat |
| `visual-studio-code` | Code editor |
| `warp` | Terminal, tiles into whichever workspace has focus |

## Desktop

The desktop is [OmniWM](https://omniwm.app/), configured in [`home/.config/omniwm/settings.luau`](home/.config/omniwm/settings.luau), set up to behave as much like Omarchy/Hyprland as macOS allows. It replaced AeroSpace, and the port kept the same keys and habits wherever OmniWM has an equivalent. It needs macOS 26+ on Apple Silicon.

**Workspaces are mostly generic contexts.** Five daily apps have a home workspace, but it is a soft default: an app rule places only its *first* window, when none is open. Every later window opens on whichever workspace has focus, and a window you move stays moved. Everything else is unassigned.

OmniWM's workspaces are declared rather than created on demand: `1`…`9` are listed in `settings.luau`, all on the main display, so `Ctrl` + any digit always has somewhere to go.

### Tiling

Workspaces default to OmniWM's **Niri** layout, a scrolling strip of columns. Every new window gets its own column, half the screen wide, and nothing already open is resized: with more than two columns the strip scrolls, and the ones that do not fit sit off the edge until you focus them. `Ctrl+Shift` + `←` / `→` toward a neighbouring column stacks the window into it; the same keys pull it back out.

`Ctrl+Shift` + `/` flips a workspace to **Dwindle**, OmniWM's Hyprland-style BSP and the closest match to AeroSpace's `tiles`, and back. Dwindle keeps every window on screen by splitting the focused tile, always side by side (`dwindle.smartSplit = false` with `dwindle.splitWidthMultiplier = 0.2`). The choice is per workspace and is saved: the key writes that workspace's `layoutType` back into `settings.luau`, which is why the workspaces there are plain tables and not built by a helper.

`Ctrl+Shift` + `-` / `=` resize in both layouts: in Niri they change the focused column's width by a tenth of the screen, in Dwindle they shrink or grow the focused tile. The two layouts have separate resize commands, so the keys are bound in [`init.luau`](home/.config/omniwm/init.luau), which picks the one that applies. `Ctrl+Shift` + `j` (flip split) is a Dwindle command and does nothing on a Niri workspace.

Gaps are 6pt, uniform inside and out. Animations are off to keep latency at AeroSpace's level.

Grouping is done by moving: `Ctrl+Shift` + an arrow toward a neighbouring tile joins it, and the tile becomes a tab group with a clickable rail. Pressing the same direction again on a grouped window pulls it back out. That replaces AeroSpace's `join-with left` on `Ctrl+Shift` + `g`, which is no longer bound.

**There is a focus border now**, which AeroSpace never had: 3pt, OmniWM's default colour. Set `borders.enabled = false` to go back.

Focus-follows-mouse stays off, as does moving the cursor to the focused window. The second was tried under AeroSpace and removed: a transient window that appears, takes focus and vanishes drags the cursor across the screen and leaves it there.

The workspace bar is off. OmniWM's default bar overlaps the menu bar and covers app menus. Flip `workspaceBar.enabled` to try it.

### Navigation

**`Ctrl` is the modifier**, split by modifier depth. Each key keeps one job:

| Key | Belongs to |
|---|---|
| `Ctrl` + arrows/digits | Window navigation |
| `Ctrl+Shift` | Window manipulation |
| `Option` | Text navigation. Option+←/→ word jump is untouched |
| `Ctrl` + letter | Terminal. `ctrl-a`, `ctrl-c`, `ctrl-d`, `ctrl-r`, `ctrl-w` untouched |
| `Cmd` | macOS and app shortcuts |

OmniWM's own defaults live on `Option`, which would take back word navigation and `Option`+digit characters. Supplying a `hotkeys` list replaces them outright: every action not listed in `settings.luau` is unassigned.

| Keys | Action |
|---|---|
| `Ctrl` + arrows | Focus left / down / up / right |
| `Ctrl+Shift` + arrows | Move the focused window; toward a neighbour, join it as a group |
| `Ctrl` + `1`…`9` | Switch to a workspace; press again to bounce back |
| `Ctrl+Shift` + `1`…`9` | Send the focused window to a workspace, without following it |
| `Ctrl+Shift` + `,` / `.` | Send the focused window to the previous / next workspace |
| `Ctrl+Shift` + `[` / `]` | Previous / next workspace, wrapping |
| `Ctrl+Shift` + `b` | Former workspace (back and forth) |
| `Ctrl+Shift` + `f` | Fullscreen the focused window, and back |
| `Ctrl+Shift` + `t` | Pop the focused window out of tiling into floating, and back |
| `Ctrl+Shift` + `j` | Flip the split between side-by-side and stacked (Dwindle only) |
| `Ctrl+Shift` + `-` / `=` | Shrink / grow the focused window; in Niri, the column's width |
| `Ctrl+Shift` + `\` | Balance every window to equal size |
| `Ctrl+Shift` + `/` | Switch the workspace between Niri (default) and Dwindle |
| `Ctrl+Shift` + `o` | Overview: every workspace and its windows on one screen |
| `Ctrl+Shift` + `r` | Reorganize: send every window back to its home workspace |
| `Ctrl+Shift` + `e` | Pause all OmniWM shortcuts, and resume (see below) |

Brackets take *you* to a workspace; `,` / `.` take the *window* there. Plain `Ctrl+[` is the ESC control character, which is why the cycling keys are bound only with Shift.

Dropped from the AeroSpace layout because OmniWM has no equivalent: `Ctrl+Shift` + `g` (join-with left, now done by moving) and the `Ctrl+Shift` + `;` service mode (OmniWM reloads on save).

#### The macOS shortcuts this collides with

System Settings → Keyboard → Keyboard Shortcuts → **Mission Control** owns several `Ctrl` combinations, and system shortcuts win over app-registered ones. These must be off, and `scripts/06-macos.sh` turns them off:

| Shortcut | Needed for |
|---|---|
| `Ctrl+←` / `Ctrl+→` (move a space) | focus left/right |
| `Ctrl+↑` (Mission Control) / `Ctrl+↓` (App windows) | focus up/down |
| **`Ctrl+Shift+←` / `Ctrl+Shift+→`** | move window left/right |
| `Ctrl+1`…`Ctrl+9` (Switch to Desktop N) | workspace switching |

The `Shift` variants of "Move left/right a space" are a separate pair of checkboxes from the plain ones and are easy to miss.

#### Why not Option, Caps, or Hyper

Plain `Option` was the modifier first, and it cost `Option`+←/→ word navigation, which is used constantly. Caps Lock via a launcher's Hyper Key came next, but a Hyper of all four modifiers leaves no second chord level, so moves had to go into a toggled mode. `Ctrl` has neither problem: `Shift` is free, so move is a plain chord, and the terminal keeps its control characters because plain `Ctrl` is confined to arrows and digits.

### Window rules

| App | Rule | Why |
|---|---|---|
| Calendar | workspace `1` | Home workspace |
| Slack | workspace `2`, `tile` | Home workspace. macOS reports a huddle as a utility panel, which would float; tiling keeps it beside the channel |
| Herdr | workspace `3` | Home workspace |
| Chrome, title ends `Freddy (dotcms.com)` | workspace `4` | Work profile |
| Chrome, title ends `Chrome - Freddy` | workspace `5` | Personal profile |
| MacWhisper | `tile` | Reported as a panel too, but tiles fine |
| System Settings, 1Password | `float` | Glanced at, not worked in |
| Cap, krisp | `float` | Recording overlay and mic widget: controls, not windows |

A workspace rule places an app's first window only, when the app has none open. OmniWM never moves a window it already manages on its own; `omniwmctl rule apply --window <id>` (or `--pid <pid>`, or `--focused`) is the explicit way to send a stray home.

`Ctrl+Shift` + `r` does that for every open window at once. It is the replacement for the old `restore-layout` script, and lives in [`home/.config/omniwm/init.luau`](home/.config/omniwm/init.luau) because a binding that runs a function cannot go in `settings.luau`. It only moves windows: a window with no rule stays put, and an app that is not running is not launched.

`general.restoreReopenedAppWindows` is on: quit an app and reopen it within two minutes and its windows go back where they were, even over a workspace rule. Placement also survives an OmniWM restart or reboot. It is kept in `~/.local/state/omniwm`.

Supplying `appRules` replaces OmniWM's 13 shipped rules, which only set minimum sizes for apps like Chrome and Safari. Add them back from **Settings → App Rules** if a window misbehaves when shrunk.

#### Chrome profiles

One Chrome process serves both profiles, so the title is the only thing that tells them apart. Once more than one profile is running, Chrome appends the profile name:

```
… - Google Chrome - Freddy              → the Default profile
… - Google Chrome - Freddy (dotcms.com) → Profile 1
```

Anchor the pattern, because bare `Freddy` is a prefix of `Freddy (dotcms.com)`. Renaming a Chrome profile silently breaks it, and with one profile running Chrome drops the suffix entirely. Chrome also sets the suffix a moment *after* the window appears, so a fresh Chrome window can miss its rule and open where you are. Focus it and run `omniwmctl rule apply` once the title has settled.

### Turning it off

`Ctrl+Shift` + `e` pauses every OmniWM shortcut and hands the keys to the focused app; the border turns amber while paused. Useful for screen sharing, remote desktops, or an app that fights the window manager. Unlike AeroSpace's `enable toggle`, the same key resumes. Windows stay tiled while paused.

### Seeing what is where

`Ctrl+Shift` + `o` opens OmniWM's Overview, every workspace and its windows on one screen. From the shell, run `workspaces`, an alias for `omniwmctl query windows --format table` defined in [`home/.config/zsh/aliases.zsh`](home/.config/zsh/aliases.zsh).

### Monitors

Every workspace is assigned to the `main` display, so behaviour is identical on the MacBook screen alone and with an external monitor attached. That is what stops a workspace turning up on a monitor you did not expect. The non-main display holds nothing. Change a workspace's `monitorAssignment` to `secondary` to spread out.

OmniWM requires **System Settings → Desktop & Dock → Displays have separate Spaces** to be on. That is the macOS default.

### Changing things

Giving an app a home workspace is an `assignToWorkspace` rule in `settings.luau`.

Find a bundle ID with:

```bash
osascript -e 'id of app "Slack"'
```

`settings.luau` reloads on save, and the Settings window edits the same file through the symlink. A typo rejects the whole file: OmniWM keeps the last working settings and shows the file and line. For editor completion, point luau-lsp at `~/.config/omniwm/omniwm-config.d.luau`, which OmniWM writes at launch.

OmniWM needs **Accessibility** and **Input Monitoring** (System Settings → Privacy & Security) before it can move windows or see its hotkeys.

## TTT

Launch `ttt .` from a project. `EDITOR` and `VISUAL` use `ttt --new-window` so Git and other terminal tools wait until editing finishes. [`keybindings.json`](home/.config/ttt/keybindings.json) adapts Herdr's terminal sequences to TTT, and [`settings.json`](home/.config/ttt/settings.json) enables per-folder restoration of open files, cursors, and split layouts. The normal symlink installer installs both files; runtime state and saved sessions stay local.

| Shortcut | Action |
|---|---|
| `Option+←/→` | Move by word |
| `Option+Shift+←/→` | Select by word |
| `Cmd+Option+↑/↓` | Add a cursor above/below |
| `Cmd+Backspace` | Delete the whole line |
| `Option+Backspace` | Delete the previous word |
| `Ctrl+Space` | Autocomplete |
| `Ctrl+K`, then `W` | Close the file tab |

Herdr sends `Cmd+Option+↑/↓` as TTT's existing `Alt+Shift+↑/↓` shortcuts while a terminal has focus, replacing vertical pane focus there. It sends `Cmd+Backspace` as `Ctrl+U` and `Option+Backspace` as `Ctrl+W`; TTT maps those to line and word deletion, with autocomplete and file-tab closing moved to the shortcuts above. The File menu stays on `F10`, leaving `Alt+F` available for word movement. Sidebar resizing has no keyboard binding, leaving `Option+Shift+←/→` available for word selection.

Restart TTT after changing keybindings. After editing settings manually, run **Reload Settings** from `Ctrl+P` before making further settings changes or closing the editor. Reopen the same folder with `ttt .` to restore its saved tabs. TTT 1.13.0 clears selections when moving multiple cursors with Shift+arrows; that behavior needs an upstream code fix.

## Previous terminal editor

The former Fresh setup is documented in [the archive](docs/fresh-editor-archive.md).

## Terminal

[herdr.app](https://herdr.dev/) is the terminal. Not a multiplexer inside one — the app draws its own terminals, spaces, tabs and panes, and there is no emulator under it.

This replaced a two-program stack. herdr ships as **two separate products**: the **TUI**, a multiplexer that ran inside a terminal emulator and was configured by `~/.config/herdr/config.toml`, and the **app**, a native window that runs terminals through a background server called herdr-core. They share a name and nothing else — not agents, not config format, not a plugin API. Ghostty hosted the TUI; both are gone, and [`docs/herdr-tui-archive.md`](docs/herdr-tui-archive.md) keeps their config verbatim.

Collapsing to one program also collapsed the keyboard problem. Four programs used to want the same modifiers, and keeping them apart was a running audit: add a binding, find what it broke, move it. Now:

| Layer | Owns |
|---|---|
| OmniWM | `ctrl+arrows`, `ctrl+digits`, `ctrl+shift+*` |
| TTT | `ctrl+letter`, `alt+letter`, `alt+shift+*` |
| herdr.app | all of `cmd+*`, including `cmd+alt+*` |
| Tinycast | Caps Lock, as a `⌃⌥⇧⌘` hyper key |

TTT uses its Control-based keymap for editing. Herdr owns Command shortcuts and translates selected terminal chords into sequences TTT understands, including word navigation, line deletion, and adding cursors. Those translations are documented in [TTT](#ttt) and tracked in the two programs’ keybinding files.

`keys` prints this map and every chord under it at any prompt. `keys herdr` narrows to one layer; `keys cmd+alt` searches all of them.

### Config

`~/.config/herdr-app/` **is** the app's interface, as files. It redraws from them within a second of a change, and if a file is invalid it keeps the last good version and writes why to `<name>.error`. Two files are the person's and are tracked here:

- [`home/.config/herdr-app/keys.json`](home/.config/herdr-app/keys.json) — what every key does
- [`home/.config/herdr-app/settings.json`](home/.config/herdr-app/settings.json) — zoom and sounds

Everything else in that folder is the app's: `layouts/`, `mods/`, `themes/`, `icons/`, plus bookkeeping it rewrites on every start. Those are deliberately **not** tracked, because the app owns them and rewrites them in place.

`AGENTS.md` in that folder is the real reference — 900-odd lines, regenerated on every start so it matches the installed version, and more accurate than the website. It documents the command list, the layout format, and the mod API (mods are JavaScript against GPUI, not HTML). `herdr-app commands` prints every command with its arguments.

**`ctrl-alt-shift-escape` is the escape hatch.** It sets the layout and `keys.json` aside as `*.reset-<time>` and returns to the default layout. Nothing can rebind it, which makes a broken keymap recoverable without a terminal.

### Keys

The app's shipped keymap is kept as it is, with the terminal adjustments below. `⌘⇧P` opens the command palette, which lists every command with its key, so the full list never needs writing down.

| Key | Does |
|---|---|
| `⌘T` / `⌘W` | New / close tab |
| `⌘1`…`9` | Select tab |
| `⌘⇧[` / `⌘⇧]` | Previous / next tab |
| `⌘N` | New space |
| `⌘⌥[` / `⌘⌥]` | Previous / next space |
| `⌘D` / `⌘⇧D` | Split right / down |
| `⌘⇧W` / `⌘⇧⏎` | Close / zoom pane |
| `⌘⌥` + arrows | Focus pane; ↑/↓ add cursors while a terminal has focus |
| `⌘⌥⇧` + arrows | Swap pane |
| `⌘[` / `⌘]` | Previous / next agent |
| `⌘B` / `⌘P` / `⌘⇧P` | Sidebar, picker, command palette |
| `F2` / `⇧F2` | Rename tab / space |

**`ctrl-1`…`ctrl-9` were removed.** The app ships them as `space.select:1`…`9`, but the window manager registers `Ctrl`+digits as system hotkeys and wins before herdr sees the key, so they were bindings that could never fire. Spaces are reachable on `⌘⌥[` / `⌘⌥]` and through the picker.

**Five navigation and scrollback `terminal` bindings send escape sequences** instead of running a command, which is the same job Ghostty's `keybind = cmd+left=csi:H` used to do. TTT's additional cursor bindings are described [above](#ttt):

```json
"terminal": {
  "cmd-k":           "send:\u001b[26~",
  "cmd-left":        "send:\u001b[H",
  "cmd-right":       "send:\u001b[F",
  "cmd-shift-left":  "send:\u001b[1;2H",
  "cmd-shift-right": "send:\u001b[1;2F"
}
```

`⌘←/→` become Home/End, and `⌘⇧←/→` become their shifted variants, so terminal editors receive navigation keys rather than Control-letter commands. `⌘K` becomes F14 because the shell handles clearing its own scrollback; [`.zshrc`](home/.zshrc) binds F14 and Home/End accordingly.

`⌥←/→` and `⌥⌫` use the app’s default `esc b` / `esc f` / `⌃W` sequences. TTT maps those to word movement and word deletion; `⌘⌫` arrives as `⌃U` and deletes the whole line.

### Agent sessions survive a reboot

herdr.app already brings the layout back after a reboot: spaces, tabs and panes return, and each lost terminal comes back at the same address as a shell in its last folder. What it never does is re-run the original command, so every Claude Code and Codex session is gone. [`herdr-sessions`](home/.local/bin/herdr-sessions) fills that gap.

A launch agent ([`launchd/com.fmontes.herdr-sessions.plist`](launchd/com.fmontes.herdr-sessions.plist)) runs `herdr-sessions tick` every 60 seconds. Each tick records every live agent terminal: its address, launch command, folder and session ID. Claude Code's session comes from `~/.claude/sessions/<pid>.json`, Codex's from the rollout file a `codex` process holds open for that folder.

The snapshot is stamped with the machine's boot time. When a tick finds one from an earlier boot, it sets it aside as pending, and once herdr is open again it types `cd <folder> && claude --resume <id>` (or `codex resume <id>`) into each recovered shell. Agents come back in their own panes within a minute of opening herdr.

- It never starts herdr-core itself. With herdr closed a tick does nothing
- It only types into a terminal that is still a plain shell. A terminal already running something is skipped, a closed one is dropped, and one that has not come back after 15 minutes is given up on
- Launch flags such as `--model` are kept. A worker's original brief is dropped, so a resumed worker is not handed its task a second time
- Two Codex sessions in the same folder cannot be told apart, so both resume the most recent one
- A logout without a reboot is not detected. Run `herdr-sessions restore --from snapshot` by hand

```
herdr-sessions status              what is saved, and anything pending
herdr-sessions restore --dry-run   print the commands a restore would type
herdr-sessions snapshot            save now instead of waiting for the next tick
```

It logs to `~/.local/state/herdr-sessions/log.txt`. The plist is a template with `__HOME__` in place of the user's path, so [`scripts/08-launchd.sh`](scripts/08-launchd.sh) renders it into `~/Library/LaunchAgents` instead of symlinking it.

### What the herdr TUI took with it

The TUI had a plugin API and a CLI (`herdr pane`, `herdr workspace report-metadata`, `herdr notification show`). herdr.app has neither, so six tools and two plugins built on them were deleted rather than left as dead code: `editor` and `annotate` (toggled a Fresh or plannotator tab), `pr-open`, `herdr-pane`, `label-agents` (summarised each agent's task into a sidebar label), `pr-watch` with its LaunchAgent template, and the `herdr-plugins/` directory holding `pr-refresh` and `agent-labels`.

[`docs/herdr-tui-archive.md`](docs/herdr-tui-archive.md) has the config they worked against, and git has the tools themselves. Rebuilding any of them against herdr.app means writing a **mod** or calling `herdr-app do <command>` from a script — `terminal.open {argv, folder, place, name}` covers most of what `editor` and `annotate` did, and the sidebar labelling would now be a mod rather than reported metadata.

The plugins that came from other people — annotate, reviewr, automatic-rename — are not installed any more either. herdr.app has its own mods, which are a different thing entirely.

## Warp

Warp is still installed but no longer the daily terminal. It has no home workspace. Its config is tracked anyway, because rebuilding those agent permission lists by hand would be miserable:

- [`home/.warp/settings.toml`](home/.warp/settings.toml): agent execution profiles and command denylist, the secret-redaction regexes, appearance, the `Ctrl+'` dedicated-window hotkey
- [`home/.warp/tab_configs/startup_config.toml`](home/.warp/tab_configs/startup_config.toml): what a new tab opens with

`~/.warp/remote-server/` is deliberately left alone: it is a 300 MB bundled binary plus SQLite state, not config. `is_settings_sync_enabled = true` means Warp also syncs settings to its own account, so the cloud copy can win. If a setting mysteriously reverts, that is why.

## Tinycast

[Tinycast](https://github.com/abue-ammar/tinycast) is the launcher, and it also owns the Caps Lock hyper key. Its settings live in a cfprefsd-managed plist, which cannot be symlinked (the app rewrites it from memory) so they are exported into the repo instead:

```bash
./scripts/tinycast-export.sh   # after changing hotkeys, aliases, or custom commands
```

A `pre-commit` hook in [`.githooks/`](.githooks/) runs that for you and stages the result, so hotkey changes travel without being remembered. It never blocks a commit. On a machine with no Tinycast the export bails and the tracked copy is left alone. `install.sh` points `core.hooksPath` at the directory; in an existing clone, run `git config core.hooksPath .githooks` once.

`07-post-install.sh` imports the result with `defaults import` on a new machine, before Tinycast first launches. Window positions, file bookmarks, and calendar UUIDs are stripped on export; hotkeys, launcher aliases, custom commands, and the hyper key travel.

## CLI tools

Standalone commands live in [`home/.local/bin/`](home/.local/bin/) and are symlinked onto `PATH` by `03-symlinks.sh`. Run `tools` to see what is installed:

```
$ tools
Tools (~/.dotfiles/home/.local/bin)
  aliases            show the shell aliases and functions this machine defines.
  dotfiles           open the dotfiles repo in a new editor window.
  gcleanbranches     delete local branches whose remote is gone.
  keys               show the keyboard cheatsheet for this machine.
  ...
Also on PATH here, installed elsewhere: claude herdr-reviewr test-sdk yellit
```

`tools` resolves each symlink and only claims the ones pointing into this repo, so anything a native installer drops into `~/.local/bin` is listed separately rather than mixed in.

### Adding one

```bash
new-tool my-thing "what it does"
```

That writes the script, makes it executable, and symlinks it so it works immediately, with no installer re-run. The convention it scaffolds:

- `#!/usr/bin/env bash` and `set -euo pipefail`
- line 3 is `# <name> — <one-line description>`, which is what `tools` reads, so documenting a tool and registering it are the same act
- `--help` prints the header block

### What stays a shell function

A script runs in a child process, so anything that has to change the *calling* shell cannot be a tool. That is `proj` (it `cd`s) and `zreload` (it sources `.zshrc`). Plain aliases stay too. `gs` as a script would be slower and lose completion.

### When a tool outgrows this

Small, personal, bash, machine-shaped tools belong here. A tool that needs dependencies, a build step, tests, or its own versioning, or that someone else would install on its own, gets its own repo and a real distribution channel, then comes back as a line in the `Brewfile` or the npm list in `07-post-install.sh`. That is how `chai` and `yellit` already work.

## AI

All AI agent config lives in [`ai/`](ai/) as a single source of truth:

- [`ai/instructions/`](ai/instructions/): shared instructions (`AGENTS.md`)
- [`ai/skills/`](ai/skills/): [agent skills](https://docs.claude.com/en/docs/claude-code/skills) (one folder per skill)

### Syncing with chai

I author the config once and let [**chai**](https://github.com/charliesbot/chai) distribute it to every agent platform (Claude, Codex, Droid, OpenCode, and Antigravity) instead of hand-maintaining each one's config files. The manifest lives in [`home/chai.toml`](home/chai.toml) (symlinked to `~/chai.toml`).

`install.sh` runs `chai update && chai sync` for you, so a fresh machine is ready with no extra steps. Afterwards, the loop for changes is:

```bash
# 1. Edit the source of truth
ttt ai/instructions/AGENTS.md          # or add a skill under ai/

# 2. Distribute to every platform listed in chai.toml
chai update   # clone/pull any external deps first (skills from other repos, etc.)
chai sync     # copy instructions and skills into each platform's config dir
```

`chai sync` uses hash-based dirty detection: if an agent edited its copy, it prompts before overwriting. Add `--dry-run` to preview changes or `--force` to skip the dirty check. Because `ai/` is the only place you edit, every machine and every agent stays in sync from one commit.

Skills can also come from other people's repos. Declare them under `[deps]` in `chai.toml`. `chai update` clones each to `~/.chai/deps/`, and `[skills]` paths reference them with `@name`. Current external skills: [impeccable](https://github.com/pbakaus/impeccable), [frontend-slides](https://github.com/zarazhangrui/frontend-slides), and [dev-browser](https://github.com/sawyerhood/dev-browser).

### Installing a single skill elsewhere

The skills are also installable standalone in any project, without chai:

```bash
npx skills add https://github.com/fmontes/dotfiles/tree/main/ai --skill <skill-name>
```

See the [skills README](ai/skills/README.md) for the full list.

## Structure

```
dotfiles/
├── Brewfile                  # Homebrew packages and casks
├── bootstrap.sh              # Remote entry point (curl | bash)
├── install.sh                # Local installer
├── scripts/                  # Individual setup steps, each safe to re-run
├── launchd/                  # Launch agent templates, rendered by 08-launchd.sh
├── docs/                     # Reference notes, including the keybinding archive
├── .githooks/                # pre-commit: re-exports Tinycast settings
├── ai/                       # AI tooling
│   ├── skills/               # Agent skills (any agentic harness)
│   ├── instructions/         # Reusable prompt instructions
└── home/                     # Dotfiles (mirrored to ~/)
    ├── .zshrc
    ├── .gitconfig
    ├── chai.toml             # AI config sync manifest (~/chai.toml)
    ├── .local/bin/          # Standalone commands, run `tools` to list them
    │   ├── herdr-sessions    # Resume herdr's agent sessions after a reboot
    │   ├── keys              # Keyboard cheatsheet across all four layers
    │   ├── new-tool          # Scaffold a new one
    │   └── tools             # List what is installed
    ├── .warp/
    │   ├── settings.toml     # Agent profiles, redaction, appearance
    │   └── tab_configs/      # What a new tab opens with
    └── .config/
        ├── omniwm/
        │   ├── settings.luau  # Tiling, window rules, keys
        │   └── init.luau      # Scripted bindings (reorganize, resize)
        ├── fresh/           # Legacy Fresh configuration
        ├── ttt/
        │   ├── keybindings.json
        │   └── settings.json
        ├── herdr-app/
        │   ├── keys.json     # What every key does
        │   └── settings.json # Zoom and sounds
        ├── tinycast/
        │   └── com.tinycast.app.plist  # Exported, imported by post-install
        ├── zsh/
        │   └── aliases.zsh   # Git + misc aliases
        └── starship.toml     # Starship prompt config
```

## Keeping Brewfile up to date

```bash
brew bundle dump --brews --casks --force --file=~/.dotfiles/Brewfile
```

Run this before committing whenever you install new tools.
