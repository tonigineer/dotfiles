--
-- conf/notify.lua
-- Notification helpers wrapping hl.notification.create()
-- Reference: https://wiki.hypr.land/Configuring/Advanced-and-Cool/Notifications/
--

local M = {}

-------------------------------------------------------
-- Configuration
-------------------------------------------------------

local defaults = {
    duration = 5000,
    font_size = 8,
}

--- The host profile's `notification_font_size`, or the default. Looked up on
--- the first notification rather than at load, because conf/host.lua requires
--- this module.
local font_size
--- @return number
local function host_font_size()
    if not font_size then
        -- Set before the lookup: host.profile() notifies when it finds no
        -- profile, and would otherwise come back here without end.
        font_size = defaults.font_size
        font_size = require("conf.host").profile().notification_font_size or defaults.font_size
    end
    return font_size
end

local levels = {
    success = { icon = "ok",      color = "rgb(07ffca)", duration = 2000              },
    warning = { icon = "warning", color = "rgb(ffcc00)", duration = defaults.duration },
    error   = { icon = "error",   color = "rgb(ff6767)", duration = 10000             },
    info    = { icon = "info",    color = "rgb(7aa2f7)", duration = 1500 },
}

-- `hyprctl notify` icon codes
local hyprctl_icons = {
    success = 5,
    warning = 0,
    error   = 3,
    info    = 1,
}

-------------------------------------------------------
-- API
-------------------------------------------------------

--- @param level string "success"|"warning"|"error"|"info"
--- @param text string
--- @param opts? table Override duration, font_size, etc.
local function notify(level, text, opts)
    local cfg = levels[level] or levels.info
    opts = opts or {}
    hl.notification.create({
        text = " " .. text,
        timeout = opts.duration or cfg.duration,
        icon = opts.icon or cfg.icon,
        color = opts.color or cfg.color,
        font_size = opts.font_size or host_font_size(),
    })
end

function M.success(text, opts) notify("success", text, opts) end
function M.warning(text, opts) notify("warning", text, opts) end
function M.error(text, opts)   notify("error", text, opts) end
function M.info(text, opts)    notify("info", text, opts) end

--- @param s string
--- @return string
local function shquote(s)
    return "'" .. s:gsub("'", [['\'']]) .. "'"
end

--- `hyprctl notify` command for shell chains, e.g. `cmd || notify.shell(...)`.
--- @param level string "success"|"warning"|"error"|"info"
--- @param text string
--- @return string
function M.shell(level, text)
    local cfg = levels[level] or levels.info
    local icon = hyprctl_icons[level] or hyprctl_icons.info
    -- Without `fontsize:N` hyprctl uses Hyprland's larger default.
    local body = string.format("fontsize:%d %s", host_font_size(), " " .. text)
    return string.format(
        "hyprctl notify %d %d %s %s",
        icon, cfg.duration, shquote(cfg.color), shquote(body)
    )
end

return M
