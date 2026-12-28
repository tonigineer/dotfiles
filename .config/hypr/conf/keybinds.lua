--
-- conf/keybinds.lua
-- All keybinds, organised by function
-- Reference: https://wiki.hypr.land/Configuring/Basics/Binds/
--

local notify = require("conf.notify")
local sh = require("conf.shell")
local vanity = require("conf.vanity")
local workspaces = require("conf.workspaces")
local themes = require("conf.themes")
local dvdbounce = require("conf.dvdbounce")
local host_profile = require("conf.host").profile()

-------------------------------------------------------
-- Constants
-------------------------------------------------------

local HOME = os.getenv("HOME") or ""
local SCREENSHOT_DIR = "~/Pictures/Screenshots"
-- By full path: Hyprland's PATH has no ~/.local/bin.
local TONISH = HOME .. "/.local/bin/tonish"
local SHELL_SWITCH = HOME .. "/.local/bin/shell-switch"
local RESIZE_STEP = 50
local ZOOM_IN = 1.1
local ZOOM_OUT = 0.9
local BLANK_DELAY_MS = 1000
-- A pinned window's share of the monitor and its distance from the right
-- edge. conf/windowrules.lua repeats them as literals: both in the rule on the
-- "pinned" tag, and the share in its window.pin handler.
local PIN_FRACTION = 0.25
local PIN_MARGIN = 16
-- Longer than yt-dlp takes to resolve a slow stream before mpv opens its window.
local SPAWN_PIN_TIMEOUT_MS = 30000

-------------------------------------------------------
-- Helpers
-------------------------------------------------------

-- Every binding's action by its key. A script that plays the desktop, such as
-- scripts/record.sh, runs a binding through `press`: a virtual keyboard's keys
-- (wtype) reach the windows but don't trigger Hyprland's bindings.
local actions = {}

--- @param key string
--- @param action table|function  a dispatcher, or a function to call
--- @param opts table
local function bind(key, action, opts)
    actions[key] = action
    hl.bind(key, action, opts)
end

--- Runs what the binding on `key` runs. Raises an error for a key that has none.
--- @param key string  as it is bound, e.g. "SUPER + P"
local function press(key)
    local action = actions[key]
    if not action then
        error("no binding on " .. key)
    end
    if type(action) == "function" then
        action()
    else
        hl.dispatch(action)
    end
end

--- @param bind_table table<string, table> layout name → dispatcher
--- @return function
local function layout_bind(bind_table)
    return function()
        local ws = hl.get_active_workspace()
        local layout = ws and ws.tiled_layout or "master"
        if bind_table[layout] then
            hl.dispatch(bind_table[layout])
        end
    end
end

--- @param message string  `tonish msg` words, e.g. "launcher toggle"
--- @return table
local function tonish(message)
    return hl.dsp.exec_cmd(TONISH .. " msg " .. message)
end

--- Restarted through shell-switch where it exists, so the new tonish gets
--- its log and ~/.local/bin on its PATH, as at login. `msg quit` returns
--- only once the old one is gone.
local RESTART_SHELL = string.format(
    "%s msg quit; if [ -x %s ]; then %s tonish; else setsid -f %s; fi",
    TONISH, SHELL_SWITCH, SHELL_SWITCH, TONISH
)

-------------------------------------------------------
-- 1. Session
-------------------------------------------------------

bind("SUPER + SHIFT + R", hl.dsp.reload_config(), { desc = "Reload Hyprland config" })
bind("CTRL + ALT + R", hl.dsp.exec_cmd(RESTART_SHELL), { desc = "Restart tonish shell" })
bind("CTRL + ALT + L", hl.dsp.exec_cmd(HOME .. "/.local/share/quickshell-lockscreen/lock.sh"),
    { desc = "Lock screen" })

-------------------------------------------------------
-- 2. Window management
-------------------------------------------------------

