--
-- conf/autostart.lua
-- Programs and services launched on Hyprland start
-- Reference: https://wiki.hypr.land/Configuring/Basics/Autostart/
--

local notify = require("conf.notify")

--- True when `path` exists.
--- @param path string
--- @return boolean
local function exists(path)
    local f = io.open(path, "r")
    if f then f:close() end
    return f ~= nil
end

local HOME         = os.getenv("HOME") or ""
local SHELL_SWITCH = HOME .. "/.local/bin/shell-switch"
local KRAKEN_LCD   = HOME .. "/.local/bin/kraken-lcd"
-- Per host by itself (no curves for a host exits 0), so only the file is checked.
local KRAKEN_COOLING = HOME .. "/.local/bin/kraken-cooling"

-- Host-specific hardware, see conf/hosts/<hostname>.lua.
local profile       = require("conf.host").profile()
local has_kraken    = profile.kraken_lcd == true and exists(KRAKEN_LCD)
local has_cooling   = exists(KRAKEN_COOLING)
local has_leviathan = profile.razer_leviathan == true

-------------------------------------------------------
-- Command builders
-------------------------------------------------------

--- Wrap a command in a shell retry loop; exits 1 only if every attempt failed.
--- @param command string
--- @param tries integer
--- @param delay integer   seconds between attempts
--- @return string
local function retry(command, tries, delay)
    return string.format(
        'i=0; until %s; do i=$((i+1)); [ "$i" -ge %d ] && exit 1; sleep %d; done',
        command, tries, delay
    )
end

-------------------------------------------------------
-- Configuration
-------------------------------------------------------

local cmds = {
    { label = "Keyring",        cmd = "gnome-keyring-daemon --restart --components=secrets" },
    -- shell-switch restores whichever shell was picked last.
    { label = "Shell",          cmd = exists(SHELL_SWITCH) and SHELL_SWITCH .. " restore" or "noctalia" },
    -- No dbus-update-activation-environment here: Hyprland imports
    -- WAYLAND_DISPLAY, XDG_CURRENT_DESKTOP & co. itself and starts hyprland-session.target.
    -- The Leviathan sometimes fails to enumerate at login, hence the retry.
    -- Targeted by name: `-l` indices shift between scans.
    { label = "OpenRGB",        cmd = retry('openrgb -d "Razer Leviathan V2 X" -c 000000', 10, 1), when = has_leviathan },
    -- WORKAROUND: workspace 6 appears at login otherwise. TODO: fix it.
    { label = "Workspace",      cmd = 'hyprctl dispatch "hl.dsp.focus({ workspace = 5 })"' },
}

-------------------------------------------------------
-- Helpers
-------------------------------------------------------

--- Execute a command, notify on failure.
--- @param cmd string
--- @param label string
local function exec_or_notify(cmd, label)
    hl.exec_cmd(string.format('%s || %s', cmd, notify.shell("error", "Autostart: " .. label .. " failed")))
end

-------------------------------------------------------
-- Autostart
-------------------------------------------------------

hl.on("hyprland.start", function()
    for _, entry in ipairs(cmds) do
        if entry.when ~= false then
            exec_or_notify(entry.cmd, entry.label)
        end
    end
end)

-------------------------------------------------------
-- Kraken cooling profile and LCD follow gamemode
-- Fires on every config load; kraken-lcd no-ops when the mode is unchanged,
-- and a curve write is cheap enough to repeat. Curves first: a GIF push holds
-- the cooler for ~5 s, and the cooling must not wait behind it.
-------------------------------------------------------

if has_cooling or has_kraken then
    require("conf.vanity").on_gamemode_change(function(is_on)
        local steps = {}
        if has_cooling then
            -- Notify: a game running on the everyday curve is what lit the red CPU LED.
            table.insert(steps, string.format("{ %s %s || %s; }",
                KRAKEN_COOLING, is_on and "gaming" or "normal",
                notify.shell("error", "Kraken: cooling profile not applied")))
        end
        if has_kraken then
            table.insert(steps, string.format("%s %s", KRAKEN_LCD, is_on and "doom" or "pixel"))
        end
        hl.exec_cmd(table.concat(steps, "; "))
    end)
end
