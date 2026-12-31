-- fx_api.lua - Standalone FX helper for GameGuardian scripts
-- Developer: ANHDEPZAI 🇻🇳 (anh2k9VN)

local FX = {}
FX.spinner = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
FX.pulse = { "▁", "▂", "▃", "▄", "▅", "▆", "▇", "█", "▇", "▆", "▄", "▂" }

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function FX.hsv_hex(h, s, v)
    h = (h or 180) % 360
    s = clamp(s or 0.9, 0, 1)
    v = clamp(v or 1.0, 0, 1)
    local c, m = v * s, v - v * s
    local x = c * (1 - math.abs((h / 60) % 2 - 1))
    local r, g, b = 0, 0, 0
    if h < 60 then r, g, b = c, x, 0
    elseif h < 120 then r, g, b = x, c, 0
    elseif h < 180 then r, g, b = 0, c, x
    elseif h < 240 then r, g, b = 0, x, c
    elseif h < 300 then r, g, b = x, 0, c
    else r, g, b = c, 0, x end
    return string.format("%02X%02X%02X",
        math.floor((r + m) * 255 + 0.5),
        math.floor((g + m) * 255 + 0.5),
        math.floor((b + m) * 255 + 0.5))
end

function FX.box(title, lines, tick)
    tick = tick or 0
    local p = FX.pulse[(tick % #FX.pulse) + 1]
    local hex = FX.hsv_hex((180 + tick * 32) % 360, 0.9, 1.0)
    local w = 38
    local out = {
        "╔" .. string.rep("═", w) .. "╗",
        "║ " .. title .. string.rep(" ", math.max(0, w - 1 - #title)) .. "║",
        "╠" .. string.rep("═", w) .. "╣",
        "║ FX: " .. string.rep(p, 6) .. "  #" .. hex .. string.rep(" ", math.max(0, w - 19)) .. "║",
    }
    for _, line in ipairs(lines or {}) do
        local s = tostring(line)
        if #s > w - 2 then s = s:sub(1, w - 5) .. "..." end
        out[#out + 1] = "║ " .. s .. string.rep(" ", math.max(0, w - 1 - #s)) .. "║"
    end
    out[#out + 1] = "╚" .. string.rep("═", w) .. "╝"
    return table.concat(out, "\n")
end

function FX.toast(msg, tick)
    local hex = FX.hsv_hex((180 + (tick or 1) * 37) % 360, 0.9, 1.0)
    pcall(gg.toast, string.format("⚡ [#%s] %s", hex, tostring(msg)))
end

function FX.loading(title, steps, delay)
    steps = steps or 6
    delay = delay or 55
    for i = 1, steps do
        local pct = math.floor((i / steps) * 100)
        local sp = FX.spinner[((i - 1) % #FX.spinner) + 1]
        local filled = math.floor((pct / 100) * 10 + 0.5)
        local bar = string.rep("█", filled) .. string.rep("░", 10 - filled)
        pcall(gg.toast, string.format("%s %s [%s] %d%%", sp, title, bar, pct))
        pcall(gg.sleep, delay)
    end
end

return FX
