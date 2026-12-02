if not gg then
    print("❌ Lỗi: Script này phải chạy bên trong GameGuardian!")
    return
end

local KEY_LEN = 24

local function printFinish(statusText, detailText)
    print("==========================================")
    print(" KẾT THÚC SCRIPT — " .. tostring(statusText or "HOÀN TẤT"))
    if detailText and detailText ~= "" then
        print(detailText)
    end
    print("🇦 🇳 🇭 🇩 🇪 🇵 🇿 🇦 🇮 — by @anhdepzai")
    print("==========================================")
end

local function getDefaultHeader(verTitle)
    local dateTimeNow = os.date("%d/%m/%Y %H:%M:%S")
    return "\n\n\n\n\n"
        .. "-- 🇦 🇳 🇭 🇩 🇪 🇵 🇿 🇦 🇮\n\n"
        .. "-- Zalo: 0334741203\n\n"
        .. "-- Made by ANHDEPZAI 🇻🇳 (anh2k9VN)\n\n"
        .. "-- CONTACT & SUPPORT: Telegram\n\n"
        .. "-- Telegram chat: t.me/anhdepzai360\n\n"
        .. "--Telegram: t.me/anhdepzai36\n\n"
        .. "--Tik tok: https://www.tiktok.com/@anh_dep_zai36?_r=1&_t=ZS-9BTutYlqnhM\n\n"
        .. "--Discord: https://discord.gg/sJdZuHVf\n\n"
        .. "┌───────────☄◌☄───────────┐\n\n"
        .. "  𝙼𝚊𝚍𝚎 𝚏𝚘𝚛: 𝙷𝚒𝚕𝚕 𝙲𝚕𝚒𝚖𝚋 𝚁𝚊𝚌𝚒𝚗𝚐 𝟸\n\n"
        .. "        𝙶𝚊𝚖𝚎 𝚟𝚎𝚛𝚜𝚒𝚘𝚗: 1.76.1\n\n"
        .. "      " .. dateTimeNow .. "\n\n"
        .. "       𝙳𝚎𝚟𝚎𝚕𝚘𝚙𝚎𝚛: 𝙰𝙽𝙷𝙳𝙴𝙿𝚉𝙰𝙸\n\n"
        .. "          𝙼𝚊𝚍𝚎 𝙸𝚗 𝚅𝚒𝚎𝚝𝚗𝚊𝚖\n\n"
        .. "└───────────☄◌☄───────────┘\n\n\n\n"
end

-- ---------- Tiện ích chung ----------
local function getAutoOutputPath(inputPath, tag, multi)
    local suffix = multi and ("_" .. tag .. "_✅.lua") or "_✅.lua"
    if not inputPath or inputPath == "" then
        return "/storage/emulated/0/Download/Script_Protected_" .. tag .. ".lua"
    end
    if inputPath:sub(-4):lower() == ".lua" then
        return inputPath:sub(1, -5) .. suffix
    end
    return inputPath .. suffix
end

local _seedCounter = 0
local function randomBytes(n)
    _seedCounter = _seedCounter + 1
    local seed = os.time() + math.floor(os.clock() * 1000000) + (_seedCounter * 7919)
    math.randomseed(seed)
    for _ = 1, 11 do
        math.random()
    end
    local t = {}
    for i = 1, n do
        t[i] = math.random(1, 255)
    end
    return t
end

local function toEscaped(bytes)
    local parts = {}
    for i = 1, #bytes do
        parts[i] = string.format("\\%03d", bytes[i])
    end
    return table.concat(parts)
end

-- Hàm trộn bit/byte tương thích chéo Lua 5.1 -> 5.5 và LuaJ (GG)
local function portableBxor(a, b)
    if bit32 and bit32.bxor then
        return bit32.bxor(a, b) % 256
    end
    if bit and bit.bxor then
        return bit.bxor(a, b) % 256
    end
    local r = 0
    for i = 0, 7 do
        local p = 2 ^ i
        if ((a / p) % 2 >= 1) ~= ((b / p) % 2 >= 1) then
            r = r + p
        end
    end
    return r
end

local function stepMask(bxorFn, keyBytes, i, salt, prevCipher)
    local n = #keyBytes
    local kBase = keyBytes[((i - 1) % n) + 1]
    local kShift = keyBytes[((i + salt - 1) % n) + 1]
    local modMix = (i * 37 + salt * 11 + prevCipher * 7) % 256
    local m1 = bxorFn(kBase, modMix)
    local m2 = (m1 + kShift + (i % 13)) % 256
    return bxorFn(m2, (salt * 19 + i) % 256)
