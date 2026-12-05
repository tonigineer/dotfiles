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
local TONISH       = HOME .. "/.local/bin/tonish"

-- Host-specific hardware, see conf/hosts/<hostname>.lua.
local profile       = require("conf.host").profile()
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

--- tonish is the shell at login; Noctalia stays installed and takes over
--- only where tonish is not. Through shell-switch where it exists, so that
--- its state and log stay right for the switch button on the bar.
--- @return string
local function shell_command()
    if exists(TONISH) then
        return exists(SHELL_SWITCH) and SHELL_SWITCH .. " tonish" or TONISH
    end
    return exists(SHELL_SWITCH) and SHELL_SWITCH .. " noctalia" or "noctalia"
end

-------------------------------------------------------
-- Configuration
-------------------------------------------------------

local cmds = {
    { label = "Keyring",        cmd = "gnome-keyring-daemon --restart --components=secrets" },
    { label = "Shell",          cmd = shell_command() },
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
