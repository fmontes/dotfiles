--!strict
-- OmniWM — Omarchy/Hyprland-style tiling, ported from the old AeroSpace config.
--
-- The goal of the port was "same keys, same habits". Ctrl is still the
-- window-manager modifier and the split is still by modifier depth:
--
--   Ctrl            window navigation  — arrows and numbers only
--   Ctrl + Shift    window manipulation — everything else
--   Option          text navigation — Option+arrow word jump is untouched
--   Cmd             macOS and app shortcuts
--   Ctrl + letter   terminal — ctrl-a, ctrl-c, ctrl-d, ctrl-r, ctrl-w untouched
--
--   Ctrl + arrows          focus         Ctrl+Shift + arrows  move window
--   Ctrl + 1..9            workspace     Ctrl+Shift + 1..9    send window there
--   Ctrl+Shift + , / .     send to prev / next workspace
--   Ctrl+Shift + [ / ]     go to prev / next workspace
--   Ctrl+Shift + b         former workspace
--   Ctrl+Shift + - / =     resize        Ctrl+Shift + j       split orientation
--   Ctrl+Shift + f  fullscreen           Ctrl+Shift + t       float toggle
--   Ctrl+Shift + /  Dwindle <-> Niri     Ctrl+Shift + \       balance sizes
--   Ctrl+Shift + o  overview             Ctrl+Shift + r       reorganize (init.luau)
--   Ctrl+Shift + e  pause / resume all shortcuts
--
-- A supplied `hotkeys` list replaces OmniWM's defaults outright: every action
-- not listed here is unassigned. That is deliberate — OmniWM ships on Option,
-- which would take Option+arrow word navigation and Option+digit characters.
--
-- Runtime state (window placements, clipboard) lives in ~/.local/state/omniwm,
-- not here, so this file stays clean for dotfiles.

local hotkeys = {
    -- ── Focus: plain Ctrl + arrows ──────────────────────────────────────────
    { id = "focus.left", binding = "Control+Left Arrow" },
    { id = "focus.down", binding = "Control+Down Arrow" },
    { id = "focus.up", binding = "Control+Up Arrow" },
    { id = "focus.right", binding = "Control+Right Arrow" },

    -- ── Move: Ctrl + Shift + arrows ─────────────────────────────────────────
    -- In Dwindle, moving toward a neighbour joins it; moving away from an
    -- edge-less side sends the window to that edge at half size. This also
    -- covers what ctrl-shift-g (join-with left) used to do.
    { id = "move.left", binding = "Control+Shift+Left Arrow" },
    { id = "move.down", binding = "Control+Shift+Down Arrow" },
    { id = "move.up", binding = "Control+Shift+Up Arrow" },
    { id = "move.right", binding = "Control+Shift+Right Arrow" },

    -- ── Workspaces ──────────────────────────────────────────────────────────
    -- IDs are zero-based: switchWorkspace.0 is workspace 1.
    { id = "workspaceBackAndForth", binding = "Control+Shift+B" },
    { id = "switchWorkspace.previous", binding = "Control+Shift+Left Bracket" },
    { id = "switchWorkspace.next", binding = "Control+Shift+Right Bracket" },
    { id = "moveWindowToWorkspaceUp", binding = "Control+Shift+Comma" },
    { id = "moveWindowToWorkspaceDown", binding = "Control+Shift+Period" },

    -- ── Window actions ──────────────────────────────────────────────────────
    { id = "toggleFullscreen", binding = "Control+Shift+F" },
    { id = "toggleFocusedWindowFloating", binding = "Control+Shift+T" },
    { id = "toggleSplit", binding = "Control+Shift+J" },
    { id = "resizeFocusedWindow.shrink", binding = "Control+Shift+Minus" },
    { id = "resizeFocusedWindow.grow", binding = "Control+Shift+Equal" },
    { id = "balanceSizes", binding = "Control+Shift+Backslash" },

    -- AeroSpace's accordion has no Dwindle twin. Flipping the workspace to the
    -- Niri scrolling strip is the nearest "too many windows, show me fewer".
    { id = "toggleWorkspaceLayout", binding = "Control+Shift+Slash" },

    -- Escape hatch for screen sharing or an app that fights the WM. Unlike
    -- AeroSpace's `enable toggle`, this one is reversible from the same key.
    { id = "toggleShortcutPause", binding = "Control+Shift+E" },

    -- Every workspace and its windows on one screen.
    { id = "toggleOverview", binding = "Control+Shift+O" },
}

for n = 1, 9 do
    table.insert(hotkeys, { id = `switchWorkspace.{n - 1}`, binding = `Control+{n}` })
    table.insert(hotkeys, { id = `moveToWorkspace.{n - 1}`, binding = `Control+Shift+{n}` })
end

