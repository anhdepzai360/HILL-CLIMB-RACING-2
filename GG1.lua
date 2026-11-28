if not gg then
    print("❌ Lỗi: Script này phải chạy bên trong GameGuardian!")
    return
end

local KEY_LEN = 32
local CHUNK_BYTES = 1 -- 1 byte/dòng
local MAX_ROWS_PER_BLOCK = 180 -- Tự tách khối mới để không bị giới hạn hàm/prototype khi file lớn

local function printFinish(statusText, detailText)
    print("==========================================")
    print("🏁 KẾT THÚC SCRIPT — " .. tostring(statusText or "HOÀN TẤT"))
    if detailText and detailText ~= "" then
        print(detailText)
    end
    print("🇦 🇳 🇭 🇩 🇪 🇵 🇿 🇦 🇮 — by @anhdepzai")
    print("==========================================")
end

local function getDefaultHeader(verTitle)
    return [[





-- 🇦 🇳 🇭 🇩 🇪 🇵 🇿 🇦 🇮

-- Zalo: 0334741203

-- Made by ANHDEPZAI 🇻🇳 (anh2k9VN)

-- CONTACT & SUPPORT: Telegram

-- Telegram chat: t.me/anhdepzai360

-- Telegram: t.me/anhdepzai36

-- Tik tok: https://www.tiktok.com/@anh_dep_zai36?_r=1&_t=ZS-9BTutYlqnhM

-- Discord: https://discord.gg/sJdZuHVf
┌───────────☄◌☄───────────┐
  𝙼𝚊𝚍𝚎 𝚏𝚘𝚛: 𝙷𝚒𝚕𝚕 𝙲𝚕𝚒𝚖𝚋 𝚁𝚊𝚌𝚒𝚗𝚐 𝟸
        𝙶𝚊𝚖𝚎 𝚟𝚎𝚛𝚜𝚒𝚘𝚗: 1.76.1
      𝙴𝚗𝚌𝚛𝚢𝚙𝚝𝚒𝚘𝚗 𝚏𝚒𝚕𝚎 ]] .. verTitle .. [[

       𝙳𝚎𝚟𝚎𝚕𝚘𝚙𝚎𝚛: 𝙰𝙽𝙷𝙳𝙴𝙿𝚉𝙰𝙸
          𝙼𝚊𝚍𝚎 𝙸𝚗 𝚅𝚒𝚎𝚝𝚗𝚊𝚖
└───────────☄◌☄───────────┘


]]
end

-- ---------- Tiện ích chung ----------
local function fileExists(path)
    if not path or path == "" then return false end
    local f = io.open(path, "rb")
    if f then
        f:close()
        return true
    end
    return false
end

local function resolveUniqueOutputPath(targetPath)
    if not fileExists(targetPath) then
        return targetPath
    end

    local base, ext = targetPath:match("^(.*)(%.[^./\\]+)$")
    if not base or not ext then
        base = targetPath
        ext = ""
    end

    local idx = 1
    while true do
        local candidate = string.format("%s(%d)%s", base, idx, ext)
        if not fileExists(candidate) then
            return candidate
        end
        idx = idx + 1
    end
end

local function getAutoOutputPath(inputPath, tag, multi)
    local suffix = multi and ("_" .. tag .. "_✅.lua") or "_✅.lua"
    local rawPath
    if not inputPath or inputPath == "" then
        rawPath = "/sdcard/Download/Script_Protected_" .. tag .. "_✅.lua"
    elseif inputPath:sub(-4):lower() == ".lua" then
        rawPath = inputPath:sub(1, -5) .. suffix
    else
        rawPath = inputPath .. suffix
    end
    return resolveUniqueOutputPath(rawPath)
end

local function makeBxor(loadFn)
    if loadFn then
        local fn = loadFn("return function(a, b) return (a ~ b) & 0xFF end")
        if fn then
            local ok, f = pcall(fn)
            if ok and type(f) == "function" then
                return f
            end
        end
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
end

local DEFAULT_BXOR = makeBxor(loadstring or load)

