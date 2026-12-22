--
-- tests/keybinds.lua
-- conf/keybinds.lua and conf/windowrules.lua against a stand-in for Hyprland's `hl`
-- Usage: lua tests/keybinds.lua <repo root> <empty temporary folder>
--

local root, tmp = arg[1], arg[2]
package.path = root .. "/.config/hypr/?.lua;" .. package.path

-------------------------------------------------------
-- The stand-in
-------------------------------------------------------

local real_execute, real_getenv = os.execute, os.getenv

local DEFAULT_MONITOR = { width = 1920, height = 1080, scale = 1, x = 0 }

local binds, rules, dispatched, listeners, timers = {}, {}, {}, {}, {}
local active = nil
local monitor = DEFAULT_MONITOR
local playing_url = ""

--- Answers any call and any field, so that the modules load without Hyprland.
local function anything()
    return setmetatable({}, {
        __index = function(_, key)
            if type(key) == "number" then return nil end
            return anything()
        end,
        __call = function() return anything() end,
    })
end

--- hl.dsp.a.b(args) as a record of its name and arguments.
local function dispatcher(name)
    return setmetatable({}, {
        __index = function(_, key) return dispatcher(name .. "." .. key) end,
        __call = function(_, args) return { name = name, args = args } end,
    })
end

