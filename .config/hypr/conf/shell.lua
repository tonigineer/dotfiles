--
-- conf/shell.lua
-- Quoting for text that goes into a shell command
--

local M = {}

--- @param s string
--- @return string
function M.quote(s)
    return "'" .. s:gsub("'", [['\'']]) .. "'"
end

return M