do
    local rawStr = tostring({}) or ""
    local hexMatch = rawStr:match(":%s*(%x+)") or rawStr:match("(%x+)")
    local addrNum = hexMatch and tonumber(hexMatch, 16) or 0
    local clk = tonumber(os.clock()) or 0
    local tm = tonumber(os.time()) or 0
    local seed = (tm * 1000 + math.floor(clk * 1000000) + (addrNum % 65535)) % 2147483647
    if seed <= 0 then seed = 135792468 end
    math.randomseed(seed)
    for _ = 1, 13 do math.random() end
end

local function randomBytes(n)
    local t = {}
    for i = 1, n do
        local mix = (math.random(1, 255) + i * 17) % 255 + 1
        t[i] = DEFAULT_BXOR(math.random(1, 255), mix)
        if t[i] == 0 then t[i] = 97 end
    end
    return t
end

local function escapeSlice(bytes, startIdx, endIdx)
    local parts = {}
    local idx = 1
    for i = startIdx, endIdx do
        parts[idx] = string.format("\\%03d", bytes[i])
        idx = idx + 1
    end
    return table.concat(parts)
end

local function buildUnlimitedMultiLinePayload(encBytes, stepSize)
    stepSize = stepSize or CHUNK_BYTES
    local outLines = {}
    local total = #encBytes
    local pos = 1
    local blockIdx = 1
    local row = 1
    local blockCalls = {}

    while pos <= total do
        local blkName = "_BLK" .. blockIdx
        blockCalls[#blockCalls + 1] = blkName .. "(_G_OUT)"
        outLines[#outLines + 1] = "local function " .. blkName .. "(dst)"

        local countInBlock = 0
        while pos <= total and countInBlock < MAX_ROWS_PER_BLOCK do
            local stopPos = pos + stepSize - 1
            if stopPos > total then stopPos = total end
            outLines[#outLines + 1] = "  dst[#dst + 1] = \"" .. escapeSlice(encBytes, pos, stopPos) .. "\""
            if row % 16 == 0 then
                outLines[#outLines + 1] = "  -- " .. string.format("%04X", (row * 13 + total) % 65535)
            end
            row = row + 1
            countInBlock = countInBlock + 1
            pos = stopPos + 1
        end

        outLines[#outLines + 1] = "end"
        blockIdx = blockIdx + 1
    end

    outLines[#outLines + 1] = "local _G_OUT = {}"
    for i = 1, #blockCalls do
        outLines[#outLines + 1] = blockCalls[i]
    end
    outLines[#outLines + 1] = "local _B = table.concat(_G_OUT)"
    return table.concat(outLines, "\n")
end

local function stepMask(bxorFn, keyBytes, i, salt, fb)
    local n = #keyBytes
    local kBase = keyBytes[((i - 1) % n) + 1]
    local kShift = keyBytes[((i + salt - 1) % n) + 1]
    local kFb = keyBytes[((i + fb - 1) % n) + 1]
    local modMix = (i * 29 + salt * 7 + fb * 11) % 256
    return bxorFn(bxorFn(bxorFn(kBase, modMix), kShift), kFb)
end

local function encryptBytes(bxorFn, keyBytes, plainBytes, salt)
    local enc = {}
    local hash, fb, sumChk = 0, salt, 0
    for i = 1, #plainBytes do
        local b = plainBytes[i]
        local k = stepMask(bxorFn, keyBytes, i, salt, fb)
        local c = bxorFn(b, k)
        enc[i] = c
        fb = c
        hash = (hash * 137 + b + (i % 31)) % 2147483647
        sumChk = bxorFn((sumChk + b * ((i % 19) + 1)) % 256, c)
    end
    return enc, hash, sumChk
end

local function decryptBytes(bxorFn, keyBytes, encBytes, salt)
    local out = {}
    local hash, fb, sumChk = 0, salt, 0
    for i = 1, #encBytes do
        local c = encBytes[i]
        local k = stepMask(bxorFn, keyBytes, i, salt, fb)
        local b = bxorFn(c, k)
        out[i] = b
        fb = c
        hash = (hash * 137 + b + (i % 31)) % 2147483647
        sumChk = bxorFn((sumChk + b * ((i % 19) + 1)) % 256, c)
    end
    return out, hash, sumChk
end

local function makeDoneMessage(title, outputPath, content, salt)
    local lineCount = 1
    for _ in content:gmatch("\n") do lineCount = lineCount + 1 end
    return "✅ " .. title .. " THÀNH CÔNG!\n\n📁 " .. outputPath
        .. "\n📦 Kích thước: " .. #content .. " byte"
        .. "\n📄 Số dòng: " .. lineCount .. " dòng"
        .. "\n🔑 Key len: " .. KEY_LEN .. " | Salt: " .. salt
        .. "\n✔️ Kiểm tra toàn vẹn: PASS"
        .. "\n\n—꧁ by @anhdepzai ꧂—"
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
        bxor = makeBxor(loadstring or load),
        body = [[
local _bx = (function()
    if bit32 and bit32.bxor then return function(a,b) return bit32.bxor(a,b)%256 end end
    if bit and bit.bxor then return function(a,b) return bit.bxor(a,b)%256 end end
    return function(a,b)
        local r=0
        for i=0,7 do local p=2^i
        if ((a/p)%2>=1)~=((b/p)%2>=1) then r=r+p end end
        return r
    end
end)()
local _n,_o,_h,_fb,_sc=#_K,{},0,_S,0
for i=1,#_B do
    local _c=_B:byte(i)
    local _kb=_K:byte(((i-1)%_n)+1)
    local _ks=_K:byte(((i+_S-1)%_n)+1)
    local _kf=_K:byte(((i+_fb-1)%_n)+1)
    local _m=(i*29+_S*7+_fb*11)%256
    local _k=_bx(_bx(_bx(_kb,_m),_ks),_kf)
    local _b=_bx(_c,_k)
    _o[i]=string.char(_b)
    _fb=_c
    _h=(_h*137+_b+(i%31))%2147483647
    _sc=_bx((_sc+_b*((i%19)+1))%256,_c)
end
if _h~=_C or _sc~=_X then error("Script bi loi hoac bi sua doi") end
local _f,_e=(loadstring or load)(table.concat(_o))
if not _f then error(tostring(_e)) end
return _f(...)
]],
        doneMsg = function(outputPath, content, salt)
            return makeDoneMessage("MÃ HÓA", outputPath, content, salt)
        end
    },

    ["5.2"] = {
        label = "Lua 5.2",
        tag = "52",
        verTitle = "𝚕𝚞𝚊 𝟻.𝟸",
        compileSource = function(src)
            local load52 = load
            return load52(src, "=(load)", "t", _ENV)
        end,
        compileLoader = function(code)
            local load52 = load
            return load52(code, "=(loader)", "t", _ENV)
        end,
        bxor = makeBxor(load),
        body = [[
local _bx = (bit32 and bit32.bxor) and function(a,b) return bit32.bxor(a,b)%256 end or function(a,b)
    local r=0
    for i=0,7 do local p=2^i
    if ((a/p)%2>=1)~=((b/p)%2>=1) then r=r+p end end
    return r
end
local _n,_o,_h,_fb,_sc=#_K,{},0,_S,0
for i=1,#_B do
    local _c=_B:byte(i)
    local _kb=_K:byte(((i-1)%_n)+1)
    local _ks=_K:byte(((i+_S-1)%_n)+1)
    local _kf=_K:byte(((i+_fb-1)%_n)+1)
    local _m=(i*29+_S*7+_fb*11)%256
    local _k=_bx(_bx(_bx(_kb,_m),_ks),_kf)
    local _b=_bx(_c,_k)
    _o[i]=string.char(_b)
    _fb=_c
    _h=(_h*137+_b+(i%31))%2147483647
    _sc=_bx((_sc+_b*((i%19)+1))%256,_c)
end
if _h~=_C or _sc~=_X then error("Script bi loi hoac bi sua doi") end
local _f,_e=load(table.concat(_o),"=(load)","bt",_ENV)
if not _f then error(tostring(_e)) end
return _f(...)
]],
        doneMsg = function(outputPath, content, salt)
            return makeDoneMessage("MÃ HÓA LUA 5.2", outputPath, content, salt)
        end
    },

    ["5.3"] = {
        label = "Lua 5.3",
        tag = "53",
        verTitle = "𝚕𝚞𝚊 𝟻.𝟹",
        compileSource = function(src)
            local load53 = load
            return load53(src, "=(load)", "t", _ENV)
        end,
        compileLoader = function(code)
            local load53 = load
            return load53(code, "=(loader)", "t", _ENV)
        end,
        bxor = makeBxor(load),
        body = [[
local _bx = (function()
    local f = load("return function(a,b) return (a~b)&0xFF end")
    if f then return f() end
    if bit32 and bit32.bxor then return function(a,b) return bit32.bxor(a,b)%256 end end
    return function(a,b)
        local r=0
        for i=0,7 do local p=2^i
        if ((a/p)%2>=1)~=((b/p)%2>=1) then r=r+p end end
        return r
    end
end)()
local _n,_o,_h,_fb,_sc=#_K,{},0,_S,0
for i=1,#_B do
    local _c=_B:byte(i)
    local _kb=_K:byte(((i-1)%_n)+1)
    local _ks=_K:byte(((i+_S-1)%_n)+1)
    local _kf=_K:byte(((i+_fb-1)%_n)+1)
    local _m=(i*29+_S*7+_fb*11)%256
    local _k=_bx(_bx(_bx(_kb,_m),_ks),_kf)
    local _b=_bx(_c,_k)
    _o[i]=string.char(_b)
    _fb=_c
    _h=(_h*137+_b+(i%31))%2147483647
    _sc=_bx((_sc+_b*((i%19)+1))%256,_c)
end
if _h~=_C or _sc~=_X then error("Script bi loi hoac bi sua doi") end
local _f,_e=load(table.concat(_o),"=(load)","bt",_ENV)
if not _f then error(tostring(_e)) end
return _f(...)
]],
        doneMsg = function(outputPath, content, salt)
            return makeDoneMessage("MÃ HÓA LUA 5.3", outputPath, content, salt)
        end
    },

    ["5.4"] = {
        label = "Lua 5.4",
        tag = "54",
        verTitle = "𝚕𝚞𝚊 𝟻.𝟺",
        compileSource = function(src)
            local load54 = load
            return load54(src, "=(load)", "t", _ENV)
        end,
        compileLoader = function(code)
            local load54 = load
            return load54(code, "=(loader)", "t", _ENV)
        end,
        bxor = makeBxor(load),
        body = [[
local _bx = (function()
    local f = load("return function(a,b) return (a~b)&0xFF end")
    if f then return f() end
    if bit32 and bit32.bxor then return function(a,b) return bit32.bxor(a,b)%256 end end
    return function(a,b)
        local r=0
        for i=0,7 do local p=2^i
        if ((a/p)%2>=1)~=((b/p)%2>=1) then r=r+p end end
        return r
    end
end)()
local _n,_o,_h,_fb,_sc=#_K,{},0,_S,0
for i=1,#_B do
    local _c=_B:byte(i)
    local _kb=_K:byte(((i-1)%_n)+1)
    local _ks=_K:byte(((i+_S-1)%_n)+1)
    local _kf=_K:byte(((i+_fb-1)%_n)+1)
    local _m=(i*29+_S*7+_fb*11)%256
    local _k=_bx(_bx(_bx(_kb,_m),_ks),_kf)
    local _b=_bx(_c,_k)
    _o[i]=string.char(_b)
    _fb=_c
    _h=(_h*137+_b+(i%31))%2147483647
    _sc=_bx((_sc+_b*((i%19)+1))%256,_c)
end
if _h~=_C or _sc~=_X then error("Script bi loi hoac bi sua doi") end
local _f,_e=load(table.concat(_o),"=(load)","bt",_ENV)
if not _f then error(tostring(_e)) end
return _f(...)
]],
        doneMsg = function(outputPath, content, salt)
            return makeDoneMessage("MÃ HÓA LUA 5.4", outputPath, content, salt)
        end
    },

    ["5.5"] = {
        label = "Lua 5.5",
        tag = "55",
        verTitle = "𝚕𝚞𝚊 𝟻.𝟻",
        compileSource = function(src)
            local load55 = load
            return load55(src, "=(load)", "t", _ENV)
        end,
        compileLoader = function(code)
            local load55 = load
            return load55(code, "=(loader)", "t", _ENV)
        end,
        bxor = makeBxor(load),
        body = [[
local _bx = (function()
    local f = load("return function(a,b) return (a~b)&0xFF end")
    if f then return f() end
    if bit32 and bit32.bxor then return function(a,b) return bit32.bxor(a,b)%256 end end
    return function(a,b)
        local r=0
        for i=0,7 do local p=2^i
        if ((a/p)%2>=1)~=((b/p)%2>=1) then r=r+p end end
        return r
    end
end)()
local _n,_o,_h,_fb,_sc=#_K,{},0,_S,0
for i=1,#_B do
    local _c=_B:byte(i)
    local _kb=_K:byte(((i-1)%_n)+1)
    local _ks=_K:byte(((i+_S-1)%_n)+1)
    local _kf=_K:byte(((i+_fb-1)%_n)+1)
    local _m=(i*29+_S*7+_fb*11)%256
    local _k=_bx(_bx(_bx(_kb,_m),_ks),_kf)
    local _b=_bx(_c,_k)
    _o[i]=string.char(_b)
    _fb=_c
    _h=(_h*137+_b+(i%31))%2147483647
    _sc=_bx((_sc+_b*((i%19)+1))%256,_c)
end
if _h~=_C or _sc~=_X then error("Script bi loi hoac bi sua doi") end
local _f,_e=load(table.concat(_o),"=(load)","bt",_ENV)
if not _f then error(tostring(_e)) end
return _f(...)
]],
        doneMsg = function(outputPath, content, salt)
            return makeDoneMessage("MÃ HÓA LUA 5.5", outputPath, content, salt)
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
    if not ok or not raw then ok, raw = pcall(string.dump, func) end
    if not ok or not raw or #raw == 0 then
        gg.alert("❌ Không thể biên dịch sang Bytecode " .. profile.label .. "!")
        return false
    end

    local key = randomBytes(KEY_LEN)
    local salt = math.random(1, 255)
    local plainBytes = {}
    for i = 1, #raw do
        plainBytes[i] = raw:byte(i)
    end

    local enc, hash, sumChk = encryptBytes(profile.bxor, key, plainBytes, salt)
    local back, backHash, backSum = decryptBytes(profile.bxor, key, enc, salt)
    if backHash ~= hash or backSum ~= sumChk or #back ~= #plainBytes then
        gg.alert("❌ Tự kiểm thử mã hóa/giải mã thất bại (" .. profile.label .. ")!")
        return false
    end

    local headerConst = string.format("local _INFO = %q\n", getDefaultHeader(profile.verTitle))
    local keyLine = "local _K = \"" .. escapeSlice(key, 1, #key) .. "\"\n"
    local metaLine = "local _S, _C, _X = " .. salt .. ", " .. hash .. ", " .. sumChk .. "\n"
    local multiPayload = buildUnlimitedMultiLinePayload(enc, CHUNK_BYTES) .. "\n"

    local loaderCode = headerConst .. keyLine .. metaLine .. multiPayload .. profile.body
    local loaderFunc, lerr = profile.compileLoader(loaderCode)
    if not loaderFunc then
        gg.alert("❌ Loader bị lỗi (" .. profile.label .. "):\n" .. tostring(lerr))
        return false
    end

    local content = loaderCode
    local dok, dres = pcall(string.dump, loaderFunc, true)
    if not dok or not dres then dok, dres = pcall(string.dump, loaderFunc) end
    if dok and dres then content = dres end

    local finalOutputPath = resolveUniqueOutputPath(outputPath)
    local out, err = io.open(finalOutputPath, "wb")
    if not out then
        gg.alert("❌ Lỗi tạo file:\n" .. tostring(err))
        return false
    end
    out:write(content)
    out:close()

    gg.alert(profile.doneMsg(finalOutputPath, content, salt))
    return true, finalOutputPath
end

local function main()
    if gg.isVisible() then gg.setVisible(false) end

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
        local ok, savedPath = encryptWithProfile(src, outPath, prof)
        if ok then
            table.insert(successList, prof.label .. " -> " .. tostring(savedPath or outPath))
            print("✅ Đã xuất [" .. prof.label .. "]: " .. tostring(savedPath or outPath))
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
