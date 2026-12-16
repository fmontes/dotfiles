--!strict
-- OmniWM scripted config. settings.luau holds plain settings and the hotkey
-- list; anything that needs a function lives here. A chord bound here wins
-- over the same chord in settings.luau.

-- ── Reorganize: Ctrl + Shift + R ────────────────────────────────────────────
-- Replaces the old restore-layout script. App rules only place an app's first
-- window, so the desktop drifts; this re-runs the rules over every open window
-- and sends each one back to its home workspace. Windows with no rule stay
-- put. It only moves windows: it does not launch an app that is not running.
--
-- It shells out to omniwmctl on purpose. omniwm.dispatch("rule", "apply") can
-- move only one window per callback: the move invalidates the callback's
-- snapshot and the next apply fails with "rule re-evaluation became stale",
-- which pcall cannot catch, and timers cannot be shorter than a second. Each
-- omniwmctl call is its own request, so the loop below has no such limit.
local OMNIWMCTL = "/opt/homebrew/bin/omniwmctl"

local REORGANIZE = OMNIWMCTL
    .. " query windows --fields id --format tsv | /usr/bin/tail -n +2 | /usr/bin/cut -f1"
    .. " | while read -r id; do "
    .. OMNIWMCTL
    .. ' rule apply --window "$id" >/dev/null 2>&1; done'

omniwm.keymap.set("Control+Shift+R", omniwm.act.launch({ "/bin/sh", "-c", REORGANIZE }), { label = "Reorganize windows" })
