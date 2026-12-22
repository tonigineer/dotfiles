--
-- conf/windowrules.lua
-- Event handlers and window rules
-- Reference: https://wiki.hypr.land/Configuring/Window-Rules/
--

local border_colors = require("conf.vanity").border_colors
local notify = require("conf.notify")

-------------------------------------------------------
-- Event handlers
-------------------------------------------------------

-- Steam opens every menu and dropdown as an XWayland window of its own, with an
-- empty title (see the "Steam Menus" rule).
local STEAM_MENU_TITLE = "^$"

hl.on("window.open", function(win)
    if not win.xwayland then return end
    if win.class:lower() == "steam" and win.title == "" then return end
    notify.warning("XWayland: " .. (win.class ~= "" and win.class or win.title), { duration = 5000 })
end)

hl.on("window.pin", function(win)
    if not win.floating then return end

    local mon = win.monitor
    if not mon then return end

    -- In logical pixels, as window sizes are: a monitor's width and height
    -- are its mode's, and so is its size, a table of width and height without
    -- the x and y of a window's size.
    local mw = mon.width / mon.scale
    local mh = mon.height / mon.scale
    local limit_w = math.floor(mw * 0.25)
    local limit_h = math.floor(mh * 0.25)

    local ww = win.size and win.size.x or 0
    local wh = win.size and win.size.y or 0

    if ww > limit_w or wh > limit_h then
        hl.dispatch(hl.dsp.window.resize({
            window = "address:" .. win.address,
            x = math.min(ww, limit_w),
            y = math.min(wh, limit_h),
            exact = true,
        }))
        hl.dispatch(hl.dsp.window.center({
            window = "address:" .. win.address,
        }))
    end
end)

-- Close the open special workspace on a workspace switch, including the focus
-- changes window rules cause. Toggles the one that is open, by its own name:
-- toggling a different special (e.g. "scratchpad" while "communication" is
-- shown) would switch to that one instead of closing.
hl.on("workspace.active", function()
    local special = hl.get_active_special_workspace()
    if special then
        hl.dispatch(hl.dsp.workspace.toggle_special((special.name:gsub("^special:", ""))))
    end
end)

-------------------------------------------------------
-- Window rules
-------------------------------------------------------

hl.window_rule({
    name = "Pinned windows",
    match = { pin = true },
    border_size = 2,
    border_color = border_colors.pinned,
    opacity = 1.0,
})

hl.window_rule({
    name = "Floating windows",
    match = { float = true, pin = false },
    border_size = 2,
    border_color = border_colors.floating,
    opacity = 1.0,
})

hl.window_rule({
    name = "Portal file pickers",
    match = { class = "xdg-desktop-portal-gtk|xdg-desktop-portal-kde" },
    float = true,
    center = true,
})

hl.window_rule({
    name = "Dialog titles",
    match = { title = "^(Open|Save|Save As|Choose|Select|Export|Import)(.*)$" },
    float = true,
    center = true,
    size = "monitor_w*0.40 monitor_h*0.40",
})

-- Nameless floating XWayland surfaces are drag-and-drop helpers; focusing them breaks drags.
hl.window_rule({
    name = "XWayland drag helpers",
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
        float = true,
        fullscreen = false,
        pin = false,
    },
    no_focus = true,
})

-------------------------------------------------------
-- Workspace assignments
-------------------------------------------------------

local workspace_rules = {
    { class = "^(?i)dev.zed.Zed$", workspace = "2" },
    { class = "^(?i)steam$", title = "negative:" .. STEAM_MENU_TITLE, workspace = "4" },
    { class = "^(?i)teamspeak-client$", workspace = "special:communication" },
    { class = "^(?i)Discord|Vesktop$", workspace = "special:communication", silent = true },
    { class = "^(?i)spotify$", workspace = "special:communication", silent = true },
}

for _, rule in ipairs(workspace_rules) do
    hl.window_rule({
        match = { class = rule.class, title = rule.title },
        -- Suppress activation, or focus_on_activate pulls the special workspace
        -- into view whenever e.g. Spotify relaunches.
        workspace = rule.silent and (rule.workspace .. " silent") or rule.workspace,
        suppress_event = rule.silent and "activate activatefocus" or nil,
    })
end

-------------------------------------------------------
-- Gaming
-------------------------------------------------------

-- The one list of games: every rule for games matches the tag. Factorio's
-- bundled SDL3 sets the com.factorio app ID.
hl.window_rule({
    name = "Game tag",
    match = { class = "^(?i)(steam_app_\\d+|dota2|(com\\.factorio\\.)?factorio)$" },
    tag = "+game",
})

-- content = "game": with cursor.no_break_fs_vrr at its default (2), the mouse
-- cursor does not interrupt VRR in a fullscreen game. idle_inhibit covers the
-- games GameMode doesn't run, which leave tonish's game mode, and its staying
-- awake, off; nothing acts on it while nothing handles idle. tile: Hyprland
-- itself floats the window Proton's Wayland driver (PROTON_ENABLE_WAYLAND=1)
-- opens, at the game's own first size, without any rule of this file.
hl.window_rule({
    name = "Games",
    match = { tag = "game" },
    workspace = "4",
    tile = true,
    content = "game",
    idle_inhibit = "fullscreen",
})

hl.window_rule({
    name = "Bottles",
    match = { title = "^(?i)Bottles$" },
    workspace = "4",
    float = true,
})

hl.window_rule({
    name = "Steam Library",
    match = { class = "^(?i)steam$", title = "^Steam$" },
    workspace = "4",
    tile = true,
    border_size = 0,
    rounding = 5,
})

hl.window_rule({
    name = "Steam Friends",
    match = { title = "^(?i)Friends List$" },
    workspace = "4",
    tile = true,
    border_size = 0,
    rounding = 5,
})

