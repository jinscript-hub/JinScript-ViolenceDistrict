-- Jin loader v2: satu-satunya file yang dibagi ke user (isinya cuma alamat server, ga ada kode script utama).
-- Pemakaian:
--   script_key = "jin-xxxxxx-xxxxxx-xxxxxx-xxxxxx-xxxxxx"
--   loadstring(game:HttpGet("URL_LOADER_INI"))()
-- Kode script utama CUMA dikirim server kalau key valid, akun ga di-ban, dan key cocok sama akunnya.
-- Ga ada cache kode di device user. Server mati = script ga jalan.

local LOADER_VERSION = 2
local LOAD_URL = "https://hihukurkurbangetniyee.kiospanel.my.id/load"
local KEY_FILE = "jin_key.txt"
local MAX_TRIES = 2          -- percobaan ulang cuma buat error jaringan / server 5xx
local RETRY_DELAY = 2        -- detik

local genv = (getgenv and getgenv()) or _G
if genv.__JIN_LOADING then return end -- cegah loader jalan dobel kalau dieksekusi 2x cepat-cepat
genv.__JIN_LOADING = true

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local lp = Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait()

local function finish()
    genv.__JIN_LOADING = nil
end

-- ===== UI kartu pesan =====
local function showCard(title, line1, line2, color)
    color = color or Color3.fromRGB(235, 90, 90)
    local parent
    local okP = pcall(function() parent = (gethui and gethui()) or game:GetService("CoreGui") end)
    if not okP or not parent then parent = lp:WaitForChild("PlayerGui") end
    local old = parent:FindFirstChild("JinNotice")
    if old then old:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name = "JinNotice"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999
    if not pcall(function() gui.Parent = parent end) then gui.Parent = lp:WaitForChild("PlayerGui") end

    local card = Instance.new("Frame")
    card.AnchorPoint, card.Position, card.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(340, 190)
    card.BackgroundColor3, card.BorderSizePixel = Color3.fromRGB(22, 22, 28), 0
    card.Parent = gui
    local corner = Instance.new("UICorner") corner.CornerRadius = UDim.new(0, 12) corner.Parent = card
    local stroke = Instance.new("UIStroke") stroke.Color, stroke.Thickness = color, 1.5 stroke.Parent = card

    local function label(text, y, h, size, c, bold)
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Position, l.Size = UDim2.fromOffset(18, y), UDim2.new(1, -36, 0, h)
        l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
        l.TextSize, l.TextColor3, l.Text = size, c, text
        l.TextXAlignment, l.TextYAlignment, l.TextWrapped = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top, true
        l.Parent = card
    end
    label(title, 16, 26, 20, color, true)
    label(line1, 50, 40, 13, Color3.fromRGB(235, 235, 240))
    label(line2 or "", 96, 54, 12, Color3.fromRGB(160, 160, 175))

    local btn = Instance.new("TextButton")
    btn.AnchorPoint, btn.Position, btn.Size = Vector2.new(1, 1), UDim2.new(1, -14, 1, -12), UDim2.fromOffset(80, 28)
    btn.BackgroundColor3, btn.BorderSizePixel = Color3.fromRGB(45, 45, 55), 0
    btn.Font, btn.TextSize, btn.TextColor3, btn.Text = Enum.Font.GothamBold, 13, Color3.fromRGB(235, 235, 240), "Tutup"
    btn.Parent = card
    local bc = Instance.new("UICorner") bc.CornerRadius = UDim.new(0, 8) bc.Parent = btn
    btn.MouseButton1Click:Connect(function() gui:Destroy() end)
end

local YELLOW = Color3.fromRGB(240, 180, 70)

-- ===== HTTP =====
-- dicari di top-level, jadi ga ada lagi nama `http` yang ketiban fungsi lokal
local reqFn = (syn and syn.request) or (http and http.request) or http_request or request

local function post(url, tbl)
    if not reqFn then return nil, nil, "Executor ini ga punya fungsi HTTP." end
    local okE, payload = pcall(function() return HttpService:JSONEncode(tbl) end)
    if not okE then return nil, nil, "Gagal menyusun request." end
    local ok, res = pcall(reqFn, {
        Url = url, Method = "POST",
        Headers = {["Content-Type"] = "application/json"},
        Body = payload,
    })
    if not ok or type(res) ~= "table" then return nil, nil, "Request gagal." end
    return tonumber(res.StatusCode or res.status_code), res.Body or res.body
end

-- ===== info pendukung (buat server deteksi key sharing; semuanya bisa dipalsuin, jadi cuma sinyal) =====
local function executorName()
    local ok, n, v = pcall(function() return identifyexecutor() end)
    if ok and n then return tostring(n) .. (v and (" " .. tostring(v)) or "") end
    return "unknown"