local settings: OmniWMSettings = {
    general = {
        -- Dwindle is the Hyprland-style BSP and the closest match to
        -- AeroSpace's `tiles` + `auto` orientation. Niri is one key away.
        defaultLayoutType = "dwindle",
        -- AeroSpace has no animations; keep it that way for latency.
        animationsEnabled = false,
        -- Pressing the key of the workspace you're on goes back, like
        -- `workspace --auto-back-and-forth`.
        workspaceAutoBackAndForth = true,
        -- Ctrl+Shift+] on workspace 9 lands on 1, and [ on 1 lands on 9.
        workspaceSwitchWrapAround = true,
        -- Needed by omniwmctl, which the `workspaces` alias uses.
        ipcEnabled = true,
        -- Quit and reopen an app within two minutes and its windows go back to
        -- the workspace they were on, even over an assignToWorkspace rule.
        restoreReopenedAppWindows = true,
    },

    focus = {
        followsMouse = false,
        -- AeroSpace kept its focus on a display at the edge (`--boundaries-action
        -- stop`); with every workspace on main there is nothing to cross into.
        crossesMonitorAtEdge = false,
        moveCrossesMonitorAtEdge = false,
    },

    -- Small and uniform, same as before: 6 inside, 6 outside.
    gaps = {
        size = 6,
        outer = { left = 6, right = 6, top = 6, bottom = 6 },
    },

    dwindle = {
        -- Every new window opens as a column beside the focused one. Dwindle
        -- splits side by side while a tile is wider than its height times this
        -- multiplier, so a low value keeps it from ever stacking. smartSplit
        -- has to stay off: it stacked the second window on a wide display.
        -- Ctrl+Shift+J still stacks a pair by hand.
        smartSplit = false,
        splitWidthMultiplier = 0.2,
    },

    -- The focus border AeroSpace never had. Kept thin so it reads as a hint.
    borders = {
        enabled = true,
        width = 3,
    },

    -- AeroSpace had no bar either. The default bar overlaps the menu bar and
    -- hides app menus; flip this on to try it.
    workspaceBar = {
        enabled = false,
    },

    hotkeys = hotkeys,

    -- Every workspace on the main display, so behaviour is identical on the
    -- laptop alone and docked. These are written out as plain tables, not
    -- built by a helper: Ctrl+Shift+/ saves the workspace's layoutType back
    -- into this file, and OmniWM refuses to rewrite a computed value.
    workspaces = {
        {
            id = "34265B22-08E5-4500-93FA-8916BAE0CF2A",
            name = "1",
            layoutType = "default",
            monitorAssignment = { type = "main" },
        },
        {
            id = "4BEBDB20-A7A0-483E-8A74-4B42CB5F240A",
            name = "2",
            layoutType = "default",
            monitorAssignment = { type = "main" },
        },
        {
            id = "1A00973A-FC02-48E9-9CA3-E044F135E4E2",
            name = "3",
            layoutType = "niri",
            monitorAssignment = { type = "main" },
        },
        {
            id = "4A37A01C-C4FD-42F0-880D-DC7D201F0FB0",
            name = "4",
            layoutType = "default",
            monitorAssignment = { type = "main" },
        },
        {
            id = "F5945D26-ABD5-4148-BA4B-E09F08EE96C0",
            name = "5",
            layoutType = "default",
            monitorAssignment = { type = "main" },
        },
        {
            id = "D4AC4421-DC21-44CD-AB53-0DEC82878258",
            name = "6",
            layoutType = "default",
            monitorAssignment = { type = "main" },
        },
        {
            id = "6B4D796D-8D23-49AF-8AB0-75597AA607EA",
            name = "7",
            layoutType = "default",
            monitorAssignment = { type = "main" },
        },
        {
            id = "3BB071F9-DE56-4DDE-9A5C-9A88DFB9BE32",
            name = "8",
            layoutType = "default",
            monitorAssignment = { type = "main" },
        },
        {
            id = "61C8369E-71B9-4626-8D5E-3348597B0718",
            name = "9",
            layoutType = "default",
            monitorAssignment = { type = "main" },
        },
    },

    appRules = {
        -- ── Home workspaces ─────────────────────────────────────────────────
        --   1 Calendar   2 Slack   3 Herdr   4 Chrome Work   5 Chrome Me
        --
        -- A soft default, not a cage: assignToWorkspace places an app's first
        -- window only, when it has none open. Later windows open wherever you
        -- are, and moving a window afterwards sticks. `omniwmctl rule apply
        -- --focused` sends a stray home on demand.
        { bundleId = "com.apple.iCal", assignToWorkspace = "1" },
        -- Huddles report themselves as panels; tile them beside the channel.
        { bundleId = "com.tinyspeck.slackmacgap", layout = "tile", assignToWorkspace = "2" },
        { bundleId = "dev.herdr.app", assignToWorkspace = "3" },
        -- One Chrome process serves both profiles, so only the title tells
        -- them apart. Chrome appends the profile name once two are running,
        -- a moment after the window appears, so a fresh window can miss its
        -- rule; `omniwmctl rule apply --focused` fixes it afterwards. Anchor
        -- the patterns: bare "Freddy" is a prefix of "Freddy (dotcms.com)".
        {
            bundleId = "com.google.Chrome",
            titleRegex = "Freddy \\(dotcms\\.com\\)$",
            assignToWorkspace = "4",
        },
        {
            bundleId = "com.google.Chrome",
            titleRegex = "Chrome - Freddy$",
            assignToWorkspace = "5",
        },

        -- ── Layout only ─────────────────────────────────────────────────────
        -- MacWhisper reports itself as a panel too, but tiles fine.
        { bundleId = "com.goodsnooze.MacWhisper", layout = "tile" },
        -- Things you glance at, not work in.
        { bundleId = "com.apple.systempreferences", layout = "float" },
        { bundleId = "com.1password.1password", layout = "float" },
        -- Transient recording / mic controls.
        { bundleId = "so.cap.desktop", layout = "float" },
        { bundleId = "ai.krisp.krispMac", layout = "float" },
    },
    niri = {
        fitToVisibleContainerCount = true,
        visibleContainerCount = 1,
        infiniteLoop = true,
        centerFocusedColumn = "never",
        keepStripEndsOnScreen = false,
    },
    quakeTerminal = {
        enabled = false,
        provider = "ghostty",
    },
}

return settings
