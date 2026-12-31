-- hcr2_multi_loader.lua - Loader nhiều phần cho ANHDEPZAI HUB
-- Developer: ANHDEPZAI 🇻🇳 (anh2k9VN)

local CHUNKS = {
    { name = "fx_api", local_path = "/sdcard/fx_api.lua", url = "" },
    { name = "features_fx", local_path = "/sdcard/anhdepzai_hcr2_features_fx.lua", url = "" },
}

local function fetchChunk(item)
    if item.local_path then
        local f = io.open(item.local_path, "r")
        if f then
            local s = f:read("*a")
            f:close()
            if s and #s > 0 then return s, "local" end
        end
    end
    if item.url and item.url ~= "" and gg.makeRequest then
        local resp = gg.makeRequest(item.url)
        if resp and resp.content and #resp.content > 0 then
            return resp.content, "remote"
        end
    end
    return nil, "missing"
end

for _, item in ipairs(CHUNKS) do
    local src, mode = fetchChunk(item)
    if not src then
        gg.alert("Thiếu chunk: " .. item.name)
        return
    end
    local fn, err = load(src, "@" .. item.name)
    if not fn then
        gg.alert("Lỗi biên dịch " .. item.name .. ": " .. tostring(err))
        return
    end
    if item.name == "features_fx" then
        _G.ANHDEPZAI_MODULE_ONLY = false
    end
    local ok, mod = pcall(fn)
    if not ok then
        gg.alert("Lỗi chạy " .. item.name .. ": " .. tostring(mod))
        return
    end
    if item.name == "fx_api" then
        _G.ANHDEPZAI_FX = mod
    end
    gg.toast("Loaded " .. item.name .. " (" .. mode .. ")")
end
