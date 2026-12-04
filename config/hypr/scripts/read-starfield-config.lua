#!/usr/bin/env lua

local path = assert(arg[1], "usage: read-starfield-config.lua CONFIG")
local config = assert(loadfile(path))()
assert(type(config) == "table", "starfield config must return a table")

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
