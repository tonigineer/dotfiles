-- ~/.config/mpv/firefox-handover.lua
-- https://mpv.io/manual/master/#hooks
--
-- Seamless Firefox -> mpv handover for the Ctrl+Alt+Y cast (hypr conf/keybinds.lua),
-- loaded only there via --script=~~/firefox-handover.lua (not from scripts/, so other
-- mpv instances never touch Firefox).
--
-- Resolving a YouTube URL (yt-dlp: webpage, player API, player JS, JS challenge) takes
-- ~2-3 s. Firefox keeps playing during that time; only once the stream is open does this
-- read Firefox's position, start mpv there and stop Firefox. If yt-dlp fails, the hook
-- never runs and Firefox simply keeps playing.

-------------------------------------------------------
-- Configuration
-------------------------------------------------------

local PLAYER = "firefox"

-------------------------------------------------------
-- Helpers
-------------------------------------------------------

--- Run playerctl against PLAYER.
--- @param ... string playerctl arguments
--- @return string|nil stdout, or nil when playerctl failed
local function playerctl(...)
    local r = mp.command_native({
        name = "subprocess",
        args = { "playerctl", "-p", PLAYER, ... },
        capture_stdout = true,
        capture_stderr = true,
        playback_only = false,
    })
    if not r or r.status ~= 0 then return nil end
    return r.stdout
end

-------------------------------------------------------
-- Apply
-------------------------------------------------------

local done = false

-- on_preloaded: the stream is open, the start position is not yet applied.
mp.add_hook("on_preloaded", 50, function()
    if done then return end
    done = true

    local pos = tonumber(playerctl("position") or "")
    if pos then
        mp.set_property("file-local-options/start", string.format("%.3f", pos))
    end
    playerctl("stop")
end)