--- @param fraction number?  default 0.5
--- @return number width, number height
local function fractional_monitor_size(fraction)
    if not fraction then
        fraction = 0.5
    end

    local mon = hl.get_active_monitor()
    if not mon then return 1920, 1080 end

    local mw = mon.width / mon.scale
    local mh = mon.height / mon.scale
    return math.floor(mw * fraction), math.floor(mh * fraction)
end

local function smart_float()
    local w = hl.get_active_window()
    if not w then return end

    if w.pinned then return end

    if w.floating then
        hl.dispatch(hl.dsp.window.float())
        return
    end

    local width, height = fractional_monitor_size(0.55)
    hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
    hl.dispatch(hl.dsp.window.resize({ x = width, y = height, exact = true }))
    hl.dispatch(hl.dsp.window.center())
end

local function smart_pin()
    local w = hl.get_active_window()
    if not w then
        return
    end

    if w.pinned then
        hl.dispatch(hl.dsp.window.pin())
        return
    end

    if not w.floating then
        hl.dispatch(hl.dsp.window.float())
    end

    local width, height = fractional_monitor_size(PIN_FRACTION)

    local mon = hl.get_active_monitor()
    if not mon then return end

    hl.dispatch(hl.dsp.window.resize({ x = width, y = height, exact = true }))
    hl.dispatch(hl.dsp.window.pin())

    local x_offset = (mon.width / mon.scale) - width - PIN_MARGIN
    local y_offset = 45
    -- mon.x keeps the window on the current monitor
    hl.dispatch(hl.dsp.window.move({ x = mon.x + x_offset, y = y_offset }))
end

-- Positioning
bind("SUPER + SHIFT + C", hl.dsp.window.close(), { desc = "Close active window" })
bind("SUPER + F", function() smart_float() end, { desc = "Toggle float (sized & centered)" })
bind("SUPER + M", hl.dsp.window.fullscreen({ action = "toggle" }), { desc = "Toggle fullscreen" })
bind("CTRL + Page_Up", hl.dsp.window.fullscreen({ action = "set" }), { desc = "Set fullscreen" })
bind("SUPER + P", function() smart_pin() end, { desc = "Toggle pin (corner picture-in-picture)" })
bind("SUPER + C", hl.dsp.window.center(), { desc = "Center active window" })

-- Mouse drag & resize
bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true, desc = "Drag window with mouse" })
bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true, desc = "Resize window with mouse" })

-- Directional resize
bind("SUPER + SHIFT + H", hl.dsp.window.resize({ x = -RESIZE_STEP, y = 0, relative = true }),
    { desc = "Shrink window horizontally" })
bind("SUPER + SHIFT + L", hl.dsp.window.resize({ x = RESIZE_STEP, y = 0, relative = true }),
    { desc = "Grow window horizontally" })
bind("SUPER + SHIFT + K", hl.dsp.window.resize({ x = 0, y = -RESIZE_STEP, relative = true }),
    { desc = "Shrink window vertically" })
bind("SUPER + SHIFT + J", hl.dsp.window.resize({ x = 0, y = RESIZE_STEP, relative = true }),
    { desc = "Grow window vertically" })

-------------------------------------------------------
-- 3. Navigation (layout-aware)
-------------------------------------------------------

bind("SUPER + H", layout_bind({
    master    = hl.dsp.focus({ direction = "left" }),
    dwindle   = hl.dsp.focus({ direction = "left" }),
    scrolling = hl.dsp.layout("focus l"),
}), { desc = "Focus window left" })
bind("SUPER + L", layout_bind({
    master    = hl.dsp.focus({ direction = "right" }),
    dwindle   = hl.dsp.focus({ direction = "right" }),
    scrolling = hl.dsp.layout("focus r"),
}), { desc = "Focus window right" })
bind("SUPER + K", layout_bind({
    master    = hl.dsp.focus({ direction = "up" }),
    dwindle   = hl.dsp.focus({ direction = "up" }),
    scrolling = hl.dsp.layout("focus u"),
}), { desc = "Focus window up" })
bind("SUPER + J", layout_bind({
    master    = hl.dsp.focus({ direction = "down" }),
    dwindle   = hl.dsp.focus({ direction = "down" }),
    scrolling = hl.dsp.layout("focus d"),
}), { desc = "Focus window down" })