end

local function decryptBytes(bxorFn, keyBytes, encBytes, salt)
    local out = {}
    local h1, h2 = 0, 1
    local prev = salt
    for i = 1, #encBytes do
        local curEnc = encBytes[i]
        local k = stepMask(bxorFn, keyBytes, i, salt, prev)
        local c = bxorFn(curEnc, k)
        out[i] = c
        prev = curEnc
        h1 = (h1 * 137 + c) % 2147483647
        h2 = (h2 * 257 + c + i) % 2147483647
    end
    return out, h1, h2
end

-- Loader ẩn bước nạp theo phong cách V3 (string.char + tra cứu môi trường + hàm gọi gián tiếp)
local BASE_BODY_51 = [[
local _t, _p, _c, _d = type, pcall, string.char, string.dump
local _env = _G or (getfenv and getfenv(0))
local _p1 = _c(108, 111, 97, 100)
local _p2 = _c(115, 116, 114, 105, 110, 103)
local _fnL = _env and (_env[_p2 .. _p1] or _env[_p1])
if _t(_fnL) ~= _c(102, 117, 110, 99, 116, 105, 111, 110) then
    error(_c(76, 111, 97, 100, 101, 114, 32, 101, 114, 114, 111, 114))
end
if _t(_d) == _c(102, 117, 110, 99, 116, 105, 111, 110) and _p(_d, _fnL) then
    error(_c(72, 111, 111, 107, 32, 101, 114, 114, 111, 114))
end

local _x = function(a, b)
    if bit32 and bit32.bxor then return bit32.bxor(a, b) % 256 end
    if bit and bit.bxor then return bit.bxor(a, b) % 256 end
    local r = 0
    for i = 0, 7 do
        local p = 2 ^ i
        if ((a / p) % 2 >= 1) ~= ((b / p) % 2 >= 1) then r = r + p end
    end
    return r
end

local function _msk(kb, ks, i, s, pv)
    local mm = (i * 37 + s * 11 + pv * 7) % 256
    local m1 = _x(kb, mm)
    local m2 = (m1 + ks + (i % 13)) % 256
    return _x(m2, (s * 19 + i) % 256)
end

local _n, _o, _h1, _h2, _pv = #_K, {}, 0, 1, _S
for i = 1, #_B do
    local _ce = _B:byte(i)
    local _kb = _K:byte(((i - 1) % _n) + 1)
    local _ks = _K:byte(((i + _S - 1) % _n) + 1)
    local _c1 = _x(_ce, _msk(_kb, _ks, i, _S, _pv))
    _o[i] = _c(_c1)
    _pv = _ce
    _h1 = (_h1 * 137 + _c1) % 2147483647
    _h2 = (_h2 * 257 + _c1 + i) % 2147483647
end

if _h1 ~= _C1 or _h2 ~= _C2 or #_o ~= _L then
    _B, _K, _o = nil, nil, nil
    error(_c(83, 99, 114, 105, 112, 116, 32, 101, 114, 114, 111, 114))
end

local _mid = math.floor(#_o / 2)
local _partA = table.concat(_o, "", 1, _mid)
local _partB = table.concat(_o, "", _mid + 1, #_o)
_B, _K, _S, _C1, _C2, _L, _o = nil, nil, nil, nil, nil, nil, nil

local function _runChunk(a, b, ...)
    local _lk, _er = _fnL(a .. b)
    a, b = nil, nil
    if _t(_lk) ~= _c(102, 117, 110, 99, 116, 105, 111, 110) then
        error(tostring(_er))
    end
    return _lk(...)
end

return _runChunk(_partA, _partB, ...)
]]

local BASE_BODY_52_PLUS = [[
local _t, _p, _c, _d = type, pcall, string.char, string.dump
local _env = _ENV or _G or (getfenv and getfenv(0))
local _p1 = _c(108, 111, 97, 100)
local _p2 = _c(115, 116, 114, 105, 110, 103)
local _fnL = _env and (_env[_p1] or _env[_p2])
if _t(_fnL) ~= _c(102, 117, 110, 99, 116, 105, 111, 110) then
    error(_c(76, 111, 97, 100, 101, 114, 32, 101, 114, 114, 111, 114))
end
if _t(_d) == _c(102, 117, 110, 99, 116, 105, 111, 110) and _p(_d, _fnL) then
    error(_c(72, 111, 111, 107, 32, 101, 114, 114, 111, 114))
end

local _x = (function()
    local _expr = _c(114,101,116,117,114,110,32,102,117,110,99,116,105,111,110,40,97,44,98,41,32,114,101,116,117,114,110,32,40,97,126,98,41,38,48,120,70,70,32,101,110,100)
    local _okC, _f = _p(_fnL, _expr)
    if _okC and _t(_f) == _c(102, 117, 110, 99, 116, 105, 111, 110) then
        local ok, fn = _p(_f)
        if ok and _t(fn) == _c(102, 117, 110, 99, 116, 105, 111, 110) then return fn end
    end
    if bit32 and bit32.bxor then
        return function(a, b) return bit32.bxor(a, b) % 256 end
    end
    if bit and bit.bxor then
        return function(a, b) return bit.bxor(a, b) % 256 end
    end
    return function(a, b)
        local r = 0
        for i = 0, 7 do
            local p = 2 ^ i
            if ((a / p) % 2 >= 1) ~= ((b / p) % 2 >= 1) then r = r + p end
        end
        return r
    end
end)()

local function _msk(kb, ks, i, s, pv)
    local mm = (i * 37 + s * 11 + pv * 7) % 256
    local m1 = _x(kb, mm)
    local m2 = (m1 + ks + (i % 13)) % 256
    return _x(m2, (s * 19 + i) % 256)
end

local _n, _o, _h1, _h2, _pv = #_K, {}, 0, 1, _S
for i = 1, #_B do
    local _ce = _B:byte(i)
    local _kb = _K:byte(((i - 1) % _n) + 1)
    local _ks = _K:byte(((i + _S - 1) % _n) + 1)
    local _c1 = _x(_ce, _msk(_kb, _ks, i, _S, _pv))
    _o[i] = _c(_c1)
    _pv = _ce
    _h1 = (_h1 * 137 + _c1) % 2147483647
    _h2 = (_h2 * 257 + _c1 + i) % 2147483647
end

if _h1 ~= _C1 or _h2 ~= _C2 or #_o ~= _L then
    _B, _K, _o = nil, nil, nil
    error(_c(83, 99, 114, 105, 112, 116, 32, 101, 114, 114, 111, 114))
end

local _mid = math.floor(#_o / 2)
local _partA = table.concat(_o, "", 1, _mid)
local _partB = table.concat(_o, "", _mid + 1, #_o)
_B, _K, _S, _C1, _C2, _L, _o = nil, nil, nil, nil, nil, nil, nil

local function _runChunk(a, b, ...)
    local _lk, _er
    if _ENV then
        _lk, _er = _fnL(a .. b, _c(61, 104, 105, 100, 100, 101, 110), _c(98, 116), _ENV)
    else
        _lk, _er = _fnL(a .. b)
    end
    a, b = nil, nil
    if _t(_lk) ~= _c(102, 117, 110, 99, 116, 105, 111, 110) then
        error(tostring(_er))
    end
    return _lk(...)
end

return _runChunk(_partA, _partB, ...)
]]

local function compile52PlusSource(src)
    if _ENV then
        return load(src, "=(load)", "t", _ENV)
    end
    return (loadstring or load)(src)
end

local function compile52PlusLoader(code)
    if _ENV then
        return load(code, "=(loader)", "t", _ENV)
    end
    return (loadstring or load)(code)
end

-- ---------- Cấu hình riêng từng kiểu Lua ----------
local LUA_PROFILES = {
    ["5.1"] = {
        label = "Lua 5.1",
        tag = "51",
        verTitle = "𝚕𝚞𝚊",
        compileSource = function(src)
            local loadFn = loadstring or load
            return loadFn(src)
        end,
        compileLoader = function(code)
            local loadFn = loadstring or load
            return loadFn(code)
        end,
        bxor = portableBxor,
        body = BASE_BODY_51,
        doneMsg = function(outputPath, size)
            return "✅ MÃ HÓA LUA 5.1 THÀNH CÔNG!\n\n📁 " .. outputPath
                .. "\n📦 Kích thước: " .. size .. " byte"
                .. "\n🛡️ Ẩn nạp kiểu V3 + Header dưới LuaR + chống hook/dump"
                .. "\n\n—꧁ by @anhdepzai ꧂—"
        end
    },

    ["5.2"] = {
        label = "Lua 5.2",
        tag = "52",
        verTitle = "𝚕𝚞𝚊 𝟻.𝟸",
        compileSource = compile52PlusSource,
        compileLoader = compile52PlusLoader,
        bxor = portableBxor,
        body = BASE_BODY_52_PLUS,
        doneMsg = function(outputPath, size)
            return "✅ MÃ HÓA LUA 5.2 THÀNH CÔNG!\n\n📁 " .. outputPath
                .. "\n📦 Kích thước: " .. size .. " byte"
                .. "\n🛡️ Ẩn nạp kiểu V3 + Header dưới LuaR + chống hook/dump"
                .. "\n\n—꧁ by @anhdepzai ꧂—"
        end
    },

    ["5.3"] = {
        label = "Lua 5.3",
        tag = "53",
        verTitle = "𝚕𝚞𝚊 𝟻.𝟹",
        compileSource = compile52PlusSource,
        compileLoader = compile52PlusLoader,
        bxor = portableBxor,
        body = BASE_BODY_52_PLUS,
        doneMsg = function(outputPath, size)
            return "✅ MÃ HÓA LUA 5.3 THÀNH CÔNG!\n\n📁 " .. outputPath
                .. "\n📦 Kích thước: " .. size .. " byte"
                .. "\n🛡️ Ẩn nạp kiểu V3 + Header dưới LuaR + chống hook/dump"
                .. "\n\n—꧁ by @anhdepzai ꧂—"
        end
    },

    ["5.4"] = {
        label = "Lua 5.4",
        tag = "54",
        verTitle = "𝚕𝚞𝚊 𝟻.𝟺",
        compileSource = compile52PlusSource,
        compileLoader = compile52PlusLoader,
        bxor = portableBxor,
        body = BASE_BODY_52_PLUS,
        doneMsg = function(outputPath, size)
            return "✅ MÃ HÓA LUA 5.4 THÀNH CÔNG!\n\n📁 " .. outputPath
                .. "\n📦 Kích thước: " .. size .. " byte"
                .. "\n🛡️ Ẩn nạp kiểu V3 + Header dưới LuaR + chống hook/dump"
                .. "\n\n—꧁ by @anhdepzai ꧂—"
        end
    },

    ["5.5"] = {
        label = "Lua 5.5",
        tag = "55",
        verTitle = "𝚕𝚞𝚊 𝟻.𝟻",
        compileSource = compile52PlusSource,
        compileLoader = compile52PlusLoader,
        bxor = portableBxor,
        body = BASE_BODY_52_PLUS,
        doneMsg = function(outputPath, size)
            return "✅ MÃ HÓA LUA 5.5 THÀNH CÔNG!\n\n📁 " .. outputPath
                .. "\n📦 Kích thước: " .. size .. " byte"
                .. "\n🛡️ Ẩn nạp kiểu V3 + Header dưới LuaR + chống hook/dump"
                .. "\n\n—꧁ by @anhdepzai ꧂—"
        end
    }
}

-- ---------- Mã hóa chính theo kiểu Lua ----------
local function encryptWithProfile(sourceCode, outputPath, profile)
    if sourceCode:sub(1, 3) == "\239\187\191" then
        sourceCode = sourceCode:sub(4)
    end

    local func, syntaxErr = profile.compileSource(sourceCode)
    if not func then
        gg.alert("❌ Code gốc bị lỗi cú pháp " .. profile.label .. ":\n\n" .. tostring(syntaxErr))
        return false
    end

    local ok, raw = pcall(string.dump, func, true)
    if not ok or not raw then
        ok, raw = pcall(string.dump, func)
    end
    if not ok or not raw then
        gg.alert("❌ Không thể biên dịch sang Bytecode " .. profile.label .. "!")
        return false
    end

    local key = randomBytes(KEY_LEN)
    local salt = randomBytes(1)[1]
    local rawBytes, enc = {}, {}
    local h1, h2 = 0, 1
    local prev = salt

    for i = 1, #raw do
        local b = raw:byte(i)
        rawBytes[i] = b
        local k = stepMask(profile.bxor, key, i, salt, prev)
        local c = profile.bxor(b, k)
        enc[i] = c
        prev = c
        h1 = (h1 * 137 + b) % 2147483647
        h2 = (h2 * 257 + b + i) % 2147483647
    end

    local back, backH1, backH2 = decryptBytes(profile.bxor, key, enc, salt)
    if backH1 ~= h1 or backH2 ~= h2 or #back ~= #rawBytes then
        gg.alert("❌ Tự kiểm thử giải mã thất bại!")
        return false
    end

    local headerText = getDefaultHeader(profile.verTitle or profile.label)
    local headerConst = string.format("local _INFO = %q\n", headerText)
    local vars = string.format(
        "local _K,_B,_S,_C1,_C2,_L=\"%s\",\"%s\",%d,%d,%d,%d\n",
        toEscaped(key),
        toEscaped(enc),
        salt,
        h1,
        h2,
        #rawBytes
    )

    local loaderCode = headerConst .. vars .. profile.body
    local loaderFunc, lerr = profile.compileLoader(loaderCode)
    if not loaderFunc then
        gg.alert("❌ Loader bị lỗi:\n" .. tostring(lerr))
        return false
    end

    local dok, dres = pcall(string.dump, loaderFunc, true)
    if not dok or not dres then
        dok, dres = pcall(string.dump, loaderFunc)
    end
    if not dok or not dres then
        gg.alert("❌ Không thể đóng gói loader sang bytecode ẩn! Đã hủy ghi file để tránh lộ code.")
        return false
    end

    local out, err = io.open(outputPath, "wb")
    if not out then
        gg.alert("❌ Lỗi tạo file:\n" .. tostring(err))
        return false
    end
    out:write(dres)
    out:close()

    gg.alert(profile.doneMsg(outputPath, #dres))
    return true
end

local function main()
    if gg.isVisible() then
        gg.setVisible(false)
    end

    local p = gg.prompt({
        "Chọn File",
        "Lua 5.1",
        "Lua 5.2",
        "Lua 5.3",
        "Lua 5.4",
        "Lua 5.5"
    }, {
        "/storage/emulated/0/by @anhdepzai.lua",
        false,
        false,
        false,
        false,
        false
    }, {
        "file",
        "checkbox",
        "checkbox",
        "checkbox",
        "checkbox",
        "checkbox"
    })

    if not p or not p[1] or p[1] == "" then
        printFinish("ĐÃ HỦY", "Người dùng đã hủy hoặc chưa chọn file.")
        return
    end

    local selected = {}
    if p[2] then table.insert(selected, "5.1") end
    if p[3] then table.insert(selected, "5.2") end
    if p[4] then table.insert(selected, "5.3") end
    if p[5] then table.insert(selected, "5.4") end
    if p[6] then table.insert(selected, "5.5") end

    if #selected == 0 then
        gg.alert("⚠️ Vui lòng tick ít nhất 1 kiểu Lua!")
        printFinish("DỪNG LẠI", "Chưa chọn kiểu Lua nào để mã hóa.")
        return
    end

    local f, err = io.open(p[1], "rb")
    if not f then
        gg.alert("❌ Không mở được file gốc: " .. tostring(err))
        printFinish("LỖI MỞ FILE", "File gốc: " .. tostring(p[1]) .. " | Lỗi: " .. tostring(err))
        return
    end
    local src = f:read("*a")
    f:close()

    local multi = (#selected > 1)
    local successList = {}
    local failList = {}

    for _, verKey in ipairs(selected) do
        local prof = LUA_PROFILES[verKey]
        local outPath = getAutoOutputPath(p[1], prof.tag, multi)
        local ok = encryptWithProfile(src, outPath, prof)
        if ok then
            table.insert(successList, prof.label .. " -> " .. outPath)
            print("✅ Đã xuất [" .. prof.label .. "]: " .. outPath)
        else
            table.insert(failList, prof.label)
            print("❌ Thất bại [" .. prof.label .. "]")
        end
    end

    local summary = "Tổng chọn: " .. #selected .. " | Thành công: " .. #successList .. " | Lỗi: " .. #failList
    if #successList > 0 then
        summary = summary .. "\nFile đã tạo:\n - " .. table.concat(successList, "\n - ")
    end
    printFinish(#successList > 0 and "MÃ HÓA XONG" or "KHÔNG THÀNH CÔNG", summary)
end

main()
