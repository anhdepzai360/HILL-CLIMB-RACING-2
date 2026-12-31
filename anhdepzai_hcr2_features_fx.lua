-- ============================================================================
-- ANHDEPZAI HUB 🇻🇳 (anh2k9VN) - HCR2 1.77.2 (arm64) Modular Feature Pack
-- Developer: ANHDEPZAI 🇻🇳 (anh2k9VN)
-- Contact: anhhoangdepzai972@gmail.com | Telegram: t.me/anhdepzai36
-- Bao gồm 10 nhóm chức năng (Daily, Garage/Mastery/Parts, Social, Adventure,
-- AdvShop, Race/Control, Camera Zoom, Anti-Detect) + FX API tích hợp.
-- ============================================================================

local M = {}

M.INFO = {
    name = "ANHDEPZAI HUB",
    version = "1.0.0-hcr2-1.77.2",
    developer = "ANHDEPZAI 🇻🇳 (anh2k9VN)",
    game = "1.77.2 (arm64)",
    lib = "libcocos2dcpp.so",
    cfg_path = rawget(_G, "ANHDEPZAI_CFG_PATH") or "/sdcard/anhdepzai_hcr2_fx.cfg",
    log_path = rawget(_G, "ANHDEPZAI_LOG_PATH") or "/sdcard/anhdepzai_hcr2_fx.log",
}

local DWORD = gg.TYPE_DWORD
local WORD = gg.TYPE_WORD
local TWO32 = 0x100000000

local LIMITS = {
    garage_slots_min = 3,
    garage_slots_max = 50,
    mastery_mult_min = 1,
    mastery_mult_max = 50,
    adv_dist_min = 1,
    adv_dist_max = 4999,
    team_mult_min = 1,
    team_mult_max = 50,
    rank_extra_min = 0,
    rank_extra_max = 1000000,
    zoom_min = 0.25,
    zoom_max = 4.00,
    zoom_default = 1.00,
}