-------------------------------------------------------
-- 4. Workspaces
-------------------------------------------------------

local function change_layout()
    local ws = hl.get_active_workspace()
    if not ws then
        return
    end
    local new_layout = ws.tiled_layout == "master" and "scrolling" or "master"
    hl.workspace_rule({
        workspace = tostring(ws.id),
        layout = new_layout,
    })
    -- Hyprland announces no layout change; this has tonish's bar show it now.
    hl.dispatch(tonish("layout"))
    notify.info("Layout changed to: " .. new_layout)
end

for i = 1, 5 do
    bind("SUPER + " .. i, hl.dsp.focus({ workspace = i }), { desc = "Switch to workspace " .. i })
    bind("SUPER + SHIFT + " .. i, hl.dsp.window.move({ workspace = i, follow = true }),
        { desc = "Move window to workspace " .. i .. " and follow" })
end
bind("SUPER + S", function() change_layout() end, { desc = "Toggle master/scrolling layout" })
bind("SUPER + grave", hl.dsp.workspace.toggle_special("communication"),
    { desc = "Toggle communication scratchpad" })
bind("SUPER + SHIFT + grave", hl.dsp.window.move({ workspace = "special:communication", follow = false }),
    { desc = "Move window to communication scratchpad" })
bind("SUPER + space", hl.dsp.workspace.toggle_special("scratchpad"), { desc = "Toggle scratchpad" })
bind("SUPER + SHIFT + space", hl.dsp.window.move({ workspace = "special:scratchpad", follow = false }),
    { desc = "Move window to scratchpad" })

bind("ALT + TAB", function()
    local monitors = hl.get_monitors()
    if not monitors or #monitors < 2 then return end
    hl.dispatch(hl.dsp.workspace.swap_monitors({
        monitor1 = monitors[1].name,
        monitor2 = monitors[2].name,
    }))
end, { desc = "Swap workspaces between monitors" })

bind("ALT + SHIFT + TAB", function()
    local monitors = hl.get_monitors()
    if not monitors or #monitors < 2 then return end
    for _, m in ipairs(monitors) do
        if not m.focused then
            hl.dispatch(hl.dsp.workspace.move({ monitor = m.name }))
            hl.dispatch(hl.dsp.focus({ monitor = m.name }))
            break
        end
    end
end, { desc = "Move active workspace to other monitor" })

-------------------------------------------------------
-- 5. Launchers
-------------------------------------------------------

bind("SUPER + RETURN", hl.dsp.exec_cmd("kitty"), { desc = "Launch terminal (kitty)" })
bind("SUPER + E", hl.dsp.exec_cmd("luciole ~"), { desc = "Launch file manager (luciole)" })
bind("SUPER + SHIFT + E", hl.dsp.exec_cmd("kitty -e yazi ~"), { desc = "Launch file manager (yazi)" })
bind("SUPER + SHIFT + W", function() require("conf.wallpaper").open() end,
    { desc = "Launch wallpaper tool (skwd-wall-v2), wallpaper-only view" })
bind("SUPER + D", function() require("conf.wallpaper").toggle_desktop() end,
    { desc = "Toggle bare desktop (hide / bring back all windows)" })

-------------------------------------------------------
-- 6. Media Streaming
-------------------------------------------------------

