-- Jin loader: satu-satunya file yang dibagi ke user (isinya cuma alamat server, ga ada kode script utama).
-- Pemakaian:
--   script_key = "jin-xxxxxx-xxxxxx-xxxxxx-xxxxxx-xxxxxx"
--   loadstring(game:HttpGet("URL_LOADER_INI"))()
-- Loader kirim UserId + key ke server. Kode script utama CUMA dikirim server kalau key valid, akun ga di-ban, dan key cocok sama akunnya.
-- Ga ada cache kode di komputer user (biar key yang dicabut / akun yang di-ban beneran ga bisa jalan lagi). Server mati = script ga jalan.
local LOAD_URL = "https://hihukurkurbangetniyee.kiospanel.my.id/load"
local KEY_FILE = "jin_key.txt"

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local lp = Players.LocalPlayer

local function http(opts)
    local req = (syn and syn.request) or request or http_request or (http and http.request)
    if not req then return nil, "ga ada fungsi HTTP di executor ini" end
    local ok, res = pcall(req, opts)
    if ok and type(res) == "table" then return res.StatusCode or res.status_code, res.Body end
    return nil, "request gagal"
end

-- kartu pesan (UI doang, ga ada fitur)
local function showCard(title, line1, line2, color)
    color = color or Color3.fromRGB(235, 90, 90)
    local gui = Instance.new("ScreenGui")
    gui.Name = "JinNotice"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999
    local parented = pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
    if not parented or not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end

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

-- ambil key: script_key dulu, kalau ga ada pakai yang tersimpan dari pemakaian sebelumnya
local key
local okG, gv = pcall(function() return (getgenv and getgenv().script_key) or script_key end)
if okG and type(gv) == "string" and gv ~= "" then key = gv end
local fromFile = false
if not key and isfile and readfile then
    local okF, has = pcall(isfile, KEY_FILE)
    if okF and has then
        local okR, txt = pcall(readfile, KEY_FILE)
        if okR and type(txt) == "string" and txt:match("%S") then key = txt:gsub("%s+", "") fromFile = true end
    end
end
if not key then
    showCard("Key dibutuhkan", "Isi key kamu sebelum loadstring:", 'script_key = "KEY_KAMU"', Color3.fromRGB(240, 180, 70))
    return
end

local code, body = http({
    Url = LOAD_URL, Method = "POST", Headers = {["Content-Type"] = "application/json"},
    Body = HttpService:JSONEncode({uid = lp.UserId, key = key}),
})

if code == 200 and type(body) == "string" and #body > 0 then
    local fn, err = loadstring(body)
    if not fn then
        showCard("Gagal", "Script dari server ga bisa dikompile.", tostring(err):sub(1, 120))
        return
    end
    if not fromFile and writefile then pcall(writefile, KEY_FILE, key) end -- key kesimpen, lain kali ga perlu isi lagi
    fn()
    return
end

local d
if type(body) == "string" then
    local okJ, dd = pcall(function() return HttpService:JSONDecode(body) end)
    if okJ and type(dd) == "table" then d = dd end
end
local err = d and d.err
if err == "banned" then
    showCard("Akses dicabut", "Akun ini diblokir dari Jin Script.", "Alasan: " .. ((d.reason and d.reason ~= "") and d.reason or "tidak disebutkan") .. "\nKalau ini salah, hubungi admin.")
elseif err == "key" then
    showCard("Key tidak valid", "Key salah atau sudah dicabut.", "Minta key ke admin.")
elseif err == "bound" then
    showCard("Key sudah terpakai", "Key ini terikat ke akun Roblox lain.", "Hubungi admin kalau mau pindah akun.")
elseif err == "rate" or code == 429 then
    showCard("Terlalu cepat", "Coba lagi beberapa saat lagi.", "", Color3.fromRGB(240, 180, 70))
elseif err == "nocode" then
    showCard("Belum siap", "Server belum punya script untuk dikirim.", "Coba lagi nanti.", Color3.fromRGB(240, 180, 70))
else
    showCard("Server ga bisa dihubungi", "Coba lagi nanti.", code and ("Kode: " .. tostring(code)) or tostring(body or ""), Color3.fromRGB(240, 180, 70))
end