-- ---------------------------------------------------------------------------
-- 1. FX API (tích hợp 1-file)
-- ---------------------------------------------------------------------------
local FX = (function()
    local API = {}
    API.spinner = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
    API.pulse = { "▁", "▂", "▃", "▄", "▅", "▆", "▇", "█", "▇", "▆", "▄", "▂" }

    local function clamp(v, lo, hi)
        if v < lo then return lo end
        if v > hi then return hi end
        return v
    end

    function API.hsv_hex(h, s, v)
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

    function API.box(title, lines, tick)
        tick = tick or 0
        local p = API.pulse[(tick % #API.pulse) + 1]
        local hex = API.hsv_hex((180 + tick * 32) % 360, 0.9, 1.0)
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

    function API.toast(msg, tick)
        local hex = API.hsv_hex((180 + (tick or 1) * 37) % 360, 0.9, 1.0)
        pcall(gg.toast, string.format("⚡ [#%s] %s", hex, tostring(msg)))
    end

    function API.loading(title, steps, delay)
        steps = steps or 8
        delay = delay or 65
        for i = 1, steps do
            local pct = math.floor((i / steps) * 100)
            local sp = API.spinner[((i - 1) % #API.spinner) + 1]
            local filled = math.floor((pct / 100) * 10 + 0.5)
            local bar = string.rep("█", filled) .. string.rep("░", 10 - filled)
            pcall(gg.toast, string.format("%s %s [%s] %d%%", sp, title, bar, pct))
            pcall(gg.sleep, delay)
        end
    end

    return API
end)()

-- ---------------------------------------------------------------------------
-- 2. Config & Log
-- ---------------------------------------------------------------------------
local cfg = {
    lang = "vi",
    garage_slots = 5,
    mastery_mult = 1,
    adv_dist = 4999,
    team_mult = 10,
    rank_extra = 0,
    zoom_factor = LIMITS.zoom_default,
}

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function round2(v)
    return math.floor(v * 100 + 0.5) / 100
end

local function clampZoom(v)
    return round2(clamp(tonumber(v) or LIMITS.zoom_default, LIMITS.zoom_min, LIMITS.zoom_max))
end

local function writeLog(...)
    local args = { ... }
    pcall(function()
        local f = io.open(M.INFO.log_path, "a")
        if not f then return end
        local parts = {}
        for i = 1, #args do parts[i] = tostring(args[i]) end
        f:write(os.date("%Y-%m-%d %H:%M:%S "), table.concat(parts, " "), "\n")
        f:close()
    end)
end

local function loadConfig()
    pcall(function()
        local f = io.open(M.INFO.cfg_path, "r")
        if not f then return end
        local raw = f:read("*a") or ""
        f:close()
        for k, v in raw:gmatch("([%w_]+)=([^\r\n]*)") do
            local n = tonumber(v)
            if k == "lang" and (v == "vi" or v == "en" or v == "ru") then
                cfg.lang = v
            elseif k == "garage_slots" and n then
                cfg.garage_slots = math.floor(clamp(n, LIMITS.garage_slots_min, LIMITS.garage_slots_max))
            elseif k == "mastery_mult" and n then
                cfg.mastery_mult = math.floor(clamp(n, LIMITS.mastery_mult_min, LIMITS.mastery_mult_max))
            elseif k == "adv_dist" and n then
                cfg.adv_dist = math.floor(clamp(n, LIMITS.adv_dist_min, LIMITS.adv_dist_max))
            elseif k == "team_mult" and n then
                cfg.team_mult = math.floor(clamp(n, LIMITS.team_mult_min, LIMITS.team_mult_max))
            elseif k == "rank_extra" and n then
                cfg.rank_extra = math.floor(clamp(n, LIMITS.rank_extra_min, LIMITS.rank_extra_max))
            elseif k == "zoom_factor" and n then
                cfg.zoom_factor = clampZoom(n)
            end
        end
    end)
end

local function saveConfig()
    pcall(function()
        local f = io.open(M.INFO.cfg_path, "w")
        if not f then return end
        f:write("lang=", cfg.lang, "\n")
        f:write("garage_slots=", cfg.garage_slots, "\n")
        f:write("mastery_mult=", cfg.mastery_mult, "\n")
        f:write("adv_dist=", cfg.adv_dist, "\n")
        f:write("team_mult=", cfg.team_mult, "\n")
        f:write("rank_extra=", cfg.rank_extra, "\n")
        f:write("zoom_factor=", string.format("%.2f", cfg.zoom_factor), "\n")
        f:close()
    end)
end

loadConfig()

-- ---------------------------------------------------------------------------
-- 3. ARM64 Helpers & Anchors (HCR2 1.77.2 arm64)
-- ---------------------------------------------------------------------------
local ANCHORS = {
    { 0x14B99EC, 0xA9016FFC },
    { 0x14BBF08, 0xA9BC7BFD },
    { 0x1740BE4, 0xA9BC7BFD },
    { 0x174CA28, 0xA9BB7BFD },
    { 0x14BEA88, 0xA9024FF4 },
    { 0x14C10D4, 0xA9024FF4 },
    { 0x16CC13C, 0xFC1B0FE8 },
    { 0x16C9ED8, 0xA9024FF4 },
}

local function toU32(v)
    if type(v) ~= "number" then return nil end
    if v < 0 then v = v + TWO32 end
    return math.floor(v % TWO32)
end

local function toS32(v)
    local u = toU32(v) or 0
    if u >= 0x80000000 then u = u - TWO32 end
    return u
end

local function encodeMovW0(imm)
    return (0x52800000 + (imm % 65536) * 32) % TWO32
end

local function encodeMovW8(imm)
    return (0x52800008 + (imm % 65536) * 32) % TWO32
end

local function floatToBits(num)
    local v = tonumber(num) or 0
    if v == 0 then return 0 end
    local sign = 0
    if v < 0 then sign = 0x80000000; v = -v end
    local exp = math.floor(math.log(v) / math.log(2))
    local mant = v / (2 ^ exp)
    if mant >= 2 then mant = mant / 2; exp = exp + 1
    elseif mant < 1 then mant = mant * 2; exp = exp - 1 end
    local biased = exp + 127
    if biased <= 0 then
        return sign + math.floor(v / 1.1754943508222875e-38 * 0x800000 + 0.5)
    elseif biased >= 255 then
        return sign + 0x7F800000
    end
    local frac = math.floor((mant - 1) * 0x800000 + 0.5)
    if frac >= 0x800000 then frac = 0; biased = biased + 1 end
    return sign + biased * 0x800000 + frac
end

local function readDwords(addrs)
    if #addrs == 0 then return {} end
    local req = {}
    for i = 1, #addrs do req[i] = { address = addrs[i], flags = DWORD } end
    local ok, res = pcall(gg.getValues, req)
    if not ok or type(res) ~= "table" then return nil end
    local out = {}
    for i = 1, #addrs do
        out[i] = type(res[i]) == "table" and toU32(res[i].value) or nil
    end
    return out
end

local function writeDword(addr, val)
    local ok, res = pcall(gg.setValues, { { address = addr, flags = DWORD, value = toS32(val) } })
    return ok and res == true
end

local function writeSites(base, sites, idx)
    if #sites == 0 then return true end
    local req = {}
    for i, s in ipairs(sites) do
        req[i] = { address = base + s[1], flags = DWORD, value = toS32(s[idx]) }
    end
    local ok, res = pcall(gg.setValues, req)
    return ok and res == true
end

local cachedBase = nil
local function findLibBase()
    if cachedBase then return cachedBase end
    local ranges = {}
    local seen = {}
    local function collect(list, filterName)
        if type(list) ~= "table" then return end
        for _, r in ipairs(list) do
            if type(r) == "table" and type(r.start) == "number" then
                local ok = true
                if filterName then
                    local s = string.lower(tostring(r.name or "") .. " " .. tostring(r.path or ""))
                    ok = s:find("libcocos2dcpp", 1, true) ~= nil
                end
                if ok and not seen[r.start] then
                    seen[r.start] = true
                    ranges[#ranges + 1] = r.start
                end
            end
        end
    end
    local ok, list = pcall(gg.getRangesList, "*libcocos2dcpp.so*")
    if ok then collect(list, false) end
    if #ranges == 0 then
        ok, list = pcall(gg.getRangesList)
        if ok then collect(list, true) end
    end
    if #ranges == 0 then return nil end
    table.sort(ranges)
    local best, bestScore = ranges[1], -1
    for i = 1, math.min(#ranges, 16) do
        local base = ranges[i]
        local addrs = {}
        for j, a in ipairs(ANCHORS) do addrs[j] = base + a[1] end
        local vals = readDwords(addrs)
        local score = 0
        if vals then
            for j, a in ipairs(ANCHORS) do
                if vals[j] == a[2] then score = score + 1 end
            end
        end
        if score > bestScore then bestScore = score; best = base end
        if score == #ANCHORS then break end
    end
    cachedBase = best
    return cachedBase
end

-- ---------------------------------------------------------------------------
-- 4. PATCHES (10 nhóm tính năng yêu cầu)
-- ---------------------------------------------------------------------------
local PATCHES = {
    -- Nhiệm vụ hằng ngày
    daily_refill_reroll = {
        sites = {
            { 0x150CAD0, 0xA9BF7BFD, 0x52800020 },
            { 0x150CAD4, 0x910003FD, 0xD65F03C0 },
            { 0x150CB40, 0xA9BE7BFD, 0x52800020 },
            { 0x150CB44, 0xA9014FF4, 0xD65F03C0 },
        },
    },
    -- Gara / Mastery / Phụ tùng
    garage_slots = {
        sites = {
            { 0x1702428, 0x2A1403E0, encodeMovW0(cfg.garage_slots) },
            { 0x1D18BA4, 0x2A1303E0, encodeMovW0(cfg.garage_slots) },
        },
    },
    mastery_xp_mult = {
        reverse = true,
        sites = {
            { 0xED6E70, 0, 0x18000069 },
            { 0xED6E74, 0, 0x1B097C77 },
            { 0xED6E78, 0, 0x1421FE26 },
            { 0xED6E7C, 0, cfg.mastery_mult },
            { 0x175670C, 0x2A0303F7, 0x17DE01D9 },
        },
    },
    mastery_unlock_now = {
        sites = {
            { 0x170C6B0, 0x540000AC, 0xD503201F },
            { 0x170C700, 0xA9BD7BFD, 0x52800000 },
            { 0x170C704, 0xF9000BF5, 0xD65F03C0 },
        },
    },
    full_mastery = {
        reverse = true,
        sites = {
            { 0x9199A0, 0, 0x90000000 }, { 0x9199A4, 0, 0x91280000 }, { 0x9199A8, 0, 0xF000D530 },
            { 0x9199AC, 0, 0x91124210 }, { 0x9199B0, 0, 0xF9000010 }, { 0x9199B4, 0, 0xF900041F },
            { 0x9199B8, 0, 0x528001F0 }, { 0x9199BC, 0, 0xB9001010 }, { 0x9199C0, 0, 0x52802030 },
            { 0x9199C4, 0, 0x72A00030 }, { 0x9199C8, 0, 0xB9001810 }, { 0x9199CC, 0, 0xB9001C1F },
            { 0x9199D0, 0, 0xD65F03C0 }, { 0x17560CC, 0x360005C0, 0xD503201F },
            { 0x1756130, 0x540002AB, 0xD503201F }, { 0x17565DC, 0x3940614A, 0x5280002A },
            { 0x175659C, 0x3940654A, 0x5280002A }, { 0x1702448, 0xA9BF7BFD, 0x52884800 },
            { 0x170244C, 0x910003FD, 0x72A001E0 }, { 0x1702450, 0x910AC000, 0xD65F03C0 },
            { 0x17566A8, 0xA9BF7BFD, 0x52884800 }, { 0x17566AC, 0x910003FD, 0x72A001E0 },
            { 0x17566B0, 0xB4000061, 0xD65F03C0 }, { 0x1756484, 0xA9BE7BFD, 0x52800020 },
            { 0x1756488, 0xF9000BF3, 0xD65F03C0 }, { 0x17564E8, 0xA9BE7BFD, 0x17C70D2E },
        },
    },
    free_scrap = {
        sites = {
            { 0x17364C8, 0xA9BC7BFD, 0x52800020 },
            { 0x17364CC, 0xA9015FF8, 0xD65F03C0 },
        },
    },
    tuning_slots_unlock = { sites = { { 0x1D18AE4, 0x540000AD, 0x14000005 } } },
    mythic_2 = {
        reverse = true,
        sites = {
            { 0x2388EC0, 0, 0xF941F009 }, { 0x2388EC4, 0, 0xF941F40A }, { 0x2388EC8, 0, 0x5280000B },
            { 0x2388ECC, 0, 0xEB0A013F }, { 0x2388ED0, 0, 0x5400018A }, { 0x2388ED4, 0, 0xF940012C },
            { 0x2388ED8, 0, 0xB400010C }, { 0x2388EDC, 0, 0xF942C18D }, { 0x2388EE0, 0, 0xB40000CD },
            { 0x2388EE4, 0, 0xB94055AE }, { 0x2388EE8, 0, 0x528000CF }, { 0x2388EEC, 0, 0x6B0F01DF },
            { 0x2388EF0, 0, 0x54000041 }, { 0x2388EF4, 0, 0x1100056B }, { 0x2388EF8, 0, 0x91002129 },
            { 0x2388EFC, 0, 0x17FFFFF4 }, { 0x2388F00, 0, 0x5280004F }, { 0x2388F04, 0, 0x6B0F017F },
            { 0x2388F08, 0, 0x5400006A }, { 0x2388F0C, 0, 0x12800000 }, { 0x2388F10, 0, 0xD65F03C0 },
            { 0x2388F14, 0, 0xA9BB7BFD }, { 0x2388F18, 0, 0x17E64C57 }, { 0x1D1C070, 0xA9BB7BFD, 0x1419B394 },
        },
    },
    max_parts = {
        reverse = true,
        sites = {
            { 0x9198E0, 0, 0xB4000214 }, { 0x9198E4, 0, 0x90000011 }, { 0x9198E8, 0, 0x91258231 },
            { 0x9198EC, 0, 0x3DC00280 }, { 0x9198F0, 0, 0x3D800220 }, { 0x9198F4, 0, 0x3DC00680 },
            { 0x9198F8, 0, 0x3D800620 }, { 0x9198FC, 0, 0x3DC00A80 }, { 0x919900, 0, 0x3D800A20 },
            { 0x919904, 0, 0xF9401A90 }, { 0x919908, 0, 0xF9001A30 }, { 0x91990C, 0, 0x528001F0 },
            { 0x919910, 0, 0xB9002230 }, { 0x919914, 0, 0xB9003630 }, { 0x919918, 0, 0xAA1103E0 },
            { 0x91991C, 0, 0x143883C9 }, { 0x919920, 0, 0xAA1F03E0 }, { 0x919924, 0, 0x143883C7 },
            { 0x8F38A0, 0, 0xB40001E0 }, { 0x8F38A4, 0, 0xD0000130 }, { 0x8F38A8, 0, 0x91298210 },
            { 0x8F38AC, 0, 0x3DC00000 }, { 0x8F38B0, 0, 0x3DC00401 }, { 0x8F38B4, 0, 0x3D800200 },
            { 0x8F38B8, 0, 0x3D800601 }, { 0x8F38BC, 0, 0x3DC00800 }, { 0x8F38C0, 0, 0xF9401811 },
            { 0x8F38C4, 0, 0x3D800A00 }, { 0x8F38C8, 0, 0xF9001A11 }, { 0x8F38CC, 0, 0x528001F1 },
            { 0x8F38D0, 0, 0xB9002211 }, { 0x8F38D4, 0, 0xB9003611 }, { 0x8F38D8, 0, 0xAA1003E0 },
            { 0x8F38DC, 0, 0xD65F03C0 }, { 0x8F38E0, 0, 0xAA1403E0 }, { 0x8F38E4, 0, 0x97FFFFEF },
            { 0x8F38E8, 0, 0x145051CC }, { 0x8F38EC, 0, 0xAA1403E0 }, { 0x8F38F0, 0, 0x97FFFFEC },
            { 0x8F38F4, 0, 0x14509C33 }, { 0x8F38F8, 0, 0xAA1303E0 }, { 0x8F38FC, 0, 0x97FFFFE9 },
            { 0x8F3900, 0, 0x14502B29 }, { 0x1D08014, 0xAA1403E0, 0x17AFAE33 },
            { 0x1D1A9BC, 0xAA1403E0, 0x17AF63CC }, { 0x1CFE5A0, 0xAA1303E0, 0x17AFD4D6 },
            { 0x173A83C, 0xAA1403E0, 0x17C77C29 },
        },
    },
    max_upgrades = {
        sites = {
            { 0x173B620, 0xB94022E8, 0x52800268 }, { 0x173B64C, 0xB94022E8, 0x52800268 },
            { 0x1748B18, 0xB9402708, 0x52800268 }, { 0x1748B44, 0xB9402708, 0x52800268 },
            { 0x1748C40, 0xB94026E8, 0x52800268 }, { 0x1748C6C, 0xB94026E8, 0x52800268 },
            { 0x14EA2B8, 0xB9402789, 0x52800269 }, { 0x1756120, 0xB94025EF, 0x5280026F },
            { 0x196FF9C, 0xB9402529, 0x52800269 },
        },
    },
    -- Tài khoản & xã hội
    unlock_all = { sites = { { 0x173FE64, 0x2A1F03E0, 0x52800020 } } },
    name_ok = {
        sites = {
            { 0x17327F8, 0xF940A408, 0x52800020 }, { 0x17327FC, 0xB40000E8, 0xD65F03C0 },
            { 0x1732FB0, 0xA9BD7BFD, 0x52800020 }, { 0x1732FB4, 0xF9000BF5, 0xD65F03C0 },
        },
    },
    add_friend = {
        sites = {
            { 0x1A2E224, 0xB40008C8, 0xD503201F }, { 0x1A2E254, 0x34000748, 0xD503201F },
            { 0x1A2E314, 0x97E2CA86, 0x52800020 }, { 0x1A33868, 0xB4000AA8, 0xD503201F },
            { 0x1A338BC, 0x34000808, 0xD503201F }, { 0x1A33994, 0x97E2B4E6, 0x52800020 },
            { 0x1A33E00, 0xB40009E8, 0xD503201F }, { 0x1A33E54, 0x34000748, 0xD503201F },
            { 0x1A33F14, 0x97E2B386, 0x52800020 },
        },
    },
    -- Phiêu lưu
    adv_distance = {
        reverse = true,
        sites = {
            { 0x13E19B4, 0x1E380148, encodeMovW8(cfg.adv_dist) },
            { 0x13E19C0, 0x1E380148, encodeMovW8(cfg.adv_dist) },
            { 0x13DB910, 0x3215014A, 0x5293630B },
            { 0x13DB92C, 0x1E204020, 0x72A9BD2B },
            { 0x13DB930, 0xBD073E61, 0xB9073E6B },
            { 0x13DB93C, 0xBD074260, 0xB907426B },
        },
    },
    team_chest_mult = {
        reverse = true,
        sites = {
            { 0xED6FC4, 0, 0x10000169 }, { 0xED6FC8, 0, 0xB940012A }, { 0xED6FCC, 0, 0xB940052B },
            { 0xED6FD0, 0, 0x1E230150 }, { 0xED6FD4, 0, 0x1E230171 }, { 0xED6FD8, 0, 0x1E300800 },
            { 0xED6FDC, 0, 0x1E312000 }, { 0xED6FE0, 0, 0x5400004D }, { 0xED6FE4, 0, 0xD503201F, 0x1E204220 },
            { 0xED6FE8, 0, 0xFC1C0FE8 }, { 0xED6FEC, 0, 0x1421BD5E }, { 0xED6FF0, 0, cfg.team_mult },
            { 0xED6FF4, 0, 4999 }, { 0x1746560, 0xFC1C0FE8, 0x17DE4299 },
        },
    },
    free_respawns = {
        sites = {
            { 0xFF99A4, 0xA9BD7BFD, 0x52800000 },
            { 0xFF99A8, 0xA90157F6, 0xD65F03C0 },
        },
    },
    all_maps = {
        sites = {
            { 0x173D218, 0xA9BD7BFD, 0x52800020 },
            { 0x173D21C, 0xA90157F6, 0xD65F03C0 },
        },
    },
    -- Shop Phiêu lưu
    adv_free_prices = {
        sites = {
            { 0x1810EF8, 0xB9401A68, 0x2A1F03E8 }, { 0x1810F18, 0xB9401A62, 0x2A1F03E2 },
            { 0x18120B0, 0xB9401A82, 0x2A1F03E2 }, { 0x18136D8, 0xB940191A, 0x2A1F03FA },
            { 0x18141EC, 0xB9401A82, 0x2A1F03E2 }, { 0x18142B4, 0xB9401A82, 0x2A1F03E2 },
            { 0xFA9B8C, 0xB9401900, 0x2A1F03E0 },
        },
    },
    adv_team_km = {
        reverse = true,
        sites = {
            { 0x2388EA0, 0, 0xBD403280 }, { 0x2388EA4, 0, 0x52A8C868 }, { 0x2388EA8, 0, 0x728A0008 },
            { 0x2388EAC, 0, 0x1E270101 }, { 0x2388EB0, 0, 0xF9400320 }, { 0x2388EB4, 0, 0x1E210800 },
            { 0x2388EB8, 0, 0x97CEF5AA }, { 0x2388EBC, 0, 0x17D22D0F }, { 0x18142E0, 0x52A88F48, 0x142DD2F0 },
        },
    },
    adv_rank_x100 = {
        reverse = true,
        sites = {
            { 0x2388E10, 0, 0xA9BD7BFD }, { 0x2388E14, 0, 0xA90153F3 }, { 0x2388E18, 0, 0xA9025BF5 },
            { 0x2388E1C, 0, 0xAA0103F3 }, { 0x2388E20, 0, 0x2A0203F4 }, { 0x2388E24, 0, 0x39400268 },
            { 0x2388E28, 0, 0xF9400669 }, { 0x2388E2C, 0, 0x53017D0A }, { 0x2388E30, 0, 0x7200011F },
            { 0x2388E34, 0, 0x9A89014B }, { 0x2388E38, 0, 0x9100066C }, { 0x2388E3C, 0, 0xF9400A6D },
            { 0x2388E40, 0, 0x9A8D018C }, { 0x2388E44, 0, 0xF100317F }, { 0x2388E48, 0, 0x540001E1 },
            { 0x2388E4C, 0, 0xF9400189 }, { 0x2388E50, 0, 0xD28C2E4A }, { 0x2388E54, 0, 0xF2AD6DCA },
            { 0x2388E58, 0, 0xF2CC8BEA }, { 0x2388E5C, 0, 0xF2EEADEA }, { 0x2388E60, 0, 0xEB0A013F },
            { 0x2388E64, 0, 0x54000101 }, { 0x2388E68, 0, 0xB9400989 }, { 0x2388E6C, 0, 0x528D8C4A },
            { 0x2388E70, 0, 0x72AE4CAA }, { 0x2388E74, 0, 0x6B0A013F }, { 0x2388E78, 0, 0x54000061 },
            { 0x2388E7C, 0, 0x52800C89 }, { 0x2388E80, 0, 0x1B097E94 }, { 0x2388E84, 0, 0xAA1303E1 },
            { 0x2388E88, 0, 0x2A1403E2 }, { 0x2388E8C, 0, 0x97CEAFE8 }, { 0x2388E90, 0, 0xA9425BF5 },
            { 0x2388E94, 0, 0xF9400BF3 }, { 0x2388E98, 0, 0xA8C37BFD }, { 0x2388E9C, 0, 0xD65F03C0 },
            { 0x1B7A60C, 0x97EEEA08, 0x94203A01 },
        },
    },
    -- Điều khiển / kết quả
    noclip = { sites = { { 0x207C544, 0xA9BF7BFD, 0x52800000 }, { 0x207C548, 0x910003FD, 0xD65F03C0 } } },
    infinite_fuel = {
        sites = {
            { 0x1DFA9FC, 0x1E22C000, 0x52990008 }, { 0x1DFAA00, 0x1E22C021, 0x72A85908 },
            { 0x1DFAA04, 0x1F488400, 0x1E270100 }, { 0x1DFAA08, 0x1E624000, 0xD503201F },
        },
    },
    auto_win = {
        sites = {
            { 0x12602C0, 0xB9406116, 0x52800056 },
            { 0x12604DC, 0xBD404D09, 0x1E329009 },
            { 0x13DE4E4, 0x39628408, 0x52800028 },
        },
    },
    cups_autowin = {
        sites = {
            { 0x1260BC0, 0x6DB92BEB, 0x52800020 }, { 0x1260BC4, 0x6D0123E9, 0xD65F03C0 },
            { 0x13EADE8, 0x1A9F17E5, 0x52800025 }, { 0x13DE4E8, 0x350000E8, 0x14000007 },
        },
    },
    cup_gates = {
        sites = {
            { 0x16BF100, 0xA9BD7BFD, 0x52800020 }, { 0x16BF104, 0xA90157F6, 0xD65F03C0 },
            { 0x16BEE3C, 0xA9BD7BFD, 0x52800020 }, { 0x16BEE40, 0xA90157F6, 0xD65F03C0 },
            { 0x16BF1C0, 0x1A9FB7F3, 0x52800033 },
        },
    },
    rank_doubler_convert = {
        reverse = true,
        sites = {
            { 0xED6E80, 0, 0x180000E9 }, { 0xED6E84, 0, 0x51000529 }, { 0xED6E88, 0, 0x34000049 },
            { 0xED6E8C, 0, 0xB0902D6 },  { 0xED6E90, 0, 0x6B1602BF }, { 0xED6E94, 0, 0x1A96B2B6 },
            { 0xED6E98, 0, 0x140E1353 }, { 0xED6E9C, 0, cfg.rank_extra + 1 }, { 0x125BBE0, 0x1A96B2B6, 0x17F1ECA8 },
            { 0xED6EA0, 0, 0x180000E9 }, { 0xED6EA4, 0, 0x51000529 }, { 0xED6EA8, 0, 0x34000049 },
            { 0xED6EAC, 0, 0x1B097EF7 }, { 0xED6EB0, 0, 0x6B17029F }, { 0xED6EB4, 0, 0x1A97B297 },
            { 0xED6EB8, 0, 0x140E1500 }, { 0xED6EBC, 0, cfg.rank_extra + 1 }, { 0x125C2B4, 0x1A97B297, 0x17F1EAFB },
        },
    },
    -- Camera Zoom
    camera_zoom = {
        reverse = true,
        sites = {
            { 0x8C4D70, 0, 0xBD440260 }, { 0x8C4D74, 0, 0x18000090 }, { 0x8C4D78, 0, 0x1E270210 },
            { 0x8C4D7C, 0, 0x1E300800 }, { 0x8C4D80, 0, 0x142C723F }, { 0x8C4D84, 0, floatToBits(cfg.zoom_factor) },
            { 0x8C4D88, 0, 0xBD440260 }, { 0x8C4D8C, 0, 0x18000090 }, { 0x8C4D90, 0, 0x1E270210 },
            { 0x8C4D94, 0, 0x1E300800 }, { 0x8C4D98, 0, 0x142C7249 }, { 0x8C4D9C, 0, floatToBits(cfg.zoom_factor) },
            { 0x13E1678, 0xBD440260, 0x17D38DBE }, { 0x13E16B8, 0xBD440260, 0x17D38DB4 },
        },
    },
    -- Chống phát hiện
    replay_stub = {
        sites = {
            { 0x10A4C90, 0x34001D48, 0x140000EA }, { 0x10A5BC0, 0x34001088, 0x14000084 },
            { 0x10A6738, 0x34001288, 0x14000094 }, { 0x10BC8A0, 0x34001468, 0x140000A3 },
            { 0x10AD4B4, 0x34001468, 0x140000A3 }, { 0x10ADB10, 0x34001048, 0x14000082 },
            { 0x10AEF10, 0x34000468, 0x14000023 },
        },
    },
    anti_detect = {
        sites = {
            { 0x172FEC4, 0xA9BC7BFD, 0xD65F03C0 },
            { 0x1736BAC, 0xA9BD7BFD, 0x52800000 },
            { 0x1736BB0, 0xF9000BF5, 0xD65F03C0 },
        },
    },
    currency_antidetect = { sites = { { 0xF07640, 0xA9BA7BFD, 0xD65F03C0 } } },
    event_antidetect = { sites = { { 0x17476B4, 0x54000ACD, 0x14000016 }, { 0x1747818, 0x54000760, 0x1400003B } } },
}

local function setSiteVal(patchId, offset, val)
    local p = PATCHES[patchId]
    if not p then return false end
    for _, s in ipairs(p.sites) do
        if s[1] == offset then s[3] = val; return true end
    end
    return false
end

local function syncDynamicValues()
    setSiteVal("garage_slots", 0x1702428, encodeMovW0(cfg.garage_slots))
    setSiteVal("garage_slots", 0x1D18BA4, encodeMovW0(cfg.garage_slots))
    setSiteVal("mastery_xp_mult", 0xED6E7C, cfg.mastery_mult)
    setSiteVal("adv_distance", 0x13E19B4, encodeMovW8(cfg.adv_dist))
    setSiteVal("adv_distance", 0x13E19C0, encodeMovW8(cfg.adv_dist))
    setSiteVal("team_chest_mult", 0xED6FF0, cfg.team_mult)
    setSiteVal("rank_doubler_convert", 0xED6E9C, cfg.rank_extra + 1)
    setSiteVal("rank_doubler_convert", 0xED6EBC, cfg.rank_extra + 1)
    setSiteVal("camera_zoom", 0x8C4D84, floatToBits(cfg.zoom_factor))
    setSiteVal("camera_zoom", 0x8C4D9C, floatToBits(cfg.zoom_factor))
end
syncDynamicValues()

local function getPatchState(id)
    local base = findLibBase()
    local p = PATCHES[id]
    if not base or not p then return "off" end
    local addrs = {}
    for i, s in ipairs(p.sites) do addrs[i] = base + s[1] end
    local vals = readDwords(addrs)
    if not vals then return "off" end
    local patched, orig = 0, 0
    for i, s in ipairs(p.sites) do
        local v = vals[i]
        if v == s[3] or (s[4] and v == s[4]) then patched = patched + 1
        elseif v == s[2] then orig = orig + 1 end
    end
    if patched == #p.sites then return "on" end
    if orig == #p.sites then return "off" end
    return "partial"
end

local function setPatch(id, enable)
    local base = findLibBase()
    local p = PATCHES[id]
    if not base or not p then return false, "Không tìm thấy libcocos2dcpp.so" end
    local idx = enable and 3 or 2
    if p.reverse then
        local last = p.sites[#p.sites]
        local rest = {}
        for i = 1, #p.sites - 1 do rest[i] = p.sites[i] end
        if enable then
            if not writeSites(base, rest, 3) then return false, "Lỗi ghi site" end
            if not writeDword(base + last[1], last[3]) then return false, "Lỗi ghi jump" end
        else
            if not writeDword(base + last[1], last[2]) then return false, "Lỗi khôi phục jump" end
            if not writeSites(base, rest, 2) then return false, "Lỗi khôi phục site" end
        end
    else
        if not writeSites(base, p.sites, idx) then return false, "Lỗi ghi patch" end
    end
    writeLog(enable and "ON" or "OFF", id)
    return true
end

local function togglePatch(id, tick)
    local cur = getPatchState(id)
    local target = cur ~= "on"
    local ok, err = setPatch(id, target)
    if ok then
        FX.toast(id .. (target and " -> ON" or " -> OFF"), tick)
    else
        pcall(gg.alert, "Lỗi: " .. tostring(err))
    end
end

local function changeSetting(patchId, fn, tick)
    local wasOn = getPatchState(patchId) == "on"
    if wasOn then setPatch(patchId, false) end
    fn()
    syncDynamicValues()
    saveConfig()
    if wasOn then setPatch(patchId, true) end
    FX.toast("Đã cập nhật " .. patchId, tick)
end

local function askNum(prompt, def, lo, hi, badMsg)
    local ok, res = pcall(gg.prompt, { prompt }, { tostring(def) }, { "number" })
    if not ok or type(res) ~= "table" or res[1] == nil then return nil end
    local n = tonumber(res[1])
    if not n or n < lo or n > hi then
        pcall(gg.alert, badMsg)
        return nil
    end
    return math.floor(n)
end

local function stTag(id)
    local s = getPatchState(id)
    if s == "on" then return "🟢 ON" end
    if s == "partial" then return "🟡 MIX" end
    return "🔴 OFF"
end

-- ---------------------------------------------------------------------------
-- 5. Menus
-- ---------------------------------------------------------------------------
local tick = 0

local function menuGarageMastery()
    while true do
        tick = tick + 1
        local hdr = FX.box("GARAGE / MASTERY / PARTS", {
            "Slots: " .. cfg.garage_slots .. " | XP x" .. cfg.mastery_mult,
            "Dev: " .. M.INFO.developer,
        }, tick)
        local c = gg.choice({
            "🔧 Khe phụ tùng  " .. stTag("garage_slots"),
            "🔢 Đặt số khe (3–50): " .. cfg.garage_slots,
            "♻️ Đặt lại khe mặc định (restore)",
            "⭐ XP Mastery  " .. stTag("mastery_xp_mult"),
            "🔢 Hệ số XP Mastery (1–50): ×" .. cfg.mastery_mult,
            "⏱️ Mở khóa Mastery ngay (Havoc)  " .. stTag("mastery_unlock_now"),
            "🏅 Full Mastery (cấp/XP/perk)  " .. stTag("full_mastery"),
            "♻️ Không trừ scrap  " .. stTag("free_scrap"),
            "🔓 Mở khóa khe tuning  " .. stTag("tuning_slots_unlock"),
            "🧩 2 phụ tùng Mythic/xe  " .. stTag("mythic_2"),
            "⬆️ Max cấp phụ tùng  " .. stTag("max_parts"),
            "🚀 Max nâng cấp xe  " .. stTag("max_upgrades"),
            "← Quay lại",
        }, nil, hdr)
        if not c or c == 13 then return end
        if c == 1 then togglePatch("garage_slots", tick)
        elseif c == 2 then
            local n = askNum("Số khe phụ tùng (3–50):", cfg.garage_slots, LIMITS.garage_slots_min, LIMITS.garage_slots_max, "Nhập 3–50")
            if n then changeSetting("garage_slots", function() cfg.garage_slots = n end, tick) end
        elseif c == 3 then setPatch("garage_slots", false); FX.toast("Đã đặt lại khe mặc định", tick)
        elseif c == 4 then togglePatch("mastery_xp_mult", tick)
        elseif c == 5 then
            local n = askNum("Hệ số XP Mastery (1–50):", cfg.mastery_mult, LIMITS.mastery_mult_min, LIMITS.mastery_mult_max, "Nhập 1–50")
            if n then changeSetting("mastery_xp_mult", function() cfg.mastery_mult = n end, tick) end
        elseif c == 6 then togglePatch("mastery_unlock_now", tick)
        elseif c == 7 then togglePatch("full_mastery", tick)
        elseif c == 8 then togglePatch("free_scrap", tick)
        elseif c == 9 then togglePatch("tuning_slots_unlock", tick)
        elseif c == 10 then togglePatch("mythic_2", tick)
        elseif c == 11 then togglePatch("max_parts", tick)
        elseif c == 12 then togglePatch("max_upgrades", tick)
        end
    end
end

local function menuSocial()
    while true do
        tick = tick + 1
        local hdr = FX.box("TÀI KHOẢN & XÃ HỘI", { "Local patches only" }, tick)
        local c = gg.choice({
            "🔓 Unlock All cục bộ  " .. stTag("unlock_all"),
            "✏️ Đổi tên bỏ qua kiểm tra  " .. stTag("name_ok"),
            "👥 Kết bạn từ mọi hồ sơ  " .. stTag("add_friend"),
            "← Quay lại",
        }, nil, hdr)
        if not c or c == 4 then return end
        if c == 1 then togglePatch("unlock_all", tick)
        elseif c == 2 then togglePatch("name_ok", tick)
        elseif c == 3 then togglePatch("add_friend", tick)
        end
    end
end

local function menuAdventure()
    while true do
        tick = tick + 1
        local hdr = FX.box("PHIÊU LƯU & SHOP PHIÊU LƯU", {
            "Dist: " .. cfg.adv_dist .. "m | Team x" .. cfg.team_mult,
        }, tick)
        local c = gg.choice({
            "📏 Quãng đường phiêu lưu  " .. stTag("adv_distance"),
            "🔢 Đặt quãng đường (1–4999m): " .. cfg.adv_dist,
            "🚚 Nhân đóng góp rương đội  " .. stTag("team_chest_mult"),
            "🔢 Hệ số rương đội (1–50): ×" .. cfg.team_mult,
            "🛟 Hồi sinh miễn phí  " .. stTag("free_respawns"),
            "🗺️ Mở toàn bộ bản đồ  " .. stTag("all_maps"),
            "🆓 Shop Phiêu lưu: giá 0  " .. stTag("adv_free_prices"),
            "🚚 Shop Phiêu lưu: mốc 2500 km  " .. stTag("adv_team_km"),
            "🏆 Shop Phiêu lưu: nhân đôi rank ×100  " .. stTag("adv_rank_x100"),
            "← Quay lại",
        }, nil, hdr)
        if not c or c == 10 then return end
        if c == 1 then togglePatch("adv_distance", tick)
        elseif c == 2 then
            local n = askNum("Quãng đường (1–4999m):", cfg.adv_dist, LIMITS.adv_dist_min, LIMITS.adv_dist_max, "Nhập 1–4999")
            if n then changeSetting("adv_distance", function() cfg.adv_dist = n end, tick) end
        elseif c == 3 then togglePatch("team_chest_mult", tick)
        elseif c == 4 then
            local n = askNum("Hệ số rương đội (1–50):", cfg.team_mult, LIMITS.team_mult_min, LIMITS.team_mult_max, "Nhập 1–50")
            if n then changeSetting("team_chest_mult", function() cfg.team_mult = n end, tick) end
        elseif c == 5 then togglePatch("free_respawns", tick)
        elseif c == 6 then togglePatch("all_maps", tick)
        elseif c == 7 then togglePatch("adv_free_prices", tick)
        elseif c == 8 then togglePatch("adv_team_km", tick)
        elseif c == 9 then togglePatch("adv_rank_x100", tick)
        end
    end
end

local function menuZoom()
    while true do
        tick = tick + 1
        local z = clampZoom(cfg.zoom_factor)
        local hdr = FX.box("CAMERA ZOOM", { string.format("Current: ×%.2f (0.25–4.00)", z) }, tick)
        local c = gg.choice({
            "🔎 Bật/Tắt Camera Zoom  " .. stTag("camera_zoom"),
            "➕ Phóng to (−10%)",
            "➖ Thu nhỏ (+10%)",
            "🎯 Nhập số (0.25–4.00)",
            "🔄 Reset ×1.00",
            "← Quay lại",
        }, nil, hdr)
        if not c or c == 6 then return end
        if c == 1 then togglePatch("camera_zoom", tick)
        elseif c == 2 then changeSetting("camera_zoom", function() cfg.zoom_factor = clampZoom(z * 0.9) end, tick)
        elseif c == 3 then changeSetting("camera_zoom", function() cfg.zoom_factor = clampZoom(z * 1.1) end, tick)
        elseif c == 4 then
            local ok, res = pcall(gg.prompt, { "Zoom (0.25–4.00):" }, { tostring(z) }, { "number" })
            if ok and type(res) == "table" and res[1] then
                local v = tonumber(res[1])
                if v and v >= LIMITS.zoom_min and v <= LIMITS.zoom_max then
                    changeSetting("camera_zoom", function() cfg.zoom_factor = clampZoom(v) end, tick)
                else
                    pcall(gg.alert, "Nhập số từ 0.25 đến 4.00")
                end
            end
        elseif c == 5 then changeSetting("camera_zoom", function() cfg.zoom_factor = LIMITS.zoom_default end, tick)
        end
    end
end

local function menuRace()
    while true do
        tick = tick + 1
        local hdr = FX.box("ĐIỀU KHIỂN / KẾT QUẢ", { "Rank extra: +" .. cfg.rank_extra }, tick)
        local c = gg.choice({
            "👻 NoClip  " .. stTag("noclip"),
            "⛽ Xăng vô hạn 100  " .. stTag("infinite_fuel"),
            "🏁 Tự thắng đua  " .. stTag("auto_win"),
            "🏆 Tự thắng Cup (hạng 1)  " .. stTag("cups_autowin"),
            "🚧 Bỏ cổng Cup  " .. stTag("cup_gates"),
            "🏅 Quy đổi Rank Doubler → Rank  " .. stTag("rank_doubler_convert"),
            "🔢 Rank Doubler thêm/race: " .. cfg.rank_extra,
            "🔎 Camera Zoom ▸",
            "← Quay lại",
        }, nil, hdr)
        if not c or c == 9 then return end
        if c == 1 then togglePatch("noclip", tick)
        elseif c == 2 then togglePatch("infinite_fuel", tick)
        elseif c == 3 then togglePatch("auto_win", tick)
        elseif c == 4 then togglePatch("cups_autowin", tick)
        elseif c == 5 then togglePatch("cup_gates", tick)
        elseif c == 6 then togglePatch("rank_doubler_convert", tick)
        elseif c == 7 then
            local n = askNum("Số Rank Doubler thêm (0–1000000):", cfg.rank_extra, LIMITS.rank_extra_min, LIMITS.rank_extra_max, "Nhập 0–1000000")
            if n then changeSetting("rank_doubler_convert", function() cfg.rank_extra = n end, tick) end
        elseif c == 8 then menuZoom()
        end
    end
end

local function menuAntiDetect()
    while true do
        tick = tick + 1
        local hdr = FX.box("CHỐNG PHÁT HIỆN", { "Client guards (rủi ro server vẫn có)" }, tick)
        local c = gg.choice({
            "📡 Stub replay (không đẩy lên server)  " .. stTag("replay_stub"),
            "🛡️ Chặn báo cáo / cờ gian lận  " .. stTag("anti_detect"),
            "💎 Chống check tiền tệ (too_much_gems/coins)  " .. stTag("currency_antidetect"),
            "🏁 Chống báo cáo sự kiện  " .. stTag("event_antidetect"),
            "← Quay lại",
        }, nil, hdr)
        if not c or c == 5 then return end
        if c == 1 then togglePatch("replay_stub", tick)
        elseif c == 2 then togglePatch("anti_detect", tick)
        elseif c == 3 then togglePatch("currency_antidetect", tick)
        elseif c == 4 then togglePatch("event_antidetect", tick)
        end
    end
end

local function mainMenu()
    FX.loading("ANHDEPZAI HUB FX", 6, 55)
    while true do
        tick = tick + 1
        local hdr = FX.box(M.INFO.name .. " - " .. M.INFO.game, { "by " .. M.INFO.developer }, tick)
        local c = gg.choice({
            "🔄 Làm mới / đổi nhiệm vụ hằng ngày ∞  " .. stTag("daily_refill_reroll"),
            "🏠 Gara / Mastery / Phụ tùng ▸",
            "👥 Tài khoản & xã hội ▸",
            "🏔️ Phiêu lưu & Shop Phiêu lưu ▸",
            "🏁 Điều khiển / kết quả & Zoom ▸",
            "🛡️ Chống phát hiện ▸",
            "🧹 Tắt toàn bộ patch",
            "✕ Thoát",
        }, nil, hdr)
        if not c or c == 8 then FX.toast("Tạm biệt — " .. M.INFO.developer, tick); return end
        if c == 1 then togglePatch("daily_refill_reroll", tick)
        elseif c == 2 then menuGarageMastery()
        elseif c == 3 then menuSocial()
        elseif c == 4 then menuAdventure()
        elseif c == 5 then menuRace()
        elseif c == 6 then menuAntiDetect()
        elseif c == 7 then
            for id in pairs(PATCHES) do setPatch(id, false) end
            FX.toast("Đã tắt toàn bộ patch", tick)
        end
    end
end

M.patches = PATCHES
M.cfg = cfg
M.get_state = getPatchState
M.set_patch = setPatch
M.run = mainMenu

if not rawget(_G, "ANHDEPZAI_MODULE_ONLY") then
    local base = findLibBase()
    if not base then
        pcall(gg.alert, "Không tìm thấy " .. M.INFO.lib)
        return
    end
    local machine = (function()
        local ok, res = pcall(gg.getValues, { { address = base + 18, flags = WORD } })
        if not ok or type(res) ~= "table" or type(res[1]) ~= "table" then return nil end
        return (toU32(res[1].value) or 0) % 65536
    end)()
    if machine and machine ~= 183 then
        pcall(gg.alert, string.format("Mục tiêu không phải arm64 (e_machine=0x%X)", machine))
        return
    end
    mainMenu()
end

return M
