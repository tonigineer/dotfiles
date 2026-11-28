--
-- conf/settings.lua
-- General Hyprland settings and behavior
-- Reference: https://wiki.hypr.land/Configuring/Variables/
--

-------------------------------------------------------
-- Settings
-------------------------------------------------------

hl.config({
    general = {
        resize_on_border = false,
        allow_tearing = false,                  -- https://wiki.hyprland.org/Configuring/Tearing/
        snap = {
            enabled = true,
            window_gap = 0,
        },
    },
    cursor = {
        hide_on_key_press = false,
        -- no_hardware_cursors left at its default (auto, since 0.56): hardware
        -- cursors where they work, with use_cpu_buffer switched on for NVIDIA.
        inactive_timeout = 10,
        enable_hyprcursor = true,
    },
    ecosystem = {
        no_update_news = false,
        no_donation_nag = true,                 -- already doing my part
    },
	debug = {
		-- enable_stdout_logs = true,
		disable_logs = false,                   -- $ hyprctl rollinglog -f | grep Lua
	},
    render = {
        cm_enabled = true,                      -- color management pipeline (requires restart)
        cm_auto_hdr = 0,                        -- no HDR switch on fullscreen | 1: hdr | 2: hdredid
        send_content_type = false,              -- monitor profile autoswitch (may flash black)
        -- direct_scanout: set in nvidia.lua (off with the Nvidia driver)
    },
    misc = {
        -- VRR always on; each monitor inherits this unless its own rule sets
        -- vrr. Not 2/3 (fullscreen only): on NVIDIA every switch between VRR
        -- and fixed refresh blanks the screen for a moment, e.g. leaving a
        -- fullscreen game for another workspace. Needs the monitor to report
        -- vrrCapable (Adaptive-Sync on in its menu, ELMB off).
        vrr = 1,
        disable_autoreload = false,
        disable_xdg_env_checks = true,
        disable_watchdog_warning = true,
        disable_splash_rendering = true,
        disable_hyprland_guiutils_check = true,
        disable_hyprland_logo = true,
        animate_mouse_windowdragging = true,
        animate_manual_resizes = true,
        middle_click_paste = false,
        force_default_wallpaper = 0,
        focus_on_activate = true,
        enable_anr_dialog = false,
        on_focus_under_fullscreen = 2,          -- 0: ignore (keep fullscreen) | 1: takes over | 2: unfullscreen
        allow_session_lock_restore = true,
        key_press_enables_dpms = true,          -- wake from qylock-hibernate's blank (and any dpms off)
        mouse_move_enables_dpms = true,
    },
    xwayland = {
        enabled = true,
        force_zero_scaling = true,
        use_nearest_neighbor = false,
    },
})