--- @param cmd string
--- @param match table
local function spawn_and_pin(cmd, match)
    -- TODO: breaks with a fullscreen app on the active monitor
    local handler
    local waiting = true
    local function stop_waiting()
        if not waiting then return end
        waiting = false
        handler:remove()
    end

    handler = hl.on("window.open", function(win)
        if match.class and not win.class:find(match.class) then return end
        if match.title and not win.title:find(match.title) then return end
        stop_waiting()
        -- smart_pin acts on the active window, which a window that has just
        -- opened isn't always.
        hl.dispatch(hl.dsp.focus({ window = "address:" .. win.address }))
        smart_pin()
    end)
    -- A program that opens no window, such as mpv on a dead stream, would
    -- otherwise leave the listener to pin the next window that matches.
    hl.timer(stop_waiting, { timeout = SPAWN_PIN_TIMEOUT_MS, type = "oneshot" })
    hl.dispatch(hl.dsp.exec_cmd(cmd))
end

--- @param cmd string
--- @return string
local function shell(cmd)
    local handle = io.popen(cmd .. " 2>&1")
    if not handle then return "" end
    local out = handle:read("*a"):gsub("%s+$", "")
    handle:close()
    return out
end

-- Firefox keeps playing while yt-dlp resolves the URL (~2-3 s); the mpv script reads
-- the position and stops Firefox only once the stream is open (see its header).
local function youtube_to_mpv()
    local url = shell("playerctl -p firefox metadata xesam:url")

    if not url:find("^https?://") then
        notify.error("No YouTube video is currently playing.")
        return
    end

    notify.success("Casting YouTube to MPV")
    spawn_and_pin(
        -- The URL is the page's own text: in double quotes the shell would run a $(…) in it.
        "mpv --script=~~/firefox-handover.lua " .. sh.quote(url),
        { class = "mpv" }
    )
end

local tv_channels = {
    { key = "SUPER + F9",  name = "Das Erste", url = "https://daserste-live.ard-mcdn.de/daserste/live/hls/de/master.m3u8" },
    { key = "SUPER + F10", name = "ZDF",       url = "https://zdf-hls-15.akamaized.net/hls/live/2016498/de/high/master.m3u8" },
    { key = "SUPER + F11", name = "Phoenix",   url = "https://zdf-hls-19.akamaized.net/hls/live/2016502/de/high/master.m3u8" },
}

for _, ch in ipairs(tv_channels) do
    bind(ch.key, function()
        notify.success("Streaming " .. ch.name)
        spawn_and_pin("mpv " .. ch.url, { class = "mpv" })
    end, { desc = "Stream " .. ch.name .. " live TV" })
end

bind("CTRL + ALT + Y", function()
    youtube_to_mpv()
end, { desc = "Cast Firefox video to mpv" })

bind("CTRL + ALT + N", function()
    notify.info("Opening Jellyfin")
    spawn_and_pin(
        "brave --ozone-platform=wayland --app=https://media.vulture-wrasse.ts.net",
        { class = "brave" }
    )
end, { desc = "Open Jellyfin in a pinned window" })

bind("mouse:274", function()
    local w = hl.get_active_window()
    if not w then return end
    if w.pinned then
        hl.dispatch(hl.dsp.window.drag())
    end
end, {
    mouse = true,
    non_consuming = true,
    desc = "Drag pinned window with middle mouse",
})

-------------------------------------------------------
-- 7. Tools
-------------------------------------------------------

bind("CTRL + ALT + U",
    function()
        local update_script = table.concat({
            "paru -Syu",
        })

        local cmd = "kitty -o font_size=6 -e bash -c " .. ("%q"):format(update_script)
        spawn_and_pin(cmd, { class = "kitty" })
    end,
    { desc = "Run system update (paru -Syu)" }
)

-- Screenshots
-- Compared with false, not tested for truth: only a host profile that sets
-- `print_key = false` leaves the Print key unbound, and one without the field
-- keeps it.
if host_profile.print_key ~= false then
    bind("Print", hl.dsp.exec_cmd("hyprshot -m output -m active -z -o " .. SCREENSHOT_DIR),
        { desc = "Screenshot active monitor" })
    bind("SHIFT + Print", hl.dsp.exec_cmd("hyprshot -m window -z -o " .. SCREENSHOT_DIR),
        { desc = "Screenshot active window" })
