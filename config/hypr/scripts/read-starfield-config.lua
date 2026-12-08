#!/usr/bin/env lua

local path = assert(arg[1], "usage: read-starfield-config.lua CONFIG")
local config = assert(loadfile(path))()
assert(type(config) == "table", "starfield config must return a table")

-- Theme colors are generated from the shared Pluto theme; motion and geometry
-- remain in starfield.lua so appearance edits cannot change behaviour.
local theme_path = os.getenv("HOME") .. "/.config/hypr/pluto-theme.lua"
local theme_file = io.open(theme_path, "r")
if theme_file then
    theme_file:close()
    local theme = assert(loadfile(theme_path))()
    config.star_color_primary = theme.star_primary
    config.star_color_secondary = theme.star_secondary
    config.star_color_accent = theme.star_accent
    config.cloud_color_primary = theme.cloud_primary
    config.cloud_color_secondary = theme.cloud_secondary
end

local function escape(value)
    return value:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", "\\n")
end

local function encode(value)
    local kind = type(value)
    if kind == "nil" then return "null" end
    if kind == "boolean" or kind == "number" then return tostring(value) end
    if kind == "string" then return '"' .. escape(value) .. '"' end
    assert(kind == "table", "unsupported config value: " .. kind)

    local parts = {}
    for key, item in pairs(value) do
        assert(type(key) == "string", "config keys must be strings")
        parts[#parts + 1] = '"' .. escape(key) .. '":' .. encode(item)
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

io.write(encode(config))
