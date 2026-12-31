-- hcr2_safe_lite.lua - Bản rút gọn ít rủi ro hơn (Garage/Mastery/Parts/Zoom)
-- Developer: ANHDEPZAI 🇻🇳 (anh2k9VN)

_G.ANHDEPZAI_MODULE_ONLY = true
local ok, hub = pcall(dofile, "/sdcard/anhdepzai_hcr2_features_fx.lua")
if not ok or type(hub) ~= "table" then
    gg.alert("Không tìm thấy /sdcard/anhdepzai_hcr2_features_fx.lua")
    return
end

local SAFE_IDS = {
    "garage_slots",
    "mastery_xp_mult",
    "mastery_unlock_now",
    "full_mastery",
    "free_scrap",
    "tuning_slots_unlock",
    "mythic_2",
    "max_parts",
    "max_upgrades",
    "camera_zoom",
}

local function st(id)
    local s = hub.get_state(id)
    if s == "on" then return "🟢 ON" end
    if s == "partial" then return "🟡 MIX" end
    return "🔴 OFF"
end

while true do
    local items = {}
    for _, id in ipairs(SAFE_IDS) do
        items[#items + 1] = id .. "  " .. st(id)
    end
    items[#items + 1] = "🧹 Tắt nhóm Safe"
    items[#items + 1] = "✕ Thoát"

    local c = gg.choice(items, nil, "ANHDEPZAI SAFE LITE - HCR2 1.77.2")
    if not c or c == #items then return end
    if c == #items - 1 then
        for _, id in ipairs(SAFE_IDS) do hub.set_patch(id, false) end
        gg.toast("Đã tắt nhóm Safe")
    else
        local id = SAFE_IDS[c]
        local target = hub.get_state(id) ~= "on"
        local res, err = hub.set_patch(id, target)
        if res then
            gg.toast(id .. (target and " -> ON" or " -> OFF"))
        else
            gg.alert("Lỗi: " .. tostring(err))
        end
    end
end
