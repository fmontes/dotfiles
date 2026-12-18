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

-- ── Resize: Ctrl + Shift + - / = ────────────────────────────────────────────
-- One pair of keys for both layouts. Niri and Dwindle have separate resize
-- commands and each ignores the other's, so look up the focused workspace's
-- layout and send the one that applies. In Niri this changes the width of the
-- focused column by a tenth of the screen.
local NIRI_STEP = "10%"

local function resize(operation: "grow" | "shrink")
    local niriChange = (if operation == "grow" then "+" else "-") .. NIRI_STEP
    return function(context)
        -- `placement` names the workspace a new window would land on, which
        -- is the one you are looking at. Matching on the `focused` flag alone
        -- found no workspace, so check every marker of "the current one".
        local here = context.placement and context.placement.workspace
        local layout = nil
        for _, workspace in context.workspaces or {} do
            if workspace.focused or workspace.current or workspace.id == here or workspace.name == here then
                layout = workspace.layout
            end
        end
        -- Niri is the default layout, so treat "unknown" as Niri.
        if layout == "dwindle" then
            omniwm.dispatch(omniwm.cmd.resizeFocused(operation))
        else
            omniwm.dispatch(omniwm.cmd.setContainerPrimarySpan(niriChange))
        end
    end
end

omniwm.keymap.set("Control+Shift+Minus", resize("shrink"), { label = "Shrink window", reads = { "workspaces", "placement", "details" }, repeatWhileHeld = true })
omniwm.keymap.set("Control+Shift+Equal", resize("grow"), { label = "Grow window", reads = { "workspaces", "placement", "details" }, repeatWhileHeld = true })
