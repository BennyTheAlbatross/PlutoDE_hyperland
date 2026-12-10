-- Shake-to-find without a compositor plugin. Samples in-process at 25 Hz;
-- external setcursor runs only when entering/leaving the enlarged state.
local normal_size, large_size = 20, 60
local theme = "Pluto-Neon"
local function resize(size)
    hl.exec_cmd("hyprctl setcursor " .. theme .. " " .. size)
end
local previous, last_dx, last_dy = nil, 0, 0
local samples, enlarged, remaining = {}, false, 0
local function tick(position)
    if enlarged then
        remaining = remaining - 40
        if remaining <= 0 then
            enlarged = false
            samples = {}
            resize(normal_size)
        end
    end
    if not position then previous = nil; return end
    if not previous then previous = position; return end
    local dx, dy = position.x - previous.x, position.y - previous.y
    previous = position
    -- Ignore warps; require substantial changes of direction, not a long sweep.
    if math.abs(dx) > 400 or math.abs(dy) > 400 then
        samples = {}; last_dx = 0; last_dy = 0; return
    end
    local reversal = (math.abs(dx) > 6 and math.abs(last_dx) > 6 and dx * last_dx < 0)
        or (math.abs(dy) > 6 and math.abs(last_dy) > 6 and dy * last_dy < 0)
    if math.abs(dx) > 6 then last_dx = dx end
    if math.abs(dy) > 6 then last_dy = dy end
    table.insert(samples, { distance = math.sqrt(dx * dx + dy * dy), turns = reversal and 1 or 0 })
    if #samples > 15 then table.remove(samples, 1) end
    local distance, turns = 0, 0
    for _, sample in ipairs(samples) do
        distance = distance + sample.distance
        turns = turns + sample.turns
    end
    if not enlarged and distance > 240 and turns >= 4 then
        enlarged, remaining = true, 1200
        samples = {}
        resize(large_size)
    end
    if dx == 0 and dy == 0 then last_dx = 0; last_dy = 0 end
end
-- Reset after every config reload, including a reload during enlargement.
resize(normal_size)
local timer = hl.timer(function() tick(hl.get_cursor_pos()) end, { timeout = 40, type = "repeat" })
return { tick = tick, timer = timer }