hl = anything()
hl.dsp = dispatcher("dsp")
hl.bind = function(key, action) binds[key] = action end
hl.exec_cmd = function() end
hl.get_active_window = function() return active end
hl.get_active_monitor = function() return monitor end
hl.window_rule = function(rule)
    rules[#rules + 1] = rule
    return anything()
end
hl.on = function(event, fn)
    local listener = { event = event, fn = fn, live = true }
    function listener:remove() self.live = false end
    listeners[#listeners + 1] = listener
    return listener
end
hl.timer = function(fn)
    timers[#timers + 1] = fn
    return anything()
end
hl.dispatch = function(d)
    if type(d) ~= "table" or not d.name then return end
    if d.name == "dsp.focus" and d.args and d.args.window then
        active = { address = d.args.window:gsub("^address:", ""), floating = true, pinned = false }
    end
    dispatched[#dispatched + 1] = { name = d.name, args = d.args, on = active and active.address }
end

os.getenv = function(name)
    if name == "HOME" then return tmp end
    return real_getenv(name)
end
os.execute = function() return true end
io.popen = function(cmd)
    local out = cmd:find("playerctl", 1, true) and playing_url or ""
    return { read = function() return out end, close = function() end, lines = function() return function() end end }
end

require("conf.keybinds")
require("conf.windowrules")

-- The listeners the config itself keeps for as long as it is loaded. A test
-- starts with none, to see only those its own key presses add.
local config_listeners = listeners

-------------------------------------------------------
-- Helpers
-------------------------------------------------------

local failed = 0

local function test(name, fn)
    dispatched, listeners, timers, active, monitor = {}, {}, {}, nil, DEFAULT_MONITOR
    local ok, err = pcall(fn)
    if ok then
        print("ok   " .. name)
    else
        failed = failed + 1
        print("FAIL " .. name .. "\n     " .. tostring(err))
    end
end

local function press(key)
    local action = assert(binds[key], "no binding on " .. key)
    if type(action) == "function" then action() else hl.dispatch(action) end
end

local function last(name)
    for i = #dispatched, 1, -1 do
        if dispatched[i].name == name then return dispatched[i] end
    end
end

local function open_window(win)
    for _, l in ipairs(listeners) do
        if l.live and l.event == "window.open" then l.fn(win) end
    end
end

local function pin_window(win)
    for _, l in ipairs(config_listeners) do
        if l.event == "window.pin" then l.fn(win) end
    end
end

--- A window rule's expression, such as "monitor_w * 0.25", on a monitor of that logical size.
local function rule_value(expression, width, height)
    local lua = expression:gsub("monitor_w", tostring(width)):gsub("monitor_h", tostring(height))
    return assert(load("return " .. lua))()
end

local function read(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local text = f:read("a")
    f:close()
    return text
end

-------------------------------------------------------
-- Tests
-------------------------------------------------------

test("a playing URL reaches mpv as one argument, with nothing in it run by the shell", function()
    local marker = tmp .. "/injected"
    playing_url = "https://example.com/$(touch " .. marker .. ")"
    local bin = tmp .. "/bin"
    real_execute(string.format(
        [[mkdir -p '%s' && printf '#!/bin/sh\nfor a; do :; done\nprintf %%s "$a" >'"'"'%s/mpv.arg'"'"'\n' >'%s/mpv' && chmod +x '%s/mpv']],
        bin, tmp, bin, bin))

    press("CTRL + ALT + Y")
    local exec = assert(last("dsp.exec_cmd"), "nothing was started")
    real_execute(string.format([[PATH='%s':"$PATH" sh -c '%s']], bin, exec.args:gsub("'", [['\'']])))

    assert(not read(marker), "the shell ran the command inside the URL")
    assert(read(tmp .. "/mpv.arg") == playing_url, "mpv got: " .. tostring(read(tmp .. "/mpv.arg")))
end)

test("the window that opened is the one pinned, also when another has the focus", function()
    active = { address = "0xother", floating = true, pinned = false }
    press("SUPER + F9")
    open_window({ class = "mpv", title = "", address = "0xnew" })

    local pin = assert(last("dsp.window.pin"), "nothing was pinned")
    assert(pin.on == "0xnew", "pinned " .. tostring(pin.on))
end)

test("a program that opens no window leaves no listener behind", function()
    press("SUPER + F9")
    for _, fire in ipairs(timers) do fire() end

    for _, l in ipairs(listeners) do
        assert(not (l.live and l.event == "window.open"), "the listener still waits for a window")
    end
end)

-- 1920 px at scale 1.25 is 1536 logical pixels, the width of X13GEN5's panel.
local SCALED_MONITOR = { width = 1920, height = 1080, scale = 1.25, x = 0 }

test("a pinned window ends inside the monitor's right edge", function()
    monitor = SCALED_MONITOR
    active = { address = "0xwin", floating = true, pinned = false }
    press("SUPER + P")

    local size = assert(last("dsp.window.resize"), "the window was not resized").args
    local move = assert(last("dsp.window.move"), "the window was not moved").args
    local right = move.x + size.x
    assert(right < 1536, "its right edge is at " .. right .. " of 1536")
    assert(move.x >= 0, "its left edge is at " .. move.x)
end)

test("a window opened by the pinned rule gets the size and the place SUPER + P gives", function()
    monitor = SCALED_MONITOR
    active = { address = "0xwin", floating = true, pinned = false }
    press("SUPER + P")
    local size = last("dsp.window.resize").args
    local move = last("dsp.window.move").args

    local rule
    for _, r in ipairs(rules) do
        if r.match and r.match.tag == "pinned" then rule = r end
    end
    assert(rule, "no rule matches the pinned tag")
    assert(rule_value(rule.size[1], 1536, 864) == size.x, "the rule's width is " .. rule.size[1])
    assert(rule_value(rule.move[1], 1536, 864) == move.x, "the rule's x is " .. rule.move[1])
    assert(rule_value(rule.move[2], 1536, 864) == move.y, "the rule's y is " .. rule.move[2])
end)

test("a window pinned too large shrinks to a quarter of the monitor's logical size", function()
    pin_window({
        address = "0xbig",
        floating = true,
        monitor = SCALED_MONITOR,
        size = { x = 1000, y = 200 },
    })

    local resize = assert(last("dsp.window.resize"), "the window was not resized").args
    assert(resize.x == 384, "its width is " .. tostring(resize.x) .. ", a quarter of 1536 is 384")
    assert(resize.y == 200, "its height is " .. tostring(resize.y))
end)

os.exit(failed == 0 and 0 or 1)