end

local function hwid()
    if type(gethwid) == "function" then
        local ok, h = pcall(gethwid)
        if ok and type(h) == "string" and h ~= "" then return h end
    end
    return nil
end

-- ===== ambil key =====
local function clean(s)
    return (tostring(s):gsub("%s+", ""))
end

local function plausibleKey(k)
    -- format longgar: diawali "jin-", huruf/angka/strip, panjang wajar
    return type(k) == "string" and #k >= 10 and #k <= 64 and k:match("^jin%-[%w%-]+$") ~= nil
end

local key, fromFile = nil, false
local okG, gv = pcall(function() return genv.script_key or script_key end)
if okG and type(gv) == "string" and gv:match("%S") then key = clean(gv) end

-- hapus key dari environment global biar ga kebaca script lain
pcall(function() genv.script_key = nil end)
pcall(function() script_key = nil end)

if not key and isfile and readfile then
    local okF, has = pcall(isfile, KEY_FILE)
    if okF and has then
        local okR, txt = pcall(readfile, KEY_FILE)
        if okR and type(txt) == "string" and txt:match("%S") then key = clean(txt) fromFile = true end
    end
end

local function forgetStoredKey()
    if fromFile and delfile then pcall(delfile, KEY_FILE) end
end

if not key then
    showCard("Key dibutuhkan", "Isi key kamu sebelum loadstring:", 'script_key = "KEY_KAMU"', YELLOW)
    return finish()
end

if not plausibleKey(key) then
    forgetStoredKey()
    showCard("Format key salah", "Key harus diawali jin- dan tanpa spasi.", "Cek lagi key dari admin.")
    return finish()
end

-- ===== request ke server =====
local body = {
    uid = lp.UserId,
    key = key,
    v = LOADER_VERSION,
    exec = executorName(),
    hwid = hwid(),
    place = game.PlaceId,
    job = game.JobId,
}

local code, resBody, netErr
for attempt = 1, MAX_TRIES do
    code, resBody, netErr = post(LOAD_URL, body)
    if code and code ~= 502 and code ~= 504 then break end -- 503 = server belum punya kode, retry ga ada gunanya
    if attempt < MAX_TRIES then task.wait(RETRY_DELAY) end
end

-- ===== sukses: jalankan script utama =====
if code == 200 and type(resBody) == "string" and #resBody > 0 and resBody:sub(1, 1) ~= "{" then
    local fn, compileErr = loadstring(resBody)
    resBody = nil
    if not fn then
        showCard("Gagal", "Script dari server ga bisa dikompile.", tostring(compileErr):sub(1, 120))
        return finish()
    end
    if not fromFile and writefile then pcall(writefile, KEY_FILE, key) end -- key kesimpen, lain kali ga perlu isi lagi
    key = nil
    finish()
    local okRun, runErr = pcall(fn)
    if not okRun then
        showCard("Script error", "Script utama crash waktu start.", tostring(runErr):sub(1, 140))
    end
    return
end

-- ===== gagal: tampilkan alasan =====
local d
if type(resBody) == "string" then
    local okJ, dd = pcall(function() return HttpService:JSONDecode(resBody) end)
    if okJ and type(dd) == "table" then d = dd end
end
local err = d and d.err

if err == "banned" then
    forgetStoredKey()
    local reason = (type(d.reason) == "string" and d.reason ~= "") and d.reason:sub(1, 100) or "tidak disebutkan"
    showCard("Akses dicabut", "Akun ini diblokir dari Jin Script.", "Alasan: " .. reason .. "\nKalau ini salah, hubungi admin.")
elseif err == "key" then
    forgetStoredKey()
    showCard("Key tidak valid", "Key salah atau sudah dicabut.", "Minta key ke admin.")
elseif err == "bound" then
    forgetStoredKey()
    showCard("Key sudah terpakai", "Key ini terikat ke akun Roblox lain.", "Hubungi admin kalau mau pindah akun.")
elseif err == "outdated" then
    showCard("Loader kedaluwarsa", "Ambil loader terbaru dari admin / Discord.", "Versi kamu: " .. LOADER_VERSION, YELLOW)
elseif err == "rate" or code == 429 then
    showCard("Terlalu cepat", "Coba lagi beberapa saat lagi.", "", YELLOW)
elseif err == "nocode" then
    showCard("Belum siap", "Server belum punya script untuk dikirim.", "Coba lagi nanti.", YELLOW)
else
    -- jangan tampilkan body mentah (bisa halaman HTML panel/Cloudflare)
    showCard("Server ga bisa dihubungi", "Coba lagi nanti.", netErr or (code and ("Kode: " .. tostring(code))) or "", YELLOW)
end
finish()
