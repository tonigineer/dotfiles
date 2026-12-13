--
-- conf/colors.lua
-- The desktop palette as a table of bare hex strings, e.g. { primary = "98a0b3" }
--
-- tonish writes its colour scheme into ../tonish.lua while theme.apps.hyprland
-- is on, and asks Hyprland to reload at every change of it; conf/vanity.lua
-- paints the borders and groups with these. Each fallback is the last colour
-- Noctalia's scheme gave Hyprland before Noctalia was removed (2026-12-05), so
-- that Hyprland keeps that look without tonish.lua.
--

-------------------------------------------------------
-- Configuration
-------------------------------------------------------

local ok, tonish = pcall(require, "tonish")
local t = ok and tonish.palette or {}

local palette = {
    primary        = t.primary or "98a0b3",
    secondary      = t.secondary or "8d8da5",
    tertiary       = t.tertiary or "938fa3",
    error          = t.error or "fd4663",
    surface        = t.surface or "1c1e21",
    surface_lowest = t.surface_container_lowest or "0e0f11",
    on_surface     = t.on_surface or "f2f2f3",
    on_secondary   = t.on_secondary or "1c1d22",
    on_error       = t.on_error or "1c1d22",
}

-------------------------------------------------------
-- Apply
-------------------------------------------------------

return palette