end
bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("hyprshot -m region -z -o " .. SCREENSHOT_DIR),
    { desc = "Screenshot region" })

bind("SUPER + SHIFT + P", hl.dsp.exec_cmd("hyprpicker -a"), { desc = "Pick color to clipboard" })

bind("SUPER + SHIFT + Z", function()
    hl.dispatch(hl.dsp.submap("reset"))
    hl.exec_cmd("hypr-zoom -duration=250 -steps=150 -easing=OutBack -easingOut=InBack -interp=Linear")
end, { desc = "Toggle animated screen zoom" })

-- Scroll zoom
bind("SUPER + mouse_up", function()
    local current = hl.get_config("cursor:zoom_factor")
    hl.config({ cursor = { zoom_factor = current * ZOOM_IN } })
end, { desc = "Zoom screen in" })
bind("SUPER + mouse_down", function()
    local current = hl.get_config("cursor:zoom_factor")
    hl.config({ cursor = { zoom_factor = math.max(current * ZOOM_OUT, 1.0) } })
end, { desc = "Zoom screen out" })
bind("SUPER + mouse:274", function()
    hl.config({ cursor = { zoom_factor = 1.0 } })
end, { desc = "Reset screen zoom" })

bind("CTRL + ALT + M", hl.dsp.exec_cmd(
    "pkill cmatrix || kitty +kitten panel --edge=background -o font_size=12 cmatrix -a -b -u 2 -r"
), { desc = "Toggle cmatrix background" })

-------------------------------------------------------
-- 8. Utility toggles (F-keys)
-------------------------------------------------------

-- Disabled monitors drop out of hl.get_monitors(), so keep their config here.
local saved_monitors = {}

local function toggle_secondary_monitors()
    local active = hl.get_active_monitor()
    if not active then return end

    if #saved_monitors > 0 then
        for _, m in ipairs(saved_monitors) do
            hl.monitor({
                output    = m.name,
                mode      = m.mode,
                position  = m.position,
                scale     = m.scale,
                transform = m.transform,
                disabled  = false,
            })
        end
        saved_monitors = {}
        notify.info("Secondary monitors enabled")
        return
    end

    for _, mon in ipairs(hl.get_monitors()) do
        if mon.id ~= active.id then
            table.insert(saved_monitors, {
                name      = mon.name,
                mode      = string.format("%dx%d@%.5f", mon.width, mon.height, mon.refresh_rate),
                position  = string.format("%dx%d", mon.x, mon.y),
                scale     = mon.scale,
                transform = mon.transform,
            })
            hl.monitor({ output = mon.name, disabled = true })
        end
    end

    if #saved_monitors > 0 then
        notify.info("Secondary monitors disabled")
    end
end

local function hyprland_logging()
    local cmd = "kitty -o font_size=6 -e bash -c " .. ("%q"):format("hyprctl rollinglog -f | grep lua")
    spawn_and_pin(cmd, { class = "kitty" })
end

-- Delayed so releasing the chord cannot wake the screens. Wake: misc.*_enables_dpms.
local function blank_screens()
    hl.timer(function()
        hl.dispatch(hl.dsp.dpms("off"))
    end, { timeout = BLANK_DELAY_MS, type = "oneshot" })
end

bind("SUPER + F2", function() hyprland_logging() end, { desc = "Tail Hyprland Lua log" })
bind("SUPER + F3", function() dvdbounce.toggle() end, { desc = "Toggle DVD bounce" })
bind("SUPER + F4", function() themes.toggle_cursor() end, { desc = "Toggle cursor theme" })
bind("SUPER + F5", function() workspaces.toggle_chinese_names() end, { desc = "Toggle Chinese workspace names" })
bind("SUPER + F6", function() vanity.toggle_profile() end, { desc = "Toggle elegant profile (glass look)" })
bind("SUPER + F8", function() toggle_secondary_monitors() end, { desc = "Toggle secondary monitors" })
bind("SUPER + SHIFT + F8", function() blank_screens() end, { desc = "Blank all screens until input" })