-- No layout supports a static split ratio, so size the Friends column on open.
hl.on("window.open", function(win)
    if win.title ~= "Friends List" then return end

    local mon = win.monitor
    local mw = mon and mon.size and mon.size.x or 1920
    local mh = mon and mon.size and mon.size.y or 1080

    hl.dispatch(hl.dsp.window.resize({
        window = "address:" .. win.address,
        x = math.floor(mw * 0.20),
        y = mh,
        exact = true,
    }))
end)

-- Dialogs and the like; menus have their own rule below. The empty alternative
-- keeps the menus out: centring them raced Steam placing them under their tab.
hl.window_rule({
    name = "Steam Other Windows",
    match = { class = "^(?i)steam$", title = "negative:^(?i)(Steam|Friends List|)$" },
    workspace = "4",
    float = true,
    border_size = 0,
    center = true,
    rounding = 5,
})

-- Menus and dropdowns: Steam places them and draws their border itself (Millennium
-- quick.css), around a transparent window. Window animations would fade or slide
-- every menu; shadow and blur would show in the corners. The rounding matches the
-- menus' --corner-radius-large in quick.css, so the compositor cuts off the stray
-- pixels Chromium leaves just outside the curve.
hl.window_rule({
    name = "Steam Menus",
    match = { class = "^(?i)steam$", title = STEAM_MENU_TITLE },
    no_anim = true,
    no_shadow = true,
    no_blur = true,
    border_size = 0,
    rounding = 8,
})

-- Battle.net UI is drawn at 2× (bottle DPI 192) and gets cut off in a half tile.
hl.window_rule({
    name = "Battle.net",
    match = { class = "^(?i)battle\\.net\\.exe$" },
    workspace = "4",
})

hl.window_rule({
    name = "Battle.net Main Window",
    match = { class = "^(?i)battle\\.net\\.exe$", title = "^Battle\\.net$" },
    maximize = true,
})

-------------------------------------------------------
-- Application overrides
-------------------------------------------------------

hl.window_rule({
    name = "Thunar Other Windows",
    match = { class = ".*thunar.*", title = "negative:.* - Thunar.*" },
    float = true,
    border_color = border_colors.floating,
    border_size = 2,
})

hl.window_rule({
    name = "Thunar Main Window",
    match = { title = ".* - Thunar.*" },
    tile = true,
})

-- stay_focused stops follow_mouse from handing focus back to the file view.
local thunar_rename = { class = "^(?i)thunar$", title = '^Rename ".*"$' }

hl.window_rule({
    name = "Thunar Rename",
    match = thunar_rename,
    float = true,
    center = true,
    stay_focused = true,
    border_color = border_colors.floating,
    border_size = 2,
})

hl.on("window.open", function(win)
    if not (win.class:match("^[Tt]hunar$") and win.title:match('^Rename ".*"$')) then return end
    hl.dispatch(hl.dsp.focus({ window = "address:" .. win.address }))
    hl.dispatch(hl.dsp.cursor.move({
        x = math.floor(win.at.x + win.size.x / 2),
        y = math.floor(win.at.y + win.size.y / 2),
    }))
end)

hl.window_rule({
    name = "XArchiver",
    match = { class = "^xarchiver$" },
    float = true,
    center = true,
    border_color = "#0000FF #00FF00",
    border_size = 2,
    size = "monitor_w*0.40 monitor_h*0.40",
})

-- Zen: rounding above 5 cuts off tooltip corners.
require("conf.vanity").on_gamemode_change(function(is_on)
    local rounding = is_on and 0
        or math.min(hl.get_config("decoration.rounding"), 5)

    hl.window_rule({
        name = "ZenBrowserRounding",
        match = { class = "zen" },
        rounding = rounding,
    })
end)

-- Electron/Chromium cannot draw a translucent background, so the elegant
-- profile fades the whole window instead, content included.
local glass_rules = {}
for _, app in ipairs({
    { name = "Code - OSS glass", class = "^code-oss$", opacity = 0.85 },
    { name = "Brave glass", class = "^brave-browser$", opacity = 0.92 },
}) do
    table.insert(glass_rules, hl.window_rule({
        name = app.name,
        match = { class = app.class },
        opacity = app.opacity,
    }))
end

require("conf.vanity").on_gamemode_change(function(is_on)
    local enabled = not is_on and require("conf.vanity").get_profile() == "elegant"
    for _, rule in ipairs(glass_rules) do
        rule:set_enabled(enabled)
    end
end)

-------------------------------------------------------
-- Tag definition
-------------------------------------------------------

hl.window_rule({
    match = {
        initial_title = "pinned",
    },
    tag = "+pinned",
})

-- The size and the place SUPER + P gives a window, from PIN_FRACTION and
-- PIN_MARGIN in conf/keybinds.lua. A rule's expressions cannot read them, so
-- tests/keybinds.lua holds the two together.
hl.window_rule({
    match = {
        tag = "pinned",
    },
    float = true,
    pin = true,
    size = { "monitor_w * 0.25", "monitor_h * 0.25" },
    keep_aspect_ratio = true,
    border_size = 2,
    move = { "monitor_w - (monitor_w * 0.25) - 16", "45" },
})

-------------------------------------------------------
-- Layer rules
-------------------------------------------------------

-- The global `layers` animation fights skwd's own transitions.
hl.layer_rule({
    name = "skwd-wall",
    match = { namespace = "^skwd-(wall|paper|wall-vk)$" },
    no_anim = true,
})

-- tonish animates its own panels (the settings grow out of the bar and fold
-- back into it), and the global `layers` animation would play on top of that.
hl.layer_rule({
    name = "tonish",
    match = { namespace = "^tonish-.+$" },
    no_anim = true,
})
