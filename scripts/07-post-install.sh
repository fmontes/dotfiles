#!/usr/bin/env zsh

# ─── gh-dash extension ───────────────────────────────────────────────────────
if command -v gh &>/dev/null; then
  echo "Installing gh-dash extension..."
  gh extension install dlvhdr/gh-dash 2>/dev/null || echo "gh-dash already installed or gh not authenticated yet"
fi

# ─── Claude Code (native installer) ──────────────────────────────────────────
# Use the official native installer rather than the npm package — the npm
# global install can skip the platform-native binary (--ignore-scripts /
# --omit=optional), leaving a `claude` on PATH that exists but won't run.
# Native installers use ~/.local/bin, which this script's PATH may not include
# yet — add it so the Claude Code and Antigravity checks work here.
export PATH="$HOME/.local/bin:$PATH"
# Test that it actually runs, not just that it's present, so a broken npm
# install gets replaced.
if claude --version &>/dev/null; then
  echo "Claude Code already installed."
else
  echo "Installing Claude Code..."
  curl -fsSL https://claude.ai/install.sh | bash || echo "Claude Code install failed — run 'curl -fsSL https://claude.ai/install.sh | bash' manually."
  if claude --version &>/dev/null; then
    echo "Claude Code ready."
  else
    echo "Claude Code still not runnable — check ~/.local/bin/claude manually."
  fi
fi

# ─── Antigravity CLI (native installer) ──────────────────────────────────────
if agy --version &>/dev/null; then
  echo "Antigravity CLI already installed."
else
  echo "Installing Antigravity CLI..."
  (set -o pipefail; curl -fsSL https://antigravity.google/cli/install.sh | bash) || echo "Antigravity CLI install failed — run 'curl -fsSL https://antigravity.google/cli/install.sh | bash' manually."
  if agy --version &>/dev/null; then
    echo "Antigravity CLI ready."
  else
    echo "Antigravity CLI still not runnable — check ~/.local/bin/agy manually."
  fi
fi

# ─── herdr.app ───────────────────────────────────────────────────────────────
# herdr.app has no Homebrew cask, so nothing here can install it. Its own
# installer puts it in ~/Applications; dragging the DMG puts it in
# /Applications. Both are real, so check both. It updates itself after that.
# Its config (keys.json, settings.json) is symlinked from this repo like the
# rest, which only works once the app has created the folder.
if [[ -d /Applications/herdr.app || -d /Applications/Herdr.app || -d "$HOME/Applications/Herdr.app" ]]; then
  echo "herdr.app installed."
else
  echo "herdr.app missing — install with 'curl -fsSL https://releases.herdr.dev/app/install.sh | sh', launch it once, then re-run 03-symlinks.sh."
fi

# ─── Global npm packages ─────────────────────────────────────────────────────
if command -v npm &>/dev/null; then
  # Only the missing ones, so a re-run on a set-up machine is a no-op.
  missing=()
  for pkg in @angular/cli @fmontes/md2clip dev-browser yarn; do
    npm ls -g --depth=0 "$pkg" &>/dev/null || missing+=("$pkg")
  done
  if (( ${#missing} )); then
    echo "Installing global npm packages: ${missing[*]}"
    npm install -g "${missing[@]}"
  else
    echo "Global npm packages already installed."
  fi
else
  echo "npm not available yet — skipping global packages. Run manually after mise sets up Node."
fi

# ─── chai: sync AI agent config to all platforms ─────────────────────────────
# Distributes ai/instructions and ai/skills (plus external deps
# declared in chai.toml) to every configured agent platform.
if command -v chai &>/dev/null; then
  echo "Syncing AI agent config with chai..."
  chai update || echo "chai update failed — run 'chai update' manually."
  chai sync   || echo "chai sync failed — run 'chai sync' manually."
else
  echo "chai not available yet — run 'chai update && chai sync' after Homebrew finishes."
fi

# ─── Tinycast settings ───────────────────────────────────────────────────────
# Hotkeys, the Caps Lock hyper key, launcher aliases, and custom commands live
# in a cfprefsd-owned plist, so they are imported rather than symlinked. Do this
# before launching Tinycast for the first time — a running app overwrites the
# domain from memory. Re-capture with scripts/tinycast-export.sh.
tinycast_plist="$HOME/.config/tinycast/com.tinycast.app.plist"
if [[ -f "$tinycast_plist" ]]; then
  if pgrep -qx Tinycast; then
    echo "Tinycast is running — quit it and run 'defaults import com.tinycast.app $tinycast_plist' to restore its settings."
  else
    defaults import com.tinycast.app "$tinycast_plist"
    echo "Tinycast settings imported."
  fi
fi

# ─── pr-refresh plugin ───────────────────────────────────────────────────────
# Local plugin, linked from the repo rather than installed from GitHub. It
# refreshes a workspace's PR status on focus so the sidebar is current when you
# look at it. A newly linked plugin does not receive events until the server
# reloads, which is easy to miss — the link alone looks like it worked.
# ─── Fix .netrc permissions ──────────────────────────────────────────────────
if [[ -f "$HOME/.netrc" ]]; then
  chmod 600 "$HOME/.netrc"
  echo ".netrc permissions fixed."
fi

# ─── OmniWM login item ───────────────────────────────────────────────────────
# settings.luau has no launch-at-login option, so without this the desktop
# comes up untiled after every reboot. The first run asks for permission to
# control System Events; declining only skips this step.
omniwm_app="/Applications/OmniWM.app"
if [[ -d "$omniwm_app" ]]; then
  if osascript -e 'tell application "System Events" to if not (exists login item "OmniWM") then make login item at end with properties {path:"'"$omniwm_app"'", hidden:false}' >/dev/null 2>&1; then
    echo "OmniWM set to launch at login."
  else
    echo "OmniWM login item failed — add it in System Settings > General > Login Items."
  fi
fi

# ─── VS Code CLI symlink ─────────────────────────────────────────────────────
code_bin="/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"
if [[ -f "$code_bin" && "$(readlink /usr/local/bin/code 2>/dev/null)" == "$code_bin" ]]; then
  echo "VS Code CLI already linked."
elif [[ -f "$code_bin" ]]; then
  echo "Setting up VS Code CLI symlink..."
  sudo mkdir -p /usr/local/bin
  if sudo ln -sf "$code_bin" /usr/local/bin/code; then
    echo "VS Code CLI ready."
  else
    echo "VS Code CLI symlink failed."
  fi
fi

# ─── Manual steps ────────────────────────────────────────────────────────────
echo ""
echo "======================================"
echo "  Manual Steps Required"
echo "======================================"
echo ""
echo "1. Install 1Password and sign in"
echo "2. Generate SSH key and add to GitHub:"
echo "   ssh-keygen -t ed25519 -C 'your@email.com'"
echo "   https://github.com/settings/keys"
echo "3. Update name and email in ~/.gitconfig"
echo "4. gh auth login"
echo "5. atuin login  (optional, for cross-machine history sync)"
echo "6. Launch Tinycast and grant it Accessibility access (hotkeys are already restored)"
echo "7. Launch OmniWM and grant it Accessibility and Input Monitoring:"
echo "   System Settings > Privacy & Security > Accessibility / Input Monitoring"
echo "   Without them OmniWM cannot move windows or see its hotkeys."
echo ""