-------------------------------------------------------
-- 9. Hardware keys
-------------------------------------------------------

-- Audio transport
bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, desc = "Play / pause media" })
bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, desc = "Play / pause media" })
bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true, desc = "Next track" })
bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true, desc = "Previous track" })

-- Volume
bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 2%+"),
    { locked = true, repeating = true, desc = "Raise volume" })
bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 2%-"),
    { locked = true, repeating = true, desc = "Lower volume" })
bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
    { locked = true, desc = "Mute output" })
bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
    { locked = true, desc = "Mute microphone" })

-------------------------------------------------------
-- 10. Shell (tonish)
-------------------------------------------------------

-- Every key the desktop shell answers. `tonish` is the `tonish msg` words
-- for it (`tonish msg --help` lists them). Only entries with both `key` and
-- `tonish` are bound; the rest is the list still to fill:
--   * no `tonish`: the key had a shell action before tonish, which has no
--     message for it yet.
--   * no `key`:    tonish has the message, it has no key yet.
local shell_binds = {
    -- Bound
    { key = "SUPER + R",                 tonish = "launcher toggle",        desc = "Toggle app launcher" },
    -- Super+Shift+; is Super+: on a US layout, as : in vim.
    { key = "SUPER + SHIFT + semicolon", tonish = "vim",
        desc = "tonish command line (theme light, scheme Nord, about, ...)" },
    { key = "SUPER + SHIFT + Q",         tonish = "power toggle",           desc = "Toggle power menu" },
    -- What it turns off is set in tonish: Settings › Power › Game Mode.
    { key = "SUPER + F1",                tonish = "gamemode toggle",
        desc = "Toggle game mode (Hyprland looks, power mode, NZXT, DND)" },
    { key = "XF86MonBrightnessUp",       tonish = "brightness up",   locked = true, repeating = true,
        desc = "Raise screen brightness" },
    { key = "XF86MonBrightnessDown",     tonish = "brightness down", locked = true, repeating = true,
        desc = "Lower screen brightness" },

    -- Keys waiting for a tonish message
    -- SUPER + SHIFT + W opens skwd-wall-v2 meanwhile.
    { key = "CTRL + ALT + W",            tonish = nil, desc = "Toggle wallpaper picker" },
    { key = "SUPER + BackSpace",         tonish = nil, desc = "Toggle keybind cheatsheet" },

    -- tonish messages waiting for a key
    { key = nil, tonish = "notifications toggle", desc = "Toggle notification panel" },
    { key = nil, tonish = "notifications dnd",    desc = "Toggle Do not disturb" },
    { key = nil, tonish = "notifications clear",  desc = "Dismiss all notifications" },
    { key = nil, tonish = "clock toggle",         desc = "Toggle clock panel" },
    { key = nil, tonish = "sound toggle",         desc = "Toggle sound panel" },
    { key = nil, tonish = "net toggle",           desc = "Toggle network traffic panel" },
    { key = nil, tonish = "system toggle",        desc = "Toggle CPU / memory panel" },
    { key = nil, tonish = "gpu toggle",           desc = "Toggle GPU panel" },
    { key = nil, tonish = "hud",                  desc = "Toggle tonish HUD (fps, cpu, mem)" },
    { key = nil, tonish = "powermode toggle",     desc = "Toggle power mode panel" },
}

for _, b in ipairs(shell_binds) do
    if b.key and b.tonish then
        bind(b.key, tonish(b.tonish), { desc = b.desc, locked = b.locked, repeating = b.repeating })
    end
end

return { press = press }
