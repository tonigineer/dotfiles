--
-- conf/colors.lua
-- The desktop palette as a table of bare hex strings, e.g. { primary = "98a0b3" }
--
-- These are the last colours Noctalia's scheme gave Hyprland before it was
-- removed (2026-12-05); conf/vanity.lua paints the borders and groups with them.
--

-------------------------------------------------------
-- Configuration
-------------------------------------------------------

local palette = {
    primary        = "98a0b3",
    secondary      = "8d8da5",
    tertiary       = "938fa3",
    error          = "fd4663",
    surface        = "1c1e21",
    surface_lowest = "0e0f11",
    on_surface     = "f2f2f3",
    on_secondary   = "1c1d22",
    on_error       = "1c1d22",
}

-------------------------------------------------------
-- Apply
-------------------------------------------------------

return palette
