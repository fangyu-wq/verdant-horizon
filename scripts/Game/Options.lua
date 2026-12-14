-- Local flags are passed by Play.ps1. No global state is written during a game.
---@type table<string, any>
local opt = {}
for _, arg in ipairs(GetArguments()) do
    local key, value = string.match(arg, "^%-vh%-([%w_-]+)=?(.*)$")
    if key then opt[key] = value ~= "" and value or true end
end
return opt
