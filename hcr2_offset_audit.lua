-- hcr2_offset_audit.lua - Kiểm tra base, e_machine, anchors & trạng thái patch
-- Developer: ANHDEPZAI 🇻🇳 (anh2k9VN)

local DWORD = gg.TYPE_DWORD
local WORD = gg.TYPE_WORD
local TWO32 = 0x100000000
local REPORT_PATH = "/sdcard/anhdepzai_hcr2_audit.txt"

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

local ranges = gg.getRangesList("*libcocos2dcpp.so*") or {}
local bases = {}
for _, r in ipairs(ranges) do
    if type(r) == "table" and type(r.start) == "number" then
        bases[#bases + 1] = r.start
    end
end
table.sort(bases)

local lines = {
    "=== ANHDEPZAI HCR2 OFFSET AUDIT ===",
    "Time: " .. os.date("%Y-%m-%d %H:%M:%S"),
    "Ranges found: " .. tostring(#bases),
}

if #bases == 0 then
    lines[#lines + 1] = "ERROR: libcocos2dcpp.so not found"
else
    local base = bases[1]
    lines[#lines + 1] = string.format("Base: 0x%X", base)
    local mRes = gg.getValues({ { address = base + 18, flags = WORD } })
    local mach = (mRes and mRes[1] and toU32(mRes[1].value) or 0) % 65536
    lines[#lines + 1] = string.format("e_machine: %d (0x%X)", mach, mach)

    local req, matched = {}, 0
    for i, a in ipairs(ANCHORS) do req[i] = { address = base + a[1], flags = DWORD } end
    local vals = gg.getValues(req)
    for i, a in ipairs(ANCHORS) do
        local got = vals and vals[i] and toU32(vals[i].value) or nil
        local ok = (got == a[2])
        if ok then matched = matched + 1 end
        lines[#lines + 1] = string.format("Anchor #%d +0x%X: got=0x%08X exp=0x%08X [%s]",
            i, a[1], got or 0, a[2], ok and "OK" or "MISMATCH")
    end
    lines[#lines + 1] = string.format("Summary: %d/%d anchors matched", matched, #ANCHORS)
end

local out = table.concat(lines, "\n")
local f = io.open(REPORT_PATH, "w")
if f then f:write(out); f:close() end
gg.copyText(out, false)
gg.alert(out .. "\n\nĐã lưu: " .. REPORT_PATH .. " & copy clipboard.")
