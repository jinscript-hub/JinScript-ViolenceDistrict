local ICON_ID     = ""
local ICON_URL    = ""
local ICON_FILE   = "jin_icon.png"
local SHEET_ID    = ""
local SHEET_FILE  = "jin_icons.png"
local SOCIAL_ID   = ""
local SOCIAL_FILE = "jin_social.png"
local LINKS = {
    YouTube  = "", -- belum ada, sengaja dikosongin dulu
    TikTok   = "https://www.tiktok.com/@_0nlylorenx?_r=1&_t=ZS-9BiflwSpVDz",
    WhatsApp = "https://whatsapp.com/channel/0029VbDpUFJ9hXFEUASkt223",
    Discord  = "https://discord.gg/Te259cd2b",
    -- folder aset di GitHub (raw), akhiran "/". Contoh: "https://raw.githubusercontent.com/USER/REPO/BRANCH/assets/"
    -- aset yang belum ada di folder executor diunduh dari sini (nama file = ICON_FILE / SHEET_FILE / SOCIAL_FILE di atas)
    AssetBase = "https://raw.githubusercontent.com/jinscript-hub/JinScript-ViolenceDistrict/main/assets/",
}
if getgenv().JinHub then pcall(getgenv().JinHub.Unload) end
if getgenv().VDHub then pcall(getgenv().VDHub.Unload) end
local Players = game:GetService("Players")
local RS = (function()
    local real = game:GetService("RunService")
    local prof = {on = false, d = {}}
    prof.add = function(nm, t0)
        local dt = (os.clock() - t0) * 1000
        local r = prof.d[nm]
        if not r then r = {n = 0, sum = 0, max = 0} prof.d[nm] = r end
        r.n, r.sum = r.n + 1, r.sum + dt
        if dt > r.max then r.max = dt end
    end
    return setmetatable({
        prof = prof,
        Heartbeat = real.Heartbeat,
        RenderStepped = real.RenderStepped,
        Stepped = real.Stepped,
    }, {__index = function(_, k)
        local v = real[k]
        if type(v) == "function" then return function(_, ...) return v(real, ...) end end
        return v
    end})
end)()
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")
local running, conns = true, {}
local function track(c) conns[#conns + 1] = c return c end
local function attach(o)
    local ok = pcall(function() o.Parent = game:GetService("CoreGui") end)
    if not ok or not o.Parent then
        pcall(function() o.Parent = (gethui and gethui()) or pg end)
        if not o.Parent then o.Parent = pg end
    end
end
local notify = function() end
-- Struktur folder workspace:
--   jin_hub/jin_icon/    jin_icon.png, jin_icons.png, jin_social.png
--   jin_hub/jin_config/  jin_config.json, jin_profiles.json, jin_parry_btn.json, pistolaim.txt, spearbtn.txt
--   jin_hub/jin_log/     jin_parry_log.txt
-- File lama (di jin_hub/ atau di root workspace) dipindah otomatis pas execute. JH = satu local buat semua helper (batas 200 local per chunk).
local JH = {
    root = "jin_hub",
    sub = {icon = "jin_icon", config = "jin_config", log = "jin_log"},
    legacy = {
        icon = {"jin_icon.png", "jin_icons.png", "jin_social.png"},
        config = {"jin_config.json", "jin_profiles.json", "jin_parry_btn.json", "pistolaim.txt", "spearbtn.txt"},
        log = {"jin_parry_log.txt"},
    },
}
local BASE = ""
pcall(function()
    if makefolder and isfolder then
        if not isfolder(JH.root) then makefolder(JH.root) end
        if isfolder(JH.root) then BASE = JH.root .. "/" end
    end
end)
-- folder tujuan per jenis file (dibuat kalau belum ada). Kalau subfolder gagal dibuat, jatuh ke jin_hub/ (atau root workspace tanpa makefolder).
function JH.dir(kind)
    local d = JH.sub[kind]
    if not (d and BASE ~= "") then return BASE end
    local path = BASE .. d
    local ok, has = pcall(isfolder, path)
    if not (ok and has) then
        pcall(makefolder, path)
        ok, has = pcall(isfolder, path)
    end
    return (ok and has) and (path .. "/") or BASE
end
-- cari file di lokasi baru; kalau cuma ada di lokasi lama, salin ke lokasi baru, cek isinya sama persis, baru hapus yang lama.
function JH.find(kind, name)
    if not isfile then return nil end
    local newP = JH.dir(kind) .. name
    local okN, hasN = pcall(isfile, newP)
    if okN and hasN then return newP end
    for _, old in ipairs({BASE .. name, name}) do
        if old ~= newP then
            local okO, hasO = pcall(isfile, old)
            if okO and hasO then
                if readfile and writefile then
                    local okR, data = pcall(readfile, old)
                    if okR and type(data) == "string" and pcall(writefile, newP, data) then
                        local okB, back = pcall(readfile, newP)
                        if okB and back == data then
                            if delfile then pcall(delfile, old) end
                            return newP
                        end
                    end
                end
                return old -- migrasi gagal: pakai file lama biar data ga hilang
            end
        end
    end
end
pcall(function()
    for kind, names in pairs(JH.legacy) do
        for _, nm in ipairs(names) do JH.find(kind, nm) end
    end
end)
local function findFile(name, kind)
    return JH.find(kind or "config", name)
end
local function assetOf(id, file)
    if id ~= "" then return id end
    if not getcustomasset then return nil end
    local p = findFile(file, "icon")
    if not p and LINKS.AssetBase ~= "" and writefile then
        local okG, data = pcall(function() return game:HttpGet(LINKS.AssetBase .. file) end)
        if okG and type(data) == "string" and #data > 100 and data:sub(2, 4) == "PNG" then
            pcall(writefile, JH.dir("icon") .. file, data)
            p = findFile(file, "icon")
        end
    end
    if not p then return nil end
    local ok, a = pcall(getcustomasset, p)
    if ok and a and a ~= "" then return a end
end
local function loadLogo()
    if ICON_ID == "" and ICON_URL ~= "" and writefile and not findFile(ICON_FILE, "icon") then
        pcall(function() writefile(JH.dir("icon") .. ICON_FILE, game:HttpGet(ICON_URL)) end)
    end
    return assetOf(ICON_ID, ICON_FILE)
end
local EXEC = "Unknown"
pcall(function()
    local n = identifyexecutor and identifyexecutor()
    if n then EXEC = tostring(n) end
end)
local CATS = {
    {key = "survivor",  label = "Survivor (sehat)", color = {0, 255, 80}, on = true,  player = true},
    {key = "injured",   label = "Kena hit",  color = {255, 235, 0},   on = true,  player = true},
    {key = "knocked",   label = "Jatuh",     color = {255, 40, 40},   on = true,  player = true},
    {key = "hooked",    label = "Digantung", color = {130, 0, 0},     on = true,  player = true},
    {key = "chased",    label = "Chased (!)", color = {255, 140, 0},  on = true,  player = true},
    {key = "killer",    label = "Killer",    color = {0, 150, 255},   on = true,  player = true},
    {key = "generator", label = "Generator", color = {170, 80, 255},  on = true},
    {key = "pallet",    label = "Pallet",    color = {0, 230, 255},   on = false},
    {key = "window",    label = "Window",    color = {255, 235, 0},   on = false},
    {key = "hook",      label = "Hook",      color = {255, 105, 180}, on = false},
    {key = "gate",      label = "Exit Gate", color = {255, 255, 255}, on = false},
    {key = "trap",      label = "Trap",      color = {255, 50, 50},   on = true},
}
local CAT = {}
for _, c in ipairs(CATS) do CAT[c.key] = c end
local S = {
    cat = {}, names = true, dist = true, objOn = false, objDist = false, textSize = 13, outline = true, espMs = 250, textDist = 0, maxDist = 600, chaseDist = 40, hookNear = 10,
    hideSpec = true, palHideDown = true, genHideDone = true, genProgCol = true, genDoneCol = Color3.fromRGB(0, 255, 80), lobby = false,
    chaseCol = {Color3.fromRGB(0, 255, 80), Color3.fromRGB(255, 235, 0), Color3.fromRGB(255, 40, 40)},
    cone = {on = true, range = 35, angle = 60, color = Color3.fromRGB(255, 60, 60), transp = 0.75, line = true, lineLen = 15, lineColor = Color3.fromRGB(255, 255, 255), body = false, bodyColor = Color3.fromRGB(60, 255, 90)},
    sc = {enabled = true, mode = "Perfect"},
    fov = {on = false, val = 70},
    fb = {on = false, bright = 2},
    al = {particles = false, post = false, shadows = false, quality = false, sky = false, tex = false, white = false, grass = false, trees = false, lights = false, perf = false},
    ar = {on = false, ratio = 0.75},
}
local roleOf, isSpectator, found, classify, getKillers, survivorState, espFolder, pvis, ovis, selfBB, destroyPlayerVis, destroyObj, update, coneFolder, updateCone, scUnbind, scBind, fbSave, fbApply, fbRestore, shadowsSave, shadowsRestore
do
for _, c in ipairs(CATS) do
    S.cat[c.key] = {on = c.on, color = Color3.fromRGB(c.color[1], c.color[2], c.color[3])}
end
local ROLE_KEYS = {role = 1, team = 1, class = 1, type = 1, side = 1, faction = 1, roletype = 1, playertype = 1}
local KILLER_BOOL = {iskiller = 1, isslasher = 1}
local function attrRole(inst)
    if not inst then return nil end
    for k, v in pairs(inst:GetAttributes()) do
        local kl = k:lower()
        if KILLER_BOOL[kl] and type(v) == "boolean" then return v and "killer" or "survivor" end
        if ROLE_KEYS[kl] and type(v) == "string" then
            local s = v:lower()
            if s:find("killer") or s:find("slasher") then return "killer" end
            if s:find("survivor") then return "survivor" end
        end
    end
    return nil
end
local roleC = setmetatable({}, {__mode = "k"})
local function roleRaw(plr)
    if plr.Team then
        local t = plr.Team.Name:lower()
        if t:find("killer") or t:find("slasher") then return "killer" end
        if t:find("survivor") then return "survivor" end
    end
    return attrRole(plr) or attrRole(plr.Character) or "survivor"
end
function roleOf(plr)
    local now, c, ch = os.clock(), roleC[plr], plr.Character
    if c and c.ch == ch and now - c.t < 0.3 then return c.r end
    local r = roleRaw(plr)
    if c then c.r, c.t, c.ch = r, now, ch else roleC[plr] = {r = r, t = now, ch = ch} end
    return r
end
local SPEC_WORDS = {"spectat", "lobby", "waiting", "queue", "intermission", "dead", "eliminat"}
local function specWord(str)
    str = str:lower()
    for _, w in ipairs(SPEC_WORDS) do
        if str:find(w, 1, true) then return true end
    end
    return false
end
local specC = setmetatable({}, {__mode = "k"})
local function specRaw(plr)
    if plr.Team and specWord(plr.Team.Name) then return true end
    local ch = plr.Character
    for _, inst in ipairs({plr, ch}) do
        for k, v in pairs(inst:GetAttributes()) do
            local kl = k:lower()
            if type(v) == "boolean" and v and (kl:find("spectat", 1, true) or kl:find("lobby", 1, true)) then return true end
            if type(v) == "string" and ROLE_KEYS[kl] and specWord(v) then return true end
        end
    end
    return false
end
function isSpectator(plr)
    local now, c, ch = os.clock(), specC[plr], plr.Character
    if c and c.ch == ch and now - c.t < 0.4 then return c.r end
    local r = specRaw(plr)
    if c then c.r, c.t, c.ch = r, now, ch else specC[plr] = {r = r, t = now, ch = ch} end
    return r
end
-- ===== Konteks: role, killer, dan item yang lagi dipakai =====
-- Fitur khusus satu killer/item tidur sendiri kalau ga cocok (hemat CPU). Yang ga ketahuan (kosong) dianggap cocok.
local CTX = {on = true, role = "", killer = "", item = ""}
S.ctx = CTX
local function ctxRefresh()
    local ch = lp.Character
    CTX.role = roleOf(lp) or ""
    local k = ""
    if CTX.role == "killer" then
        for _, a in ipairs({"MorphedKiller", "SelectedKiller"}) do
            local v = (ch and ch:GetAttribute(a)) or lp:GetAttribute(a)
            if type(v) == "string" and v ~= "" then k = v:lower() break end
        end
    end
    CTX.killer = k
    local it = lp:GetAttribute("EquippedItem")
    it = type(it) == "string" and it:lower() or ""
    if it == "" then
        local bp = lp:FindFirstChildOfClass("Backpack")
        for _, root in ipairs({ch, bp}) do
            if root then
                for _, t in ipairs(root:GetChildren()) do
                    if t:IsA("Tool") then it = t.Name:lower() break end
                end
            end
            if it ~= "" then break end
        end
    end
    CTX.item = it
end
-- kind: "dagger" | "tof" (survivor, sesuai item) | "veil" | "stalker" | "hidden" (killer, sesuai killer terpilih)
function S.awake(kind)
    if not CTX.on then return true end
    if kind == "dagger" or kind == "tof" then
        if CTX.role == "killer" then return false end
        if CTX.item == "" then return true end
        return CTX.item:find(kind == "dagger" and "dagger" or "twist", 1, true) ~= nil
    end
    if CTX.role == "survivor" then return false end
    return CTX.killer == "" or CTX.killer:find(kind, 1, true) ~= nil
end
pcall(ctxRefresh)
task.spawn(function()
    while running do
        task.wait(0.4)
        pcall(ctxRefresh)
    end
end)
local MATCH = {
    generator = function(i) return i:IsA("Model") and i.Name:lower() == "generator" end,
    window    = function(i) return i:IsA("PVInstance") and i.Name:lower() == "window" end,
    hook      = function(i) return i:IsA("Model") and i.Name:lower() == "hook" end,
    pallet    = function(i)
        if not i:IsA("Model") then return false end
        local n = i.Name:lower()
        return n ~= "pallets" and n:find("pallet") ~= nil and n:find("point") == nil and n:find("slide") == nil
    end,
    gate      = function(i)
        if not i:IsA("Model") then return false end
        local n = i.Name:lower()
        return n == "exitlever" or n == "gate" or n == "exit" or n:find("exitgate", 1, true) ~= nil or n:find("exit gate", 1, true) ~= nil or n:find("escape", 1, true) ~= nil
    end,
    -- trap Butcher: Model "BearTrap" (nama dari user 2026-11-29)
    trap      = function(i)
        return i:IsA("Model") and i.Name:lower():find("beartrap", 1, true) ~= nil
    end,
}
found = {}
for cat in pairs(MATCH) do found[cat] = {} end
local function topmost(cat, i)
    local p = i.Parent
    return not (p and p ~= workspace and MATCH[cat](p))
end
local function inCharacter(i)
    local p = i.Parent
    while p and p ~= workspace do
        if Players:GetPlayerFromCharacter(p) then return true end
        p = p.Parent
    end
    return false
end
function classify(i)
    local n = i.Name:lower()
    if not (n:find("generator") or n:find("window") or n:find("pallet") or n:find("hook") or n:find("beartrap") or n:find("gate") or n:find("exit") or n:find("escape")) then return end
    for cat, f in pairs(MATCH) do
        if f(i) and topmost(cat, i) and not inCharacter(i) then found[cat][i] = true return end
    end
end
local STATE_KEYS = {
    hooked  = {"hook", "sacrific", "caged"},
    knocked = {"knock", "downed", "isdown", "dying", "crawl", "incap", "carried"},
    chased  = {"chase", "pursu"},
}
local ANIM_KEYS = {
    hooked  = {"hook", "hang"},
    knocked = {"crawl", "knock", "downed", "dying", "incap"},
}
local STATE_ORDER = {"hooked", "knocked", "chased"}
local TAG = {hooked = "HOOK", knocked = "DOWN", injured = "HIT"}
local function hasKey(s, list)
    for _, k in ipairs(list) do
        if s:find(k, 1, true) then return true end
    end
    return false
end
local function mark(text, st)
    if text:find("unhook", 1, true) then return end
    for _, s in ipairs(STATE_ORDER) do
        if hasKey(text, STATE_KEYS[s]) then st[s] = true end
    end
end
local function isStateName(n)
    return n:find("state", 1, true) or n:find("status", 1, true) or n:find("condition", 1, true)
end
local function scanObj(inst, st)
    if not inst then return end
    for k, v in pairs(inst:GetAttributes()) do
        local kl = k:lower()
        if type(v) == "boolean" then
            if v then mark(kl, st) end
        elseif type(v) == "string" and isStateName(kl) then
            mark(v:lower(), st)
        end
    end
    for _, c in ipairs(inst:GetChildren()) do
        if c:IsA("BoolValue") then
            if c.Value then mark(c.Name:lower(), st) end
        elseif c:IsA("StringValue") then
            if isStateName(c.Name:lower()) then mark(c.Value:lower(), st) end
        end
    end
end
local function scanAnims(hum, st)
    local an = hum:FindFirstChildOfClass("Animator")
    if not an then return end
    local ok, tracks = pcall(function() return an:GetPlayingAnimationTracks() end)
    if not ok then return end
    for _, t in ipairs(tracks) do
        local n = t.Name:lower()
        if not n:find("unhook", 1, true) then
            for s, keys in pairs(ANIM_KEYS) do
                if hasKey(n, keys) then st[s] = true end
            end
        end
    end
end
local chaseRP = RaycastParams.new()
chaseRP.FilterType = Enum.RaycastFilterType.Exclude
function getKillers()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if roleOf(p) == "killer" then
            local kc = p.Character
            local kh = kc and kc:FindFirstChild("HumanoidRootPart")
            if kh then list[#list + 1] = {char = kc, hrp = kh} end
        end
    end
    return list
end
local function nearHook(pos)
    local have = false
    for h in pairs(found.hook) do
        if h.Parent then
            have = true
            local ok, d = pcall(function() return (h:GetPivot().Position - pos).Magnitude end)
            if ok and d <= S.hookNear then return true, true end
        end
    end
    return false, have
end
function survivorState(plr, char, hum, hrp, killers)
    local st = {}
    scanObj(plr, st)
    scanObj(char, st)
    scanAnims(hum, st)
    if not st.chased and S.chaseDist > 0 then
        for _, k in ipairs(killers) do
            local delta = hrp.Position - k.hrp.Position
            if delta.Magnitude <= S.chaseDist then
                chaseRP.FilterDescendantsInstances = {k.char, char}
                if not workspace:Raycast(k.hrp.Position, delta, chaseRP) then
                    st.chased = true
                    break
                end
            end
        end
    end
    if st.hooked then
        local near, have = nearHook(hrp.Position)
        if have and not near then st.hooked, st.knocked = nil, true end
    end
    local key = "survivor"
    if st.hooked then key = "hooked"
    elseif st.knocked then key = "knocked"
    elseif hum.Health < hum.MaxHealth - 0.5 then key = "injured" end
    return key, st.chased and true or false
end
espFolder = Instance.new("Folder")
espFolder.Name = "JinESP"
attach(espFolder)
pvis, ovis, selfBB = {}, {}, {}
-- ===== ESP player: 2 gaya =====
-- "Highlight"     = Highlight bawaan Roblox (siluet tembus tembok) + label nama/jarak.
-- "Corner + Item" = gaya referensi. Overlay 2D (ScreenGui, ukuran PIXEL, bukan BillboardGui stud): titik atas/bawah badan diproyeksikan ke layar
--                   (WorldToViewportPoint), lebar box = 0.5 x tinggi, tiap sudut = 2 garis tipis ujung bulat (panjang 32% lebar).
--                   Nama di atas box (warna = warna kategori), di bawah box: ikon item yang dipegang (bingkai hitam) + [jarak]M abu-abu.
-- Ikon item: file jin_hub/jin_icon/item_<nama_item>.png (nama = nama item huruf kecil, selain huruf/angka jadi "_", mis. "Parrying Dagger" -> item_parrying_dagger.png),
-- diunduh dari GitHub kalau belum ada, atau isi S.box.itemIds["parrying_dagger"] = "rbxassetid://...". Cadangan terakhir: Tool.TextureId, lalu kotak ungu bertuliskan nama item.
-- Semua di S.box (tanpa local baru: batas 200 local per chunk).
S.box = {style = "Highlight", thick = 2, scale = 1, icons = {}, itemIds = {}, dl = {}, styles = {"Highlight", "Corner + Item"}}
function S.box.ensureGui()
    local B = S.box
    if B.gui and B.gui.Parent then return B.gui end
    local g = Instance.new("ScreenGui")
    g.Name = tostring(math.random(1000000, 9999999))
    g.ResetOnSpawn = false
    g.IgnoreGuiInset = true -- koordinat WorldToViewportPoint = koordinat viewport penuh
    g.DisplayOrder = 5
    g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    attach(g)
    B.gui = g
    return g
end
function S.box.make()
    local root = Instance.new("Frame")
    root.BackgroundTransparency = 1
    root.BorderSizePixel = 0
    root.Visible = false
    local o = {root = root, segs = {}}
    for ix = 0, 1 do
        for iy = 0, 1 do
            for _, horiz in ipairs({true, false}) do
                local f = Instance.new("Frame")
                f.AnchorPoint = Vector2.new(ix, iy)
                f.Position = UDim2.fromScale(ix, iy)
                f.BorderSizePixel = 0
                local rc = Instance.new("UICorner")
                rc.CornerRadius = UDim.new(1, 0)
                rc.Parent = f
                f.Parent = root
                o.segs[#o.segs + 1] = {f = f, h = horiz}
            end
        end
    end
    local nameL = Instance.new("TextLabel")
    nameL.AnchorPoint = Vector2.new(0.5, 1)
    nameL.BackgroundTransparency = 1
    nameL.BorderSizePixel = 0
    nameL.Font = Enum.Font.Roboto
    nameL.TextStrokeTransparency = 1
    nameL.Visible = false
    nameL.Parent = root
    local row = Instance.new("Frame")
    row.AnchorPoint = Vector2.new(0.5, 0)
    row.BackgroundTransparency = 1
    row.BorderSizePixel = 0
    row.Visible = false
    row.Parent = root
    local lay = Instance.new("UIListLayout")
    lay.FillDirection = Enum.FillDirection.Horizontal
    lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
    lay.VerticalAlignment = Enum.VerticalAlignment.Center
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    lay.Parent = row
    local iconF = Instance.new("Frame") -- bingkai hitam di sekeliling ikon (kayak referensi)
    iconF.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
    iconF.BorderSizePixel = 0
    iconF.LayoutOrder = 1
    iconF.Visible = false
    iconF.Parent = row
    local img = Instance.new("ImageLabel")
    img.BackgroundTransparency = 1
    img.BorderSizePixel = 0
    img.ScaleType = Enum.ScaleType.Fit
    img.ZIndex = 2
    img.Parent = iconF
    local ph = Instance.new("TextLabel") -- cadangan kalau gambar item belum ada: kotak ungu + nama item
    ph.BackgroundColor3 = Color3.fromRGB(78, 40, 105)
    ph.BorderSizePixel = 0
    ph.Font = Enum.Font.GothamBold
    ph.TextColor3 = Color3.new(1, 1, 1)
    ph.TextScaled = true
    ph.TextWrapped = true
    ph.Visible = false
    ph.ZIndex = 2
    ph.Parent = iconF
    local shade = Instance.new("Frame") -- cooldown: ikon digelapin (tanpa angka)
    shade.Size = UDim2.fromScale(1, 1)
    shade.BackgroundColor3 = Color3.new(0, 0, 0)
    shade.BackgroundTransparency = 0.4
    shade.BorderSizePixel = 0
    shade.Visible = false
    shade.ZIndex = 4
    shade.Parent = iconF
    local distL = Instance.new("TextLabel")
    distL.AutomaticSize = Enum.AutomaticSize.X
    distL.BackgroundTransparency = 1
    distL.BorderSizePixel = 0
    distL.Font = Enum.Font.Roboto
    distL.TextColor3 = Color3.fromRGB(215, 215, 215)
    distL.TextTransparency = 0.35
    distL.TextStrokeColor3 = Color3.fromRGB(190, 190, 190)
    distL.TextStrokeTransparency = 0.8
    distL.LayoutOrder = 2
    distL.Visible = false
    distL.Parent = row
    o.nameL, o.row, o.iconF, o.img, o.ph, o.shade, o.distL = nameL, row, iconF, img, ph, shade, distL
    root.Parent = S.box.ensureGui()
    return o
end
-- layout per frame (BindToRenderStep Last): cuma posisi/ukuran. Isi teks/warna/ikon diset di S.box.apply (ikut siklus update ESP).
-- Ukuran box = tinggi badan (stud) x pixel-per-stud dari KEDALAMAN (depth) kamera, bukan jarak layar titik kepala-kaki:
-- proyeksi vertikal ikut mengecil kalau kamera nunduk (top-down), dan 1 px derau bikin box geter. Cara depth ga kena pitch kamera.
-- Tinggi dihaluskan + deadband 1.6 px, posisi di-snap ke piksel bulat (ukuran genap), teks nama/jarak ukurannya TETAP (ga ikut jarak).
function S.box.render(dt)
    local B = S.box
    local cam = workspace.CurrentCamera
    if not cam then return end
    local corner = B.style == "Corner + Item"
    local vp = cam.ViewportSize
    local th = B.thick
    local ns = math.floor((S.textSize or 13) + 0.5) -- nama: ukuran tetap = slider "Ukuran teks"
    local ds = math.max(8, ns - 2)                  -- jarak: tetap
    local gap = 3
    local ppsBase = vp.Y / (2 * math.tan(math.rad(cam.FieldOfView) / 2)) -- pixel per stud di depth 1 (FOV kamera = vertikal)
    local sm = 1 - math.exp(-(dt or 1 / 60) * 20)
    local scale = B.scale or 1
    for _, v in pairs(pvis) do
        local o = v.box
        if o and o.root.Parent then
            local vis = false
            local hrp, ch = v.hrp, v.char
            if corner and o.on and hrp and hrp.Parent and ch and ch.Parent then
                -- tinggi badan dari konstanta (HipHeight + setengah HRP), BUKAN GetBoundingBox: bbox ikut animasi/tool jadi box geter dan geser
                if o.hrp ~= hrp then
                    o.hrp, o.sH = hrp, nil
                    local hum = ch:FindFirstChildOfClass("Humanoid")
                    local hip = hum and hum.HipHeight or 0
                    if (hum and hum.RigType == Enum.HumanoidRigType.R6) or hip <= 0 then
                        -- R6 / HipHeight 0: kaki nempel ke torso, tinggi kaki dari part-nya (bukan 0, itu bikin box ~1/3 tinggi asli)
                        local leg = ch:FindFirstChild("Left Leg")
                        hip = (leg and leg:IsA("BasePart")) and leg.Size.Y or 2
                    end
                    o.bot = hip + hrp.Size.Y / 2 -- HRP -> telapak kaki
                    o.top = o.bot * 0.9          -- HRP -> puncak kepala
                    o.bh = o.top + o.bot         -- tinggi badan total (stud)
                    o.cy = (o.top - o.bot) / 2   -- tengah badan relatif HRP
                end
                local p = hrp.Position
                local c3 = cam:WorldToViewportPoint(Vector3.new(p.X, p.Y + o.cy, p.Z))
                local depth = c3.Z
                if depth > 0.5 then
                    local Hn = math.max(o.bh * (ppsBase / depth) * scale, 14)
                    local sH = o.sH
                    if not sH or math.abs(Hn - sH) > sH * 0.35 then sH = Hn else sH = sH + (Hn - sH) * sm end
                    o.sH = sH
                    local h, w = o.h, o.w
                    if not h or math.abs(sH - h) >= 1.6 then h = 2 * math.floor(sH / 2 + 0.5) end
                    if not w or math.abs(sH * 0.45 - w) >= 1.6 then w = 2 * math.floor(sH * 0.45 / 2 + 0.5) end
                    local px = math.floor(c3.X + 0.5) - w / 2
                    local py = math.floor(c3.Y + 0.5) - h / 2
                    if px + w > -60 and px < vp.X + 60 and py + h > -60 and py < vp.Y + 60 then
                        vis = true
                        if o.px ~= px or o.py ~= py then
                            o.px, o.py = px, py
                            o.root.Position = UDim2.fromOffset(px, py)
                        end
                        if o.w ~= w or o.h ~= h then
                            o.w, o.h = w, h
                            o.root.Size = UDim2.fromOffset(w, h)
                        end
                        local arm = math.max(math.floor(w * 0.32 + 0.5), 3)
                        if o.arm ~= arm or o.th ~= th then
                            o.arm, o.th = arm, th
                            for _, sg in ipairs(o.segs) do
                                sg.f.Size = sg.h and UDim2.fromOffset(arm, th) or UDim2.fromOffset(th, arm)
                            end
                        end
                        -- ikon item masih ikut tinggi box (kelipatan 2 px, min 14) biar kebaca; teks nama/jarak ukurannya tetap
                        local isz = math.clamp(2 * math.floor(h * 0.13 / 2 + 0.5), 14, 40)
                        if o.isz ~= isz or o.ns ~= ns or o.ds ~= ds then
                            o.isz, o.ns, o.ds = isz, ns, ds
                            local pad = math.max(1, math.floor(isz * 0.05 + 0.5))
                            o.nameL.TextSize = ns
                            o.nameL.Size = UDim2.fromOffset(360, ns + 6)
                            o.nameL.Position = UDim2.new(0.5, 0, 0, -gap)
                            o.row.Size = UDim2.fromOffset(420, isz)
                            o.row.Position = UDim2.new(0.5, 0, 1, gap + 2)
                            o.iconF.Size = UDim2.fromOffset(isz, isz)
                            o.img.Position = UDim2.fromOffset(pad, pad)
                            o.img.Size = UDim2.new(1, -2 * pad, 1, -2 * pad)
                            o.ph.Position = UDim2.fromOffset(pad, pad)
                            o.ph.Size = UDim2.new(1, -2 * pad, 1, -2 * pad)
                            o.distL.TextSize = ds
                            o.distL.Size = UDim2.fromOffset(0, isz)
                            o.row:FindFirstChildOfClass("UIListLayout").Padding = UDim.new(0, math.floor(isz * 0.3 + 0.5))
                        end
                    end
                end
            end
            if o.root.Visible ~= vis then o.root.Visible = vis end
        end
    end
end
-- item yang dibawa: atribut EquippedItem di Player (terbukti dari dump 2026-12-05: "Parrying Dagger", "Riot Shield", "Twist of Fate"); cadangan: atribut karakter, lalu Tool.
-- Nama item di game: Adrenaline Shot, Bandage, Flashlight, Holy Water, Monkey Paw, Motion Tracker, Parrying Dagger, Riot Shield, Shadow Clone, Twist of Fate, WaxBound Candle.
function S.box.itemOf(plr, ch)
    local it = plr and plr:GetAttribute("EquippedItem")
    if type(it) ~= "string" or it == "" then it = ch:GetAttribute("EquippedItem") end
    if type(it) ~= "string" or it == "" then
        local t = ch:FindFirstChildOfClass("Tool")
        it = t and t.Name or nil
    end
    return (type(it) == "string" and it ~= "") and it or nil
end
function S.box.iconFor(key) -- key = nama item ternormalisasi; hasil di-cache (false = ga ada; "Muat ulang ikon" buat cek lagi)
    local B = S.box
    local c = B.icons[key]
    if c ~= nil then return c or nil end
    B.icons[key] = false
    local id = B.itemIds[key]
    if type(id) == "string" and id ~= "" then B.icons[key] = id return id end
    if getcustomasset and isfile then
        local fp = JH.find("icon", "item_" .. key .. ".png")
        if fp then
            local ok, a = pcall(getcustomasset, fp)
            if ok and a and a ~= "" then B.icons[key] = a return a end
        end
    end
    B.fetch(key) -- ga ada di folder lokal: coba unduh dari GitHub (di thread terpisah, sekali per item per sesi)
    return nil
end
-- unduh ikon dari LINKS.AssetBase: pakai items.json (peta nama item -> nama file) kalau ada, kalau ga item_<nama>.png.
-- Disimpan ke jin_hub/jin_icon/item_<nama>.png biar sesi berikutnya langsung dari disk.
function S.box.fetch(key)
    local B = S.box
    if B.dl[key] or not (writefile and getcustomasset and LINKS.AssetBase ~= "") then return end
    B.dl[key] = true
    task.spawn(function()
        if B.manifest == nil then
            B.manifest = "loading"
            local m
            local okR, raw = pcall(function() return game:HttpGet(LINKS.AssetBase .. "items.json") end)
            if okR and type(raw) == "string" then
                local okJ, tbl = pcall(function() return HttpService:JSONDecode(raw) end)
                if okJ and type(tbl) == "table" then
                    m = {}
                    for k, f in pairs(tbl) do
                        if type(k) == "string" and type(f) == "string" then m[(k:lower():gsub("[^%w]+", "_"))] = f end
                    end
                end
            end
            B.manifest = m or false
        else
            local t0 = os.clock()
            while B.manifest == "loading" and os.clock() - t0 < 10 do task.wait(0.1) end
        end
        local man = type(B.manifest) == "table" and B.manifest or nil
        local file = (man and man[key]) or ("item_" .. key .. ".png")
        local okG, data = pcall(function() return game:HttpGet(LINKS.AssetBase .. file) end)
        if okG and type(data) == "string" and #data > 100 and data:sub(2, 4) == "PNG" then
            pcall(writefile, JH.dir("icon") .. "item_" .. key .. ".png", data)
            B.icons[key] = nil -- cek ulang: sekarang ada file lokal
        end
    end)
end
function S.box.dump() -- debug: simpan atribut tiap player + tool-nya buat nyari nama item / atribut cooldown
    local out = {os.date("%H:%M:%S") .. " === dump atribut ==="}
    local function at(inst)
        local t = {}
        for k, v in pairs(inst:GetAttributes()) do t[#t + 1] = k .. "=" .. tostring(v) end
        table.sort(t)
        return table.concat(t, ", ")
    end
    for _, pl in ipairs(Players:GetPlayers()) do
        out[#out + 1] = pl.Name .. " | role " .. tostring(roleOf(pl))
        out[#out + 1] = "  player: " .. at(pl)
        local ch = pl.Character
        if ch then
            out[#out + 1] = "  char: " .. at(ch)
            for _, t in ipairs(ch:GetChildren()) do
                if t:IsA("Tool") then out[#out + 1] = "  tool " .. t.Name .. ": " .. at(t) end
            end
        end
    end
    local ok = appendfile and pcall(appendfile, JH.dir("log") .. "esp_attr_dump.txt", table.concat(out, "\n") .. "\n")
    notify(ok and "Atribut disimpan: jin_log/esp_attr_dump.txt" or "Dump gagal (executor ga punya appendfile)")
end
function S.box.apply(v, c, hrp, hum, now)
    local B = S.box
    local corner = B.style == "Corner + Item" -- gaya lain (termasuk nilai lama dari config) = Highlight
    if v.hl.Enabled == corner then v.hl.Enabled = not corner end
    local o = v.box
    if not corner then
        if o then o.on = false end
        return
    end
    v.hrp = hrp
    if not o or not o.root.Parent then
        if o then pcall(o.root.Destroy, o.root) end
        o = B.make()
        v.box = o
    end
    o.on = true
    if o.col ~= c then
        o.col = c
        o.nameL.TextColor3 = c
        for _, sg in ipairs(o.segs) do sg.f.BackgroundColor3 = c end
    end
    local nm = (v.infoShowName and v.infoName) or ""
    if o.nm ~= nm then
        o.nm = nm
        o.nameL.Text = nm
        o.nameL.Visible = nm ~= ""
    end
    local item = B.itemOf(v.plr, v.char)
    local key = item and (item:lower():gsub("[^%w]+", "_")) or nil
    local tool = item and v.char:FindFirstChildOfClass("Tool")
    local tex = tool and tool.TextureId or ""
    local img = key and (B.iconFor(key) or (tex ~= "" and tex or nil)) or nil
    local hasItem = key ~= nil
    if o.iconF.Visible ~= hasItem then o.iconF.Visible = hasItem end
    local showImg = img ~= nil
    if o.img.Visible ~= showImg then o.img.Visible = showImg end
    if showImg and o.imgId ~= img then o.imgId = img o.img.Image = img end
    local phShow = hasItem and not showImg
    if o.ph.Visible ~= phShow then o.ph.Visible = phShow end
    local phTxt = phShow and item or ""
    if o.phT ~= phTxt then o.phT = phTxt o.ph.Text = phTxt end
    -- cooldown: atribut ParrySpent = dagger belum siap -> ikon digelapin (tanpa angka)
    local cd = key == "parrying_dagger" and v.char:GetAttribute("ParrySpent") and true or false
    if o.shade.Visible ~= cd then o.shade.Visible = cd end
    local dtx = v.infoDist and ("[" .. v.infoDist .. "M]") or ""
    if o.dtx ~= dtx then o.dtx = dtx o.distL.Text = dtx o.distL.Visible = dtx ~= "" end
    local rowOn = hasItem or dtx ~= ""
    if o.row.Visible ~= rowOn then o.row.Visible = rowOn end
end
local svC = setmetatable({}, {__mode = "k"})
local function makeBB(part, offsetY, h)
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.fromOffset(200, h or 24)
    bb.StudsOffset = Vector3.new(0, offsetY, 0)
    bb.AlwaysOnTop = true
    bb.LightInfluence = 0
    bb.Adornee = part
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextColor3 = Color3.new(1, 1, 1)
    lbl.RichText = true
    lbl.TextStrokeTransparency = S.outline and 0.35 or 1
    lbl.Parent = bb
    bb.Parent = espFolder
    return bb, lbl
end
local function setLabel(bb, lbl, text, color, size)
    if lbl.Text ~= text then lbl.Text = text end
    if lbl.TextColor3 ~= color then lbl.TextColor3 = color end
    if lbl.TextSize ~= size then lbl.TextSize = size end
    local en = text ~= ""
    if bb.Enabled ~= en then bb.Enabled = en end
end
function destroyPlayerVis(plr)
    local v = pvis[plr]
    if v then
        pvis[plr] = nil
        if v.hl then pcall(v.hl.Destroy, v.hl) end
        if v.nameBB then pcall(v.nameBB.Destroy, v.nameBB) end
        if v.box then pcall(v.box.root.Destroy, v.box.root) end
    end
end
function destroyObj(inst)
    local o = ovis[inst]
    if o then
        ovis[inst] = nil
        if o.box then pcall(o.box.Destroy, o.box) end
        if o.nameBB then pcall(o.nameBB.Destroy, o.nameBB) end
        if o.distBB then pcall(o.distBB.Destroy, o.distBB) end
    end
end
local function partOf(inst)
    if inst:IsA("BasePart") then return inst end
    if inst:IsA("Model") and inst.PrimaryPart then return inst.PrimaryPart end
    return inst:FindFirstChildWhichIsA("BasePart", true)
end
local function halfHeight(inst)
    local ok, h = pcall(function()
        if inst:IsA("Model") then return inst:GetExtentsSize().Y end
        return inst.Size.Y
    end)
    return ((ok and h or 4) / 2) + 1.2
end
local function createObj(cat, inst)
    local box = Instance.new("Highlight")
    box.Adornee = inst
    box.FillTransparency = 0.6
    box.OutlineTransparency = 0
    box.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    box.Parent = espFolder
    local part = partOf(inst)
    local o = {cat = cat, box = box, part = part}
    if part then
        local hh = halfHeight(inst)
        o.hh = hh
        if cat == "generator" then
            -- persen di TENGAH generator: offset dunia = pusat bounding box - posisi part
            o.nameBB, o.nameLbl = makeBB(part, 0, 30)
            local okB, cf = pcall(function() return (inst:GetBoundingBox()) end)
            if okB and cf then o.nameBB.StudsOffsetWorldSpace = cf.Position - part.Position end
        else
            o.nameBB, o.nameLbl = makeBB(part, hh)
        end
    end
    ovis[inst] = o
    return o
end
local GEN_PROG_KEYS = {"progress", "percent", "repair", "completion"}
local GEN_DONE_KEYS = {"complete", "finish", "repaired", "fixed", "done", "powered"}
local GEN_SKIP_KEYS = {"max", "speed", "rate", "skill", "time", "count", "player"}
local genCache = setmetatable({}, {__mode = "k"})
local function keyHit(name, list)
    name = name:lower()
    for _, k in ipairs(list) do
        if name:find(k, 1, true) then return true end
    end
    return false
end
local function genScan(inst)
    local c = {at = os.clock()}
    local list = {inst}
    for _, d in ipairs(inst:GetDescendants()) do list[#list + 1] = d end
    for _, o in ipairs(list) do
        for k, v in pairs(o:GetAttributes()) do
            if type(v) == "number" and not c.prog and keyHit(k, GEN_PROG_KEYS) and not keyHit(k, GEN_SKIP_KEYS) then
                c.prog = {o, k}
            elseif type(v) == "boolean" and not c.done and keyHit(k, GEN_DONE_KEYS) then
                c.done = {o, k}
            end
        end
        if o:IsA("NumberValue") or o:IsA("IntValue") then
            if not c.prog and keyHit(o.Name, GEN_PROG_KEYS) and not keyHit(o.Name, GEN_SKIP_KEYS) then c.prog = {o} end
        elseif o:IsA("BoolValue") then
            if not c.done and keyHit(o.Name, GEN_DONE_KEYS) then c.done = {o} end
        end
    end
    return c
end
local function genRead(ref)
    local o, k = ref[1], ref[2]
    if not o.Parent then return nil end
    if k then return o:GetAttribute(k) end
    return o.Value
end
local function genProgress(inst)
    local c = genCache[inst]
    if not c or (not c.prog and not c.done and os.clock() - c.at > 3) then
        c = genScan(inst)
        genCache[inst] = c
    end
    local done, prog = false, nil
    if c.done then
        local v = genRead(c.done)
        if v == nil then genCache[inst] = nil elseif v == true then done = true end
    end
    if c.prog then
        local v = genRead(c.prog)
        if v == nil then
            genCache[inst] = nil
        elseif type(v) == "number" then
            local name = c.prog[2] or c.prog[1].Name
            if c.pct or v > 1 or name:lower():find("percent", 1, true) then c.pct = true v = v / 100 end
            prog = math.clamp(v, 0, 1)
            if prog >= 0.995 then done = true end
        end
    end
    return prog, done
end
local PAL_DOWN_KEYS = {"drop", "fall", "down", "broken", "destroy"}
local palCache = setmetatable({}, {__mode = "k"})
local function palletDownRaw(inst)
    local c = palCache[inst]
    if not c or (not c.ref and os.clock() - c.at > 3) then
        c = {at = os.clock()}
        local list = {inst}
        for _, d in ipairs(inst:GetDescendants()) do list[#list + 1] = d end
        for _, o in ipairs(list) do
            if c.ref then break end
            for k, v in pairs(o:GetAttributes()) do
                if type(v) == "boolean" and keyHit(k, PAL_DOWN_KEYS) then c.ref = {o, k} break end
            end
            if not c.ref and o:IsA("BoolValue") and keyHit(o.Name, PAL_DOWN_KEYS) then c.ref = {o} end
        end
        palCache[inst] = c
    end
    if not c.ref then
        local intact = inst:FindFirstChild("Intact")
        if not intact then return inst:FindFirstChild("Broken") ~= nil end
        local n = 0
        for _, d in ipairs(intact:GetDescendants()) do
            if d:IsA("BasePart") then
                n = n + 1
                if d.Transparency < 0.99 then return false end
            end
        end
        return n > 0
    end
    local v = genRead(c.ref)
    if v == nil then palCache[inst] = nil return false end
    return v == true
end
local palRes = setmetatable({}, {__mode = "k"})
local function palletDown(inst)
    local r, now = palRes[inst], os.clock()
    if r and now - r.t < 1.5 then return r.v end
    local v = palletDownRaw(inst)
    if r then r.v, r.t = v, now else palRes[inst] = {v = v, t = now} end
    return v
end
S.partOf, S.genProgress, S.palletDown = partOf, genProgress, palletDownRaw
local objAt, lobbySince = 0, nil
local ESP_WHITE = Color3.new(1, 1, 1)
local function esc(t)
    return (t:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end
local function rich(t, col)
    return '<font color="#' .. col:ToHex() .. '">' .. esc(t) .. "</font>"
end
local DIST_TXT = {}
local function distTxt(d)
    local t = DIST_TXT[d]
    if not t then
        t = '<font color="#FFFFFF">[' .. d .. "M]</font>"
        DIST_TXT[d] = t
    end
    return t
end
function update()
    local now = os.clock()
    local lc = lp.Character
    local lhrp = lc and lc:FindFirstChild("HumanoidRootPart")
    local maxD = S.maxDist > 0 and S.maxDist or math.huge
    local textMax = S.textDist > 0 and S.textDist or math.huge
    local ts = S.textSize
    local killers = getKillers()
    local lobby = false
    if S.hideSpec then
        local live = false
        for g in pairs(found.generator) do
            if g.Parent and g:IsDescendantOf(workspace) then live = true break end
        end
        local raw = (not live) or isSpectator(lp)
        -- debounce: masuk lobby harus stabil ~1 detik, biar deteksi yang flap ga ngancurin/ngebuat ulang ESP (kedut)
        if raw then lobbySince = lobbySince or now else lobbySince = nil end
        lobby = raw and (now - lobbySince) >= 1
    else
        lobbySince = nil
    end
    S.lobby = lobby
    if lobby then
        for plr in pairs(pvis) do destroyPlayerVis(plr) end
        for inst in pairs(ovis) do destroyObj(inst) end
        if selfBB.bb then selfBB.bb.Enabled = false end
        return
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp then
            local char = plr.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local role = roleOf(plr)
            local alive = hrp and hum and hum.Health > 0 and not (S.hideSpec and isSpectator(plr))
            local key = role
            if alive and role == "survivor" then
                -- scan state (atribut/anim/raycast) itu bagian paling berat -> dicache 0.45 dtk per player
                local sc = svC[plr]
                if not sc or sc.ch ~= char or now - sc.t >= 0.45 then
                    local k = survivorState(plr, char, hum, hrp, killers)
                    if sc then sc.k, sc.t, sc.ch = k, now, char else sc = {k = k, t = now, ch = char} svC[plr] = sc end
                end
                key = sc.k
                if not S.cat[key].on then key = "survivor" end
            end
            if alive and S.cat[key].on then
                local v = pvis[plr]
                if not v or v.char ~= char or not v.hl.Parent then
                    destroyPlayerVis(plr)
                    local hl = Instance.new("Highlight")
                    hl.Adornee = char
                    hl.FillTransparency = 0.6
                    hl.OutlineTransparency = 0
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.Parent = espFolder
                    local nbb, nlbl = makeBB(hrp, 3.4)
                    v = {hl = hl, nameBB = nbb, nameLbl = nlbl, char = char}
                    pvis[plr] = v
                end
                local c = S.cat[key].color
                v.baseCol = c
                local vl = S.vlock
                local vk = vl and vl.on and vl.set[plr]
                if vk then c = (vk == "lock") and vl.colLock or vl.colFov end
                if v.hl.FillColor ~= c then v.hl.FillColor, v.hl.OutlineColor = c, c end
                local dist = lhrp and math.floor((hrp.Position - lhrp.Position).Magnitude)
                -- satu baris: Nama [tag] berwarna + [72M] putih; string rich dicache, cuma dibuat ulang kalau berubah
                local tag = TAG[key]
                local nameTxt = plr.DisplayName .. (tag and (" [" .. tag .. "]") or "") .. (vk == "lock" and " [LOCK]" or "")
                local txt = ""
                if S.names then
                    if v.nk ~= nameTxt or v.nc ~= c then v.nk, v.nc, v.nr = nameTxt, c, rich(nameTxt, c) end
                    txt = v.nr
                end
                if S.dist and dist then txt = txt .. (txt ~= "" and " " or "") .. distTxt(dist) end
                if dist and dist > textMax then txt = "" end
                local refStyle = S.box.style == "Corner + Item"
                if refStyle then txt = "" end -- gaya referensi punya panel nama/jarak sendiri
                setLabel(v.nameBB, v.nameLbl, txt, ESP_WHITE, ts)
                v.plr, v.infoName, v.infoShowName, v.infoTs = plr, plr.DisplayName, S.names, ts
                v.infoDist = (S.dist and dist and dist <= textMax) and dist or nil
                S.box.apply(v, c, hrp, hum, now)
            else
                destroyPlayerVis(plr)
            end
        end
    end
    for plr in pairs(pvis) do if not plr.Parent then destroyPlayerVis(plr) end end
    local lhum = lc and lc:FindFirstChildOfClass("Humanoid")
    local lvl = 0
    if S.cat.chased.on and lhrp and lhum and lhum.Health > 0 and roleOf(lp) == "survivor" then
        local _, chasedNow = survivorState(lp, lc, lhum, lhrp, killers)
        if chasedNow then
            local base = S.chaseDist > 0 and S.chaseDist or 40
            local dk = math.huge
            for _, k in ipairs(killers) do
                dk = math.min(dk, (lhrp.Position - k.hrp.Position).Magnitude)
            end
            lvl = dk <= base * 0.4 and 3 or (dk <= base * 0.75 and 2 or 1)
        end
    end
    if lvl > 0 then
        if not selfBB.bb or not selfBB.bb.Parent or selfBB.bb.Adornee ~= lhrp then
            if selfBB.bb then pcall(function() selfBB.bb:Destroy() end) end
            selfBB.bb, selfBB.lbl = makeBB(lhrp, 6.6, 44)
        end
        setLabel(selfBB.bb, selfBB.lbl, string.rep("!", lvl), S.chaseCol[lvl], ts + 16)
    elseif selfBB.bb then
        selfBB.bb.Enabled = false
    end
    -- objek: pass berat (GetDescendants/pivot) dibatasi ~1.2x per detik
    if now - objAt < 0.8 then return end
    objAt = now
    local plCount = 0
    for _ in pairs(pvis) do plCount = plCount + 1 end
    local hlBudget = math.max(0, math.min(S.hlMax or 8, 30 - plCount))
    local cand = {}
    for cat, set in pairs(found) do
        local isGen = cat == "generator"
        local enabled = S.cat[cat].on and (isGen or cat == "trap" or S.objOn)
        for inst in pairs(set) do
            if not inst:IsDescendantOf(workspace) then
                set[inst] = nil
                destroyObj(inst)
            elseif not enabled then
                destroyObj(inst)
            else
                local dist = lhrp and (inst:GetPivot().Position - lhrp.Position).Magnitude
                if dist and dist > maxD then
                    local o = ovis[inst]
                    if o then
                        o.box.Enabled = false
                        if o.nameBB then o.nameBB.Enabled = false end
                        if o.distBB then o.distBB.Enabled = false end
                    end
                else
                    local prog, done
                    if isGen then prog, done = genProgress(inst) end
                    if (isGen and S.genHideDone and done) or (cat == "pallet" and S.palHideDown and palletDown(inst)) then
                        destroyObj(inst)
                    else
                        local o = ovis[inst] or createObj(cat, inst)
                        local c = S.cat[cat].color
                        if isGen and S.genProgCol and prog then c = c:Lerp(S.genDoneCol, prog) end
                        if o.box.FillColor ~= c then o.box.FillColor, o.box.OutlineColor = c, c end
                        cand[#cand + 1] = {o = o, d = dist or 0}
                        if o.nameBB then
                            local ds = (S.objDist and dist) and ("[%dM]"):format(math.floor(dist)) or nil
                            if isGen then
                                local txt = prog and (math.floor(prog * 100 + 0.5) .. "%") or "GEN"
                                setLabel(o.nameBB, o.nameLbl, txt, c, ts + 4)
                                if ds and not o.distBB and o.part then
                                    o.distBB, o.distLbl = makeBB(o.part, -(o.hh or 3))
                                end
                                if o.distBB then setLabel(o.distBB, o.distLbl, ds or "", ESP_WHITE, ts) end
                            else
                                local txt = S.names and rich(CAT[cat].label, c) or ""
                                if ds then txt = txt .. (txt ~= "" and " " or "") .. rich(ds, ESP_WHITE) end
                                setLabel(o.nameBB, o.nameLbl, txt, ESP_WHITE, ts)
                            end
                        end
                    end
                end
            end
        end
    end
    table.sort(cand, function(a, b) return a.d < b.d end)
    for idx, e in ipairs(cand) do
        local en = idx <= hlBudget
        if e.o.box.Enabled ~= en then e.o.box.Enabled = en end
    end
end
S.espRestyle = function()
    local st = S.outline and 0.35 or 1
    for _, v in pairs(pvis) do if v.nameLbl then v.nameLbl.TextStrokeTransparency = st end end
    for _, o in pairs(ovis) do
        if o.nameLbl then o.nameLbl.TextStrokeTransparency = st end
        if o.distLbl then o.distLbl.TextStrokeTransparency = st end
    end
    if selfBB.lbl then selfBB.lbl.TextStrokeTransparency = st end
end
local CONE_N = 12
coneFolder = Instance.new("Folder")
coneFolder.Name = tostring(math.random(1000000, 9999999))
local coneW = {}
for i = 1, CONE_N * 2 do
    local w = Instance.new("WedgePart")
    w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch, w.CastShadow = true, false, false, false, false
    w.Material = Enum.Material.Neon
    w.Size = Vector3.new(0.05, 1, 1)
    w.Parent = coneFolder
    coneW[i] = w
end
local function mkLine(col)
    local l = Instance.new("Part")
    l.Anchored, l.CanCollide, l.CanQuery, l.CanTouch, l.CastShadow = true, false, false, false, false
    l.Material = Enum.Material.Neon
    l.Transparency = 0.15
    l.Color = col
    l.Size = Vector3.new(0.14, 0.14, 1)
    l.Parent = coneFolder
    return l
end
local coneLineA, coneLineB = mkLine(Color3.fromRGB(255, 255, 255)), mkLine(Color3.fromRGB(60, 255, 90))
local function placeLine(l, origin, dir, len)
    if dir.Magnitude < 0.01 then l.Transparency = 1 return end
    dir = dir.Unit
    l.Transparency = 0.15
    l.Size = Vector3.new(0.14, 0.14, len)
    l.CFrame = CFrame.lookAt(origin + dir * (len / 2), origin + dir * len)
end
local coneRP = RaycastParams.new()
coneRP.FilterType = Enum.RaycastFilterType.Exclude
coneRP.RespectCanCollide = true
local function tri3(a, b, c, w1, w2)
    local ab, ac, bc = b - a, c - a, c - b
    local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
    if abd > acd and abd > bcd then c, a = a, c
    elseif acd > bcd and acd > abd then a, b = b, a end
    ab, ac, bc = b - a, c - a, c - b
    if ac:Cross(ab).Magnitude < 1e-3 then w1.Transparency, w2.Transparency = 1, 1 return end
    local right = ac:Cross(ab).Unit
    local up = bc:Cross(right).Unit
    local back = bc.Unit
    local h = math.abs(ab:Dot(up))
    w1.Size = Vector3.new(0.05, h, math.abs(ab:Dot(back)))
    w1.CFrame = CFrame.fromMatrix((a + b) / 2, right, up, back)
    w2.Size = Vector3.new(0.05, h, math.abs(ac:Dot(back)))
    w2.CFrame = CFrame.fromMatrix((a + c) / 2, -right, up, -back)
end
local function groundAt(p, fy)
    local r = workspace:Raycast(Vector3.new(p.X, fy + 4, p.Z), Vector3.new(0, -14, 0), coneRP)
    if r and r.Normal.Y > 0.6 then return r.Position + Vector3.new(0, 0.12, 0) end
    return Vector3.new(p.X, fy + 0.12, p.Z)
end
local coneC = {t = 0, ks = {}, selfK = false}
function updateCone()
    if S.lobby or not (S.cone.on or S.cone.line or S.cone.body) then coneFolder.Parent = nil return end
    local now = os.clock()
    if now - coneC.t > 0.15 then
        coneC.t = now
        coneC.selfK = roleOf(lp) == "killer"
        coneC.ks = getKillers()
        local ex = {coneFolder}
        for _, p in ipairs(Players:GetPlayers()) do if p.Character then ex[#ex + 1] = p.Character end end
        coneRP.FilterDescendantsInstances = ex
    end
    local k = coneC.ks[1]
    if coneC.selfK or not (k and k.hrp.Parent) then coneFolder.Parent = nil return end
    if now - (coneC.g or 0) < 0.033 and coneFolder.Parent then return end
    coneC.g = now
    local cl = k.char:GetAttribute("CamLook")
    local look = (typeof(cl) == "Vector3") and cl or k.hrp.CFrame.LookVector
    look = Vector3.new(look.X, 0, look.Z)
    if look.Magnitude < 0.01 then
        local lv = k.hrp.CFrame.LookVector
        look = Vector3.new(lv.X, 0, lv.Z)
    end
    look = look.Unit
    local prev = S.cone.look
    if prev then
        local mix = prev:Lerp(look, 0.4)
        if mix.Magnitude > 0.05 then look = mix.Unit end
    end
    S.cone.look = look
    local o = groundAt(k.hrp.Position, k.hrp.Position.Y - 3)
    local half = math.rad(S.cone.angle / 2)
    if S.cone.on then
        local pts = {}
        for i = 0, CONE_N do
            local dir = CFrame.Angles(0, -half + 2 * half * (i / CONE_N), 0):VectorToWorldSpace(look)
            pts[i] = groundAt(o + dir * S.cone.range, o.Y)
        end
        for i = 1, CONE_N do
            local w1, w2 = coneW[i * 2 - 1], coneW[i * 2]
            w1.Color, w2.Color = S.cone.color, S.cone.color
            w1.Transparency, w2.Transparency = S.cone.transp, S.cone.transp
            tri3(o, pts[i - 1], pts[i], w1, w2)
        end
    else
        for i = 1, CONE_N * 2 do coneW[i].Transparency = 1 end
    end
    local head = k.char:FindFirstChild("Head")
    local ho = head and head.Position or (k.hrp.Position + Vector3.new(0, 1.5, 0))
    if S.cone.line then
        coneLineA.Color = S.cone.lineColor
        placeLine(coneLineA, ho, look, S.cone.lineLen)
    else
        coneLineA.Transparency = 1
    end
    if S.cone.body then
        local lv = k.hrp.CFrame.LookVector
        coneLineB.Color = S.cone.bodyColor
        placeLine(coneLineB, ho - Vector3.new(0, 0.3, 0), Vector3.new(lv.X, 0, lv.Z), S.cone.lineLen)
    else
        coneLineB.Transparency = 1
    end
    coneFolder.Parent = workspace
end
local Check, Line, Goal, action
local scBound, scBusy = {}, false
local function press()
    if getconnections then
        local fired = false
        for _, c in ipairs(getconnections(action.MouseButton1Down)) do
            local f = c.Function
            local ok, sc = pcall(function() return getfenv(f).script end)
            if f and ok and sc and sc.Name:lower():find("skillcheck", 1, true) then
                pcall(f); fired = true
            end
        end
        if fired then return end
    end
    if firesignal then firesignal(action.MouseButton1Down) end
end
local function pickKind()
    local m = S.sc.mode
    if m ~= "Random" then return m == "Instant" and "Perfect" or m end -- jarum ga pernah lompat; config lama "Instant" = Perfect
    return math.random() < 0.70 and "Perfect" or "Great"
end
local function arm()
    if scBusy or not S.sc.enabled or not Check then return end
    scBusy = true
    local C, L, G = Check, Line, Goal
    task.spawn(function()
        task.wait()
        local handled = G.Rotation
        if C.Visible and S.sc.enabled then
            local kind = pickKind()
            local off = (kind == "Great") and (137 + math.random(-10, 10)) or (109 + math.random(-4, 4))
            local target = handled + off
            if kind ~= "Instant" then
                while running and S.sc.enabled and C.Visible and G.Rotation == handled and L.Rotation < target - 10 do
                    RS.Heartbeat:Wait()
                end
            end
            if C.Visible and S.sc.enabled and G.Rotation == handled then
                L.Rotation = target
                pcall(press)
            end
        end
        task.wait(0.12)
        scBusy = false
        if running and S.sc.enabled and C.Visible and G.Rotation ~= handled then arm() end
    end)
end
function scUnbind()
    for _, c in ipairs(scBound) do pcall(function() c:Disconnect() end) end
    scBound = {}
end
function scBind()
    local g = pg:FindFirstChild("SkillCheckPromptGui")
    local c = g and g:FindFirstChild("Check")
    local l = c and c:FindFirstChild("Line")
    local gl = c and c:FindFirstChild("Goal")
    local m = pg:FindFirstChild("Survivor-mob")
    local ctl = m and m:FindFirstChild("Controls")
    local a = ctl and ctl:FindFirstChild("action")
    if not (c and l and gl and a) then return end
    if c == Check and a == action then return end
    scUnbind()
    Check, Line, Goal, action = c, l, gl, a
    scBusy = false
    scBound[#scBound + 1] = Check:GetPropertyChangedSignal("Visible"):Connect(function() if Check.Visible then arm() end end)
    scBound[#scBound + 1] = Goal:GetPropertyChangedSignal("Rotation"):Connect(function() if Check.Visible then arm() end end)
end
local fbOrig
function fbSave()
    if fbOrig then return end
    local atm = Lighting:FindFirstChildOfClass("Atmosphere")
    fbOrig = {
        Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd,
        FogStart = Lighting.FogStart, GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient,
        OutdoorAmbient = Lighting.OutdoorAmbient, atm = atm, Density = atm and atm.Density, Haze = atm and atm.Haze,
    }
end
local fbAtm
local FB_AMB = Color3.fromRGB(190, 190, 190)
function fbApply()
    local L = Lighting
    if L.Brightness ~= S.fb.bright then L.Brightness = S.fb.bright end
    if L.ClockTime ~= 14 then L.ClockTime = 14 end
    if L.FogStart ~= 0 then L.FogStart = 0 end
    if L.FogEnd ~= 1e6 then L.FogEnd = 1e6 end
    if L.GlobalShadows then L.GlobalShadows = false end
    if L.Ambient ~= FB_AMB then L.Ambient = FB_AMB end
    if L.OutdoorAmbient ~= FB_AMB then L.OutdoorAmbient = FB_AMB end
    if not (fbAtm and fbAtm.Parent) then fbAtm = L:FindFirstChildOfClass("Atmosphere") end
    if fbAtm then
        if fbAtm.Density ~= 0 then fbAtm.Density = 0 end
        if fbAtm.Haze ~= 0 then fbAtm.Haze = 0 end
    end
end
function fbRestore()
    local o = fbOrig
    if not o then return end
    fbOrig = nil
    pcall(function()
        Lighting.Brightness, Lighting.ClockTime = o.Brightness, o.ClockTime
        Lighting.FogEnd, Lighting.FogStart = o.FogEnd, o.FogStart
        Lighting.GlobalShadows = (not S.al.shadows) and o.GlobalShadows
        Lighting.Ambient, Lighting.OutdoorAmbient = o.Ambient, o.OutdoorAmbient
        if o.atm and o.atm.Parent then o.atm.Density, o.atm.Haze = o.Density, o.Haze end
    end)
end
local shadowOrig
function shadowsSave()
    if shadowOrig ~= nil then return end
    if fbOrig then shadowOrig = fbOrig.GlobalShadows else shadowOrig = Lighting.GlobalShadows end
end
function shadowsRestore()
    if shadowOrig ~= nil then
        if not S.fb.on then Lighting.GlobalShadows = shadowOrig end
        shadowOrig = nil
    end
end
end
local FX = {ParticleEmitter = 1, Trail = 1, Beam = 1, Smoke = 1, Fire = 1, Sparkles = 1}
local fxOff = {}
local function fxKill(i)
    if FX[i.ClassName] and i.Enabled then fxOff[i] = true; i.Enabled = false end
end
local function particlesScan()
    task.spawn(function()
        local d = workspace:GetDescendants()
        for idx, i in ipairs(d) do
            if not running or not S.al.particles then return end
            pcall(fxKill, i)
            if idx % 500 == 0 then task.wait() end
        end
    end)
end
local function particlesRestore()
    for i in pairs(fxOff) do if i.Parent then pcall(function() i.Enabled = true end) end end
    fxOff = {}
end
local postSweep, postRestore, setQuality, Reg, CFG_FILE, loading, dirty, loadConfig, gui, HEAD, PADL, PADR, curSize, curRatio, isOpen, setOpen, applyLayout, tabHolder, content, selectTab, tHome, tKill, tMisc, tSet, curFps, refreshDash, tabList, setSidebar, applyTheme, sideOpen, sideLabels
do
local POST = {BloomEffect = 1, BlurEffect = 1, ColorCorrectionEffect = 1, DepthOfFieldEffect = 1, SunRaysEffect = 1}
local postOff = {}
function postSweep()
    for _, root in ipairs({Lighting, workspace.CurrentCamera}) do
        if root then
            for _, e in ipairs(root:GetChildren()) do
                if POST[e.ClassName] and e.Enabled then postOff[e] = true; e.Enabled = false end
            end
        end
    end
end
function postRestore()
    for e in pairs(postOff) do if e.Parent then pcall(function() e.Enabled = true end) end end
    postOff = {}
end
local origQuality
function setQuality(low)
    pcall(function()
        local r = settings().Rendering
        if low then
            origQuality = origQuality or r.QualityLevel
            r.QualityLevel = Enum.QualityLevel.Level01
        elseif origQuality then
            r.QualityLevel = origQuality
            origQuality = nil
        end
    end)
end
local F_MED, F_BOLD = Enum.Font.GothamMedium, Enum.Font.GothamBold
local T = {
    text = Color3.fromRGB(244, 244, 245), dim = Color3.fromRGB(128, 128, 134),
    stroke = Color3.fromRGB(52, 52, 58), off = Color3.fromRGB(44, 44, 47), btn = Color3.fromRGB(26, 26, 28),
    hov = Color3.fromRGB(40, 40, 44),
    acc0 = Color3.fromRGB(255, 255, 255), acc1 = Color3.fromRGB(168, 168, 174),
    bg0 = Color3.fromRGB(24, 24, 28), bg1 = Color3.fromRGB(10, 10, 13),
    side0 = Color3.fromRGB(18, 18, 21), side1 = Color3.fromRGB(10, 10, 12),
    card0 = Color3.fromRGB(34, 34, 38), card1 = Color3.fromRGB(22, 22, 25),
    sel = Color3.fromRGB(38, 38, 41),
}
T.card = T.card1
local WHITE, INK = Color3.new(1, 1, 1), Color3.fromRGB(12, 12, 12)
T.knobOn, T.knobOff, T.knob = INK, Color3.fromRGB(170, 170, 170), WHITE
T.pill, T.pillText = Color3.fromRGB(240, 240, 242), INK
T.hair0, T.hair1 = Color3.fromRGB(210, 210, 220), Color3.fromRGB(70, 70, 78)
local PALETTE = {
    Color3.fromRGB(255, 255, 255), Color3.fromRGB(0, 255, 120), Color3.fromRGB(255, 50, 50), Color3.fromRGB(0, 170, 255),
    Color3.fromRGB(255, 235, 0), Color3.fromRGB(170, 80, 255), Color3.fromRGB(255, 140, 0), Color3.fromRGB(255, 105, 180),
}
local LEFT, RIGHT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
-- ===== Tema (gelap/terang) + aksen custom =====
-- CANDKEYS sengaja ga termasuk acc0/acc1 (itu warna literal putih buat track toggle, dipake di mana2 termasuk
-- bukan konteks tema, kalo ikut disapu bakal salah kena).
local CANDKEYS = {"text", "dim", "stroke", "off", "btn", "hov", "bg0", "bg1", "side0", "side1", "card0", "card1", "sel"}
local EXTRAKEYS = {"acc0", "acc1", "knobOn", "knobOff", "knob", "pill", "pillText", "hair0", "hair1"}
local DARK_T = {}
for _, k in ipairs(CANDKEYS) do DARK_T[k] = T[k] end
for _, k in ipairs(EXTRAKEYS) do DARK_T[k] = T[k] end
local LIGHT_T = {
    text = Color3.fromRGB(22, 24, 30), dim = Color3.fromRGB(110, 116, 130), stroke = Color3.fromRGB(196, 201, 212),
    off = Color3.fromRGB(208, 212, 222), btn = Color3.fromRGB(232, 235, 242), hov = Color3.fromRGB(218, 222, 232),
    bg0 = Color3.fromRGB(250, 251, 254), bg1 = Color3.fromRGB(236, 240, 247),
    side0 = Color3.fromRGB(255, 255, 255), side1 = Color3.fromRGB(241, 244, 250),
    card0 = Color3.fromRGB(255, 255, 255), card1 = Color3.fromRGB(246, 248, 252),
    sel = Color3.fromRGB(220, 225, 236),
    acc0 = Color3.fromRGB(20, 20, 24), acc1 = Color3.fromRGB(72, 74, 84),
    knobOn = WHITE, knobOff = Color3.fromRGB(252, 252, 254), knob = Color3.fromRGB(20, 20, 24),
    pill = Color3.fromRGB(20, 22, 28), pillText = WHITE,
    hair0 = WHITE, hair1 = Color3.fromRGB(165, 172, 188),
}
-- level transparansi "kaca": sama buat dua tema (fadeIn nyimpen nilai awal)
local GL = {main = 0.16, side = 0.3, card = 0.4}
local themeReg, gradReg, themeHooks = {}, {}, {}
local curThemeMode = "dark"
local gradDrv
local featIndex, sideHeads = {}, {}
local function indexFeature(card, label, row) featIndex[#featIndex + 1] = {label = label, card = card, row = row} end
local navOrder = 0
local function nextNav() navOrder = navOrder + 1 return navOrder end
local function styleHead(e, open)
    e.l.Visible = open
    e.h.Visible = open or not e.first
    e.h.Size = UDim2.new(1, -12, 0, open and (e.first and 14 or 17) or 7)
end
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do
        o[k] = v
        if typeof(v) == "Color3" and v ~= WHITE then
            for _, tk in ipairs(CANDKEYS) do
                if v == T[tk] then themeReg[#themeReg + 1] = {o, k, tk} break end
            end
        end
    end
    if parent then o.Parent = parent end
    return o
end
local function round(o, r) return new("UICorner", {CornerRadius = UDim.new(0, r or 8)}, o) end
local function outline(o, c, th) return new("UIStroke", {Color = c or T.stroke, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o) end
local function keyFor(c, hint)
    if hint then return hint end
    local found
    for _, tk in ipairs(CANDKEYS) do
        if c == T[tk] then found = tk end
    end
    return found
end
local function unreg(o, k)
    for i = #themeReg, 1, -1 do
        local e = themeReg[i]
        if e[1] == o and e[2] == k then table.remove(themeReg, i) end
    end
end
-- ka/kb = nama kunci tema (biar ga ambigu pas warna dua tema kebetulan sama); ta/tb = transparansi gradient (kaca)
local function grad(o, c0, c1, rot, ka, kb, ta, tb)
    local g = new("UIGradient", {Color = ColorSequence.new(c0, c1), Rotation = rot or 0}, o)
    if ta then g.Transparency = NumberSequence.new(ta, tb or ta) end
    local k0, k1 = keyFor(c0, ka), keyFor(c1, kb)
    if k0 or k1 then gradReg[#gradReg + 1] = {g = g, k0 = k0, k1 = k1, c0 = c0, c1 = c1, cur0 = c0, cur1 = c1} end
    return g
end
local function panel(o)
    unreg(o, "BackgroundColor3") -- warna dasar panel = WHITE (dikali gradient), jangan ikut disapu tema
    o.BackgroundColor3 = WHITE
    o.BackgroundTransparency = GL.card
    grad(o, T.card0, T.card1, 90, "card0", "card1")
    return o
end
local function pad(o, l, t, r, b)
    return new("UIPadding", {PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r), PaddingBottom = UDim.new(0, b)}, o)
end
local function vlist(o, gap, dir)
    return new("UIListLayout", {Padding = UDim.new(0, gap or 6), SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = dir or Enum.FillDirection.Vertical}, o)
end
local function mkLabel(parent, txt, size, color, font, align)
    return new("TextLabel", {BackgroundTransparency = 1, Text = txt, TextSize = size or 12, TextColor3 = color or T.text,
        Font = font or F_MED, TextXAlignment = align or LEFT}, parent)
end
local function tw(o, t, p, style, dir)
    TS:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), p):Play()
end
local fadeIn
do
local origT = setmetatable({}, {__mode = "k"})
fadeIn = function(root, dur)
    local list = {root}
    for _, d in ipairs(root:GetDescendants()) do list[#list + 1] = d end
    for _, o in ipairs(list) do
        local props
        if o:IsA("GuiObject") then
            props = {"BackgroundTransparency"}
            if o:IsA("TextLabel") or o:IsA("TextButton") then props[#props + 1] = "TextTransparency" end
            if o:IsA("ImageLabel") or o:IsA("ImageButton") then props[#props + 1] = "ImageTransparency" end
        elseif o:IsA("UIStroke") then
            props = {"Transparency"}
        end
        if props then
            local rec = origT[o]
            if not rec then
                rec = {}
                for _, k in ipairs(props) do rec[k] = o[k] end
                origT[o] = rec
            end
            local goal = {}
            for _, k in ipairs(props) do
                if rec[k] < 1 then o[k] = 1 goal[k] = rec[k] end
            end
            if next(goal) then tw(o, dur or 0.16, goal) end
        end
    end
end
end
local function hover(btn, normal, over)
    local kn, ko = keyFor(normal), keyFor(over)
    track(btn.MouseEnter:Connect(function() tw(btn, 0.12, {BackgroundColor3 = ko and T[ko] or over}) end))
    track(btn.MouseLeave:Connect(function() tw(btn, 0.15, {BackgroundColor3 = kn and T[kn] or normal}) end))
end
local function esc(s) return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
local function headshot(uid) return "rbxthumb://type=AvatarHeadShot&id=" .. uid .. "&w=150&h=150" end
local avCache = {}
local function setAvatar(img, uid)
    img.Image = avCache[uid] or headshot(uid)
    if avCache[uid] then return end
    task.spawn(function()
        local ok, url = pcall(function()
            return Players:GetUserThumbnailAsync(uid, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
        end)
        if ok and url then
            avCache[uid] = url
            if img.Parent then img.Image = url end
        end
    end)
end
local function mkAvatar(parent, size, uid, name)
    local f = new("Frame", {Size = UDim2.fromOffset(size, size), BackgroundColor3 = T.btn, BorderSizePixel = 0}, parent)
    round(f, size / 2)
    local ch = mkLabel(f, string.upper(string.sub(name or "?", 1, 1)), math.floor(size * 0.5), T.dim, F_BOLD, CENTER)
    ch.Size = UDim2.new(1, 0, 1, 0)
    local img = new("ImageLabel", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = "", ZIndex = 2}, f)
    round(img, size / 2)
    setAvatar(img, uid)
    return f, img
end
local function draggable(handle, target, onTap)
    local dragging, moved, start, startPos = false, false, nil, nil
    track(handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, moved = true, false
            start, startPos = i.Position, target.Position
        end
    end))
    track(UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - start
            if d.Magnitude > 6 then moved = true end
            if moved then
                target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end
    end))
    track(UIS.InputEnded:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            if not moved and onTap then onTap() end
        end
    end))
end
local function dragBar(hit, scroll, onX)
    local dragging = false
    track(hit.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            scroll.ScrollingEnabled = false
            onX(i.Position.X)
        end
    end))
    track(UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            onX(i.Position.X)
        end
    end))
    track(UIS.InputEnded:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            scroll.ScrollingEnabled = true
        end
    end))
end
local SHEET = assetOf(SHEET_ID, SHEET_FILE)
local CELL = 64
local SHEET_MAP = {home = {0, 0}, eye = {1, 0}, target = {2, 0}, sliders = {3, 0},
    gear = {0, 1}, xmark = {1, 1}, down = {2, 1}, user = {3, 1}, blade = {0, 2}}
local function mkIcon(parent, name, color, px)
    local box = new("Frame", {Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1}, parent)
    if px and px ~= 16 then new("UIScale", {Scale = px / 16}, box) end
    local cell = SHEET and SHEET_MAP[name]
    if cell then
        local im = new("ImageLabel", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = SHEET,
            ImageRectSize = Vector2.new(CELL, CELL), ImageRectOffset = Vector2.new(cell[1] * CELL, cell[2] * CELL),
            ImageColor3 = color, ScaleType = Enum.ScaleType.Stretch}, box)
        local icon = {box = box}
        function icon:Set(c) im.ImageColor3 = c end
        function icon:Tween(c, t) tw(im, t or 0.18, {ImageColor3 = c}) end
        return icon
    end
    local parts = {}
    local function shape(cx, cy, w, h, rot, circle, ring)
        local f = new("Frame", {Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(cx, cy),
            AnchorPoint = Vector2.new(0.5, 0.5), Rotation = rot or 0, BackgroundColor3 = color, BorderSizePixel = 0}, box)
        if circle then new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, f) end
        if ring then
            f.BackgroundTransparency = 1
            local s = new("UIStroke", {Color = color, Thickness = ring, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, f)
            parts[#parts + 1] = {s = s}
        else
            parts[#parts + 1] = {f = f}
        end
    end
    if name == "home" then
        shape(8, 6, 9, 9, 45)
        shape(8, 12.5, 10, 7)
    elseif name == "eye" then
        shape(8, 8, 13, 7, 0, true, 1.5)
        shape(8, 8, 4, 4, 0, true)
    elseif name == "target" then
        shape(8, 8, 11, 11, 0, true, 1.5)
        shape(8, 8, 4, 4, 0, true)
    elseif name == "sliders" then
        shape(8, 3.5, 14, 1.6)
        shape(8, 8, 14, 1.6)
        shape(8, 12.5, 14, 1.6)
        shape(10.5, 3.5, 4.5, 4.5, 0, true)
        shape(5, 8, 4.5, 4.5, 0, true)
        shape(11, 12.5, 4.5, 4.5, 0, true)
    elseif name == "gear" then
        for k = 0, 7 do
            local a = math.rad(k * 45)
            shape(8 + math.cos(a) * 6, 8 + math.sin(a) * 6, 3, 3.2, k * 45)
        end
        shape(8, 8, 8, 8, 0, true, 2)
    elseif name == "xmark" then
        shape(8, 8, 14, 2, 45)
        shape(8, 8, 14, 2, -45)
    elseif name == "down" then
        shape(5.2, 7, 7.5, 2, 45)
        shape(10.8, 7, 7.5, 2, -45)
    elseif name == "user" then
        shape(8, 4.8, 5.5, 5.5, 0, true)
        shape(8, 12.2, 11, 5.5, 0, true)
    elseif name == "blade" then
        shape(10, 6, 2.2, 9, 45)
        shape(6.8, 9.2, 7, 2, 45)
        shape(4.6, 11.4, 2.2, 4, 45)
    end
    local icon = {box = box}
    function icon:Set(c)
        for _, p in ipairs(parts) do
            if p.s then p.s.Color = c else p.f.BackgroundColor3 = c end
        end
    end
    function icon:Tween(c, t)
        for _, p in ipairs(parts) do
            if p.s then tw(p.s, t or 0.18, {Color = c}) else tw(p.f, t or 0.18, {BackgroundColor3 = c}) end
        end
    end
    return icon
end
S.ui = {theme = "dark", accentOn = false, accent = Color3.fromRGB(255, 60, 60)}
local ACCENT_DEFAULT = S.ui.accent
function applyTheme(mode, skipTween)
    local nt = (mode == "light") and LIGHT_T or DARK_T
    curThemeMode = mode
    S.ui.theme = mode
    for _, k in ipairs(CANDKEYS) do T[k] = nt[k] end
    for _, k in ipairs(EXTRAKEYS) do T[k] = nt[k] end
    T.card = T.card1
    -- buang objek yang udah di-destroy (chip dashboard dibangun ulang terus)
    local live = {}
    for _, e in ipairs(themeReg) do if e[1].Parent then live[#live + 1] = e end end
    themeReg = live
    for _, e in ipairs(themeReg) do
        local o, k, tk = e[1], e[2], e[3]
        if skipTween then pcall(function() o[k] = nt[tk] end) else pcall(function() tw(o, 0.22, {[k] = nt[tk]}) end) end
    end
    -- gradient: TweenService ga bisa nge-tween ColorSequence (dulu gagal diam-diam di pcall), jadi di-lerp manual
    local gl = {}
    for _, e in ipairs(gradReg) do if e.g.Parent then gl[#gl + 1] = e end end
    gradReg = gl
    for _, e in ipairs(gradReg) do
        e.f0, e.f1 = e.cur0, e.cur1
        e.t0 = e.k0 and nt[e.k0] or e.c0
        e.t1 = e.k1 and nt[e.k1] or e.c1
    end
    local function setG(a)
        for _, e in ipairs(gradReg) do
            local c0, c1 = e.f0:Lerp(e.t0, a), e.f1:Lerp(e.t1, a)
            e.cur0, e.cur1 = c0, c1
            pcall(function() e.g.Color = ColorSequence.new(c0, c1) end)
        end
    end
    if gradDrv then
        pcall(function() gradDrv.conn:Disconnect() end)
        pcall(function() gradDrv.tween:Cancel() end)
        pcall(function() gradDrv.nv:Destroy() end)
        gradDrv = nil
    end
    if skipTween then
        setG(1)
    else
        local nv = Instance.new("NumberValue")
        local drv = {nv = nv}
        drv.conn = nv.Changed:Connect(setG)
        drv.tween = TS:Create(nv, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Value = 1})
        gradDrv = drv
        drv.tween.Completed:Connect(function(st)
            if st == Enum.PlaybackState.Completed then setG(1) end
            pcall(function() drv.conn:Disconnect() end)
            pcall(function() nv:Destroy() end)
            if gradDrv == drv then gradDrv = nil end
        end)
        drv.tween:Play()
    end
    for _, fn in ipairs(themeHooks) do pcall(fn) end
    for _, t in ipairs(tabList) do
        if t.subs then
            for _, sb in ipairs(t.subs) do
                tw(sb.btn, 0.18, {BackgroundColor3 = T.pill, TextColor3 = sb.sel and T.pillText or T.dim})
            end
        end
    end
    if selectTab and S.selTab then selectTab(S.selTab) end
end
Reg = {}
CFG_FILE = "jin_config.json"
loading, dirty = true, false
local cfgWarned = false
local function saveConfig()
    if not writefile then return end
    local data = {}
    for id, r in pairs(Reg) do
        local okG, v = pcall(r.get)
        if okG then data[id] = v
        elseif not cfgWarned then cfgWarned = true warn("[jin] config: gagal baca '" .. tostring(id) .. "' -> " .. tostring(v)) end
    end
    pcall(function() writefile(JH.dir("config") .. CFG_FILE, HttpService:JSONEncode(data)) end)
end
local function touch()
    if loading or dirty then return end
    dirty = true
    task.delay(1.5, function()
        dirty = false
        if running then saveConfig() end
    end)
end
function loadConfig()
    local p = findFile(CFG_FILE)
    if not (p and readfile) then return end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(p)) end)
    if ok and type(data) == "table" then
        for id, v in pairs(data) do
            if Reg[id] then pcall(Reg[id].set, v) end
        end
    end
end
do
gui = Instance.new("ScreenGui")
gui.Name = "JinScript"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 1000
attach(gui)
local ICON = loadLogo()
local cam = workspace.CurrentCamera
local vp = cam and cam.ViewportSize or Vector2.new(844, 390)
local SB_MIN, SB_MAX = 52, 176
local SB = SB_MIN
sideOpen = false
HEAD = 40
PADL, PADR = 14, 14
local SIZES = {Kecil = 0.7, Sedang = 0.85, Besar = 1.0, Jumbo = 1.15}
local RATIOS = {["4:3"] = {560, 420}, ["16:10"] = {640, 400}, ["16:9"] = {688, 387}, ["21:9"] = {770, 330}}
curSize, curRatio = "Sedang", "16:9"
local function layoutScale()
    local r = RATIOS[curRatio]
    local c = workspace.CurrentCamera
    local v = c and c.ViewportSize or Vector2.new(844, 390)
    return math.min(SIZES[curSize], (v.X * 0.96) / r[1], (v.Y * 0.94) / r[2])
end
local main = new("Frame", {
    Size = UDim2.fromOffset(RATIOS[curRatio][1], RATIOS[curRatio][2]), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 0),
    BackgroundColor3 = WHITE, BackgroundTransparency = GL.main, BorderSizePixel = 0, Visible = false, ClipsDescendants = true, Active = true}, gui)
round(main, 14)
grad(main, T.bg0, T.bg1, 35, "bg0", "bg1", 0, 0.1)
grad(outline(main, WHITE, 1), T.hair0, T.hair1, 45, "hair0", "hair1", 0.3, 0.8)
local uiScale = new("UIScale", {Scale = layoutScale()}, main)
isOpen = false
function setOpen(v)
    isOpen = v
    if v then
        main.Visible = true
        uiScale.Scale = layoutScale() * 0.9
        tw(uiScale, 0.28, {Scale = layoutScale()}, Enum.EasingStyle.Back)
    else
        tw(uiScale, 0.12, {Scale = layoutScale() * 0.94})
        task.delay(0.12, function() if not isOpen and main then main.Visible = false end end)
    end
end
function applyLayout()
    local r = RATIOS[curRatio]
    local info = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    TS:Create(main, info, {Size = UDim2.fromOffset(r[1], r[2])}):Play()
    TS:Create(uiScale, info, {Scale = isOpen and layoutScale() or layoutScale() * 0.94}):Play()
end
pcall(function()
    track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout))
end)
-- kilau kaca di atas panel (di bawah semua isi)
local sheen = new("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0}, main)
round(sheen, 14)
new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.9),
    NumberSequenceKeypoint.new(0.4, 0.97), NumberSequenceKeypoint.new(1, 1)})}, sheen)
sideLabels = {}
-- `side` = pembungkus (clip, lebar = SB). `sideBg` = kaca bulat yang 20px lebih lebar, jadi sudut kanannya ke-clip
-- (ga perlu tambalan sideCover lagi, yang bikin lapisan dobel kalau transparan).
local side = new("Frame", {Size = UDim2.new(0, SB, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true}, main)
local sideBg = new("Frame", {Size = UDim2.new(1, 20, 1, 0), BackgroundColor3 = WHITE, BackgroundTransparency = GL.side, BorderSizePixel = 0}, side)
round(sideBg, 14)
grad(sideBg, T.side0, T.side1, 90, "side0", "side1", 0, 0.08)
-- garis pemisah nempel di tepi kanan sidebar -> ikut melebar/nyempit otomatis (dulu posisinya ketinggalan di x=52)
local vdiv = new("Frame", {Size = UDim2.new(0, 1, 1, -28), Position = UDim2.new(1, -1, 0, 14), BackgroundColor3 = T.text,
    BackgroundTransparency = 0.86, BorderSizePixel = 0}, side)
new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
    NumberSequenceKeypoint.new(0.2, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1)})}, vdiv)
local dragZone = new("Frame", {Size = UDim2.new(1, 0, 0, HEAD), BackgroundTransparency = 1, Active = true}, side)
draggable(dragZone, main)
-- logo tetap di kiri atas (x tetap, ga geser ke tengah pas sidebar dibuka)
if ICON then
    new("ImageLabel", {Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(SB_MIN / 2, HEAD / 2),
        BackgroundTransparency = 1, Image = ICON, ScaleType = Enum.ScaleType.Fit}, side)
else
    local j = mkLabel(side, "J", 18, T.text, F_BOLD, CENTER)
    j.Size = UDim2.fromOffset(SB_MIN, HEAD)
end
content = new("Frame", {Size = UDim2.new(1, -SB - 1, 1, 0), Position = UDim2.new(0, SB + 1, 0, 0), BackgroundTransparency = 1}, main)
local sideScroll = new("ScrollingFrame", {Size = UDim2.new(1, 0, 1, -(HEAD + 2)), Position = UDim2.fromOffset(0, HEAD + 2),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageTransparency = 0.5,
    AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
    ElasticBehavior = Enum.ElasticBehavior.Always, ScrollingEnabled = true}, side)
new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder,
    HorizontalAlignment = Enum.HorizontalAlignment.Center}, sideScroll)
pad(sideScroll, 0, 2, 0, 8)
-- profil Roblox (foto + username)
local prof = new("Frame", {Size = UDim2.new(1, -12, 0, 34), BackgroundColor3 = T.btn, BackgroundTransparency = 0.4,
    BorderSizePixel = 0, LayoutOrder = 1}, sideScroll)
round(prof, 11)
outline(prof, T.stroke, 1)
local pAv = mkAvatar(prof, 26, lp.UserId, lp.DisplayName)
pAv.AnchorPoint = Vector2.new(0, 0.5)
pAv.Position = UDim2.new(0, 7, 0.5, 0)
local pName = mkLabel(prof, lp.DisplayName, 12, T.text, F_BOLD)
pName.Position = UDim2.fromOffset(40, 3); pName.Size = UDim2.new(1, -46, 0, 15)
pName.TextTruncate = Enum.TextTruncate.AtEnd; pName.TextTransparency = 1
local pUser = mkLabel(prof, "@" .. lp.Name, 10, T.dim, F_MED)
pUser.Position = UDim2.fromOffset(40, 17); pUser.Size = UDim2.new(1, -46, 0, 13)
pUser.TextTruncate = Enum.TextTruncate.AtEnd; pUser.TextTransparency = 1
sideLabels[#sideLabels + 1] = pName
sideLabels[#sideLabels + 1] = pUser
tabHolder = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2}, sideScroll)
new("UIListLayout", {Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder,
    HorizontalAlignment = Enum.HorizontalAlignment.Center}, tabHolder)
-- tombol panah collapse: nempel di garis pemisah, sejajar logo (kayak referensi)
local collapseBtn = new("TextButton", {Size = UDim2.fromOffset(20, 20), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0, SB, 0, HEAD / 2), BackgroundColor3 = T.btn, BorderSizePixel = 0, Text = "",
    AutoButtonColor = false}, main)
round(collapseBtn, 10)
outline(collapseBtn, T.stroke)
local collapseIc = mkIcon(collapseBtn, "down", T.dim, 10)
collapseIc.box.Position = UDim2.new(0.5, 0, 0.5, 0)
collapseIc.box.Rotation = -90
function setSidebar(open)
    sideOpen = open
    SB = open and SB_MAX or SB_MIN
    local info = Enum.EasingStyle.Quint
    tw(side, 0.3, {Size = UDim2.new(0, SB, 1, 0)}, info)
    tw(content, 0.3, {Size = UDim2.new(1, -SB - 1, 1, 0), Position = UDim2.new(0, SB + 1, 0, 0)}, info)
    tw(collapseBtn, 0.3, {Position = UDim2.new(0, SB, 0, HEAD / 2)}, info)
    collapseIc.box.Rotation = open and 90 or -90
    for _, e in ipairs(sideHeads) do styleHead(e, open) end
    for _, lb in ipairs(sideLabels) do tw(lb, open and 0.26 or 0.14, {TextTransparency = open and 0 or 1}) end
    for _, o in ipairs(tabList) do
        tw(o.ic.box, 0.3, {Position = open and UDim2.new(0, 14, 0.5, 0) or UDim2.new(0, 11, 0.5, 0)}, Enum.EasingStyle.Quint)
    end
end
track(collapseBtn.MouseButton1Click:Connect(function() setSidebar(not sideOpen) end))

local header = new("Frame", {Size = UDim2.new(1, 0, 0, HEAD), BackgroundTransparency = 1, Active = true}, content)
new("Frame", {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = T.stroke, BackgroundTransparency = 0.5, BorderSizePixel = 0}, header)
local hl = new("Frame", {Size = UDim2.new(1, -150, 1, -1), Position = UDim2.fromOffset(PADL, 0), BackgroundTransparency = 1}, header)
new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
    VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder}, hl)
local ttl = mkLabel(hl, "Jìn Script", 13, T.text, F_BOLD)
ttl.Size = UDim2.fromOffset(0, 20); ttl.AutomaticSize = Enum.AutomaticSize.X; ttl.LayoutOrder = 1
local chip = new("Frame", {Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X,
    BackgroundColor3 = T.sel, BorderSizePixel = 0, LayoutOrder = 2}, hl)
round(chip, 8)
pad(chip, 7, 0, 7, 0)
local ver = mkLabel(chip, "v1 Beta", 9, T.dim, F_BOLD, CENTER)
ver.Size = UDim2.fromOffset(0, 16); ver.AutomaticSize = Enum.AutomaticSize.X
local closeBtn = new("TextButton", {Size = UDim2.fromOffset(24, 24), AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -8, 0.5, -1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false}, header)
local closeIc = mkIcon(closeBtn, "xmark", T.dim, 12)
closeIc.box.Position = UDim2.new(0.5, 0, 0.5, 0)
track(closeBtn.MouseEnter:Connect(function() closeIc:Tween(T.text, 0.12) end))
track(closeBtn.MouseLeave:Connect(function() closeIc:Tween(T.dim, 0.15) end))
track(closeBtn.MouseButton1Click:Connect(function() setOpen(false) end))
draggable(header, main)
local SOCIAL = assetOf(SOCIAL_ID, SOCIAL_FILE)
local SOC_ORDER = {}
for _, nameKey in ipairs({"YouTube", "TikTok", "WhatsApp", "Discord"}) do
    if LINKS[nameKey] and LINKS[nameKey] ~= "" then SOC_ORDER[#SOC_ORDER + 1] = nameKey end
end
local SOC_RECT = {
    YouTube = {6, 0, 138, 108}, TikTok = {160, 0, 102, 108},
    WhatsApp = {272, 0, 102, 108}, Discord = {374, 0, 138, 108},
}
local SOC_TXT = {YouTube = "YT", TikTok = "TT", WhatsApp = "WA", Discord = "DC"}
local SOC_W, SOC_H, SOC_STEP = 26, 20, 31
local socRow = new("Frame", {Size = UDim2.fromOffset(#SOC_ORDER * SOC_STEP, 26), AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -38, 0.5, -1), BackgroundTransparency = 1}, header)
for idx, nameKey in ipairs(SOC_ORDER) do
    local hasLink = LINKS[nameKey] ~= nil and LINKS[nameKey] ~= ""
    local b
    if SOCIAL then
        local r = SOC_RECT[nameKey]
        b = new("ImageButton", {Size = UDim2.fromOffset(SOC_W, SOC_H), Position = UDim2.fromOffset((idx - 1) * SOC_STEP, 3),
            BackgroundTransparency = 1, Image = SOCIAL, ImageRectOffset = Vector2.new(r[1], r[2]),
            ImageRectSize = Vector2.new(r[3], r[4]), ScaleType = Enum.ScaleType.Fit,
            ImageColor3 = T.text, ImageTransparency = hasLink and 0.15 or 0.6, AutoButtonColor = false}, socRow)
        if hasLink then
            track(b.MouseEnter:Connect(function() tw(b, 0.1, {ImageTransparency = 0}) end))
            track(b.MouseLeave:Connect(function() tw(b, 0.12, {ImageTransparency = 0.15}) end))
        end
    else
        b = new("TextButton", {Size = UDim2.fromOffset(SOC_W, SOC_H), Position = UDim2.fromOffset((idx - 1) * SOC_STEP, 3),
            BackgroundTransparency = 1, Text = SOC_TXT[nameKey], TextSize = 13, Font = F_BOLD,
            TextColor3 = hasLink and T.text or T.dim, AutoButtonColor = false}, socRow)
    end
    track(b.MouseButton1Click:Connect(function()
        if not hasLink then notify(nameKey, "Link belum diisi di LINKS (atas script)") return end
        local fn = setclipboard or toclipboard
        if fn then pcall(fn, LINKS[nameKey]) notify(nameKey, "Link disalin ke clipboard")
        else notify(nameKey, LINKS[nameKey]) end
    end))
end
local fab
if ICON then
    fab = new("ImageButton", {Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 10, 0.5, -23),
        BackgroundTransparency = 1, Image = ICON, ScaleType = Enum.ScaleType.Fit, AutoButtonColor = false}, gui)
else
    fab = new("TextButton", {Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 10, 0.5, -23),
        BackgroundTransparency = 1, Text = "J", TextSize = 28, Font = F_BOLD, TextColor3 = WHITE,
        TextStrokeTransparency = 0.4, AutoButtonColor = false}, gui)
end
draggable(fab, fab, function() setOpen(not isOpen) end)
end
do
local notifs = {}
local function layoutNotifs()
    for i, n in ipairs(notifs) do
        tw(n, 0.3, {Position = UDim2.new(0.5, 0, 0, 16 + (i - 1) * 48)}, Enum.EasingStyle.Quint)
    end
end
notify = function(t, c)
    local f = new("Frame", {Size = UDim2.fromOffset(240, 42), AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, -56), BackgroundColor3 = T.card, BorderSizePixel = 0}, gui)
    round(f, 12)
    panel(f)
    outline(f, T.stroke, 1)
    local a = mkLabel(f, t, 12, T.text, F_BOLD)
    a.Position = UDim2.fromOffset(14, 5); a.Size = UDim2.new(1, -28, 0, 16)
    local b = mkLabel(f, c or "", 11, T.dim)
    b.Position = UDim2.fromOffset(14, 22); b.Size = UDim2.new(1, -28, 0, 14)
    b.TextTruncate = Enum.TextTruncate.AtEnd
    notifs[#notifs + 1] = f
    layoutNotifs()
    task.delay(2.3, function()
        local idx = table.find(notifs, f)
        if idx then table.remove(notifs, idx) end
        if f.Parent then tw(f, 0.25, {Position = UDim2.new(0.5, 0, 0, -56)}, Enum.EasingStyle.Quint, Enum.EasingDirection.In) end
        layoutNotifs()
        task.wait(0.3)
        pcall(function() f:Destroy() end)
    end)
end
end
local Tab, Card = {}, {}
Tab.__index = Tab
Card.__index = Card
tabList = {}
S.tabList = tabList
function selectTab(t)
    S.selTab = t
    local accentC = S.ui.accentOn and S.ui.accent or T.text
    for _, o in ipairs(tabList) do
        local sel = (o == t)
        o.sel = sel
        if sel and not o.page.Visible then
            o.page.Position = UDim2.fromOffset(0, HEAD + 10)
            o.page.Visible = true
            tw(o.page, 0.3, {Position = UDim2.fromOffset(0, HEAD)}, Enum.EasingStyle.Quint)
        elseif not sel then
            o.page.Visible = false
        end
        tw(o.btn, 0.18, {BackgroundTransparency = sel and 0.1 or 1})
        o.ic:Tween(sel and accentC or T.dim, 0.18)
        tw(o.bar, 0.24, {
            BackgroundColor3 = accentC,
            BackgroundTransparency = sel and 0 or 1,
            Size = sel and UDim2.fromOffset(3, 18) or UDim2.fromOffset(3, 6),
            Position = sel and UDim2.new(0, -6, 0.5, -9) or UDim2.new(0, -6, 0.5, -3),
        }, Enum.EasingStyle.Quint)
    end
end
local function addTab(name, iconKey, single)
    local btn = new("TextButton", {Size = UDim2.new(1, -12, 0, 27), BackgroundColor3 = T.sel, BackgroundTransparency = 1,
        Text = "", AutoButtonColor = false, LayoutOrder = nextNav(), ClipsDescendants = true}, tabHolder)
    round(btn, 11)
    local ic = mkIcon(btn, iconKey, T.dim, 18)
    ic.box.AnchorPoint = Vector2.new(0, 0.5)
    ic.box.Position = sideOpen and UDim2.new(0, 14, 0.5, 0) or UDim2.new(0, 11, 0.5, 0)
    local lb2 = mkLabel(btn, name, 12, T.dim, F_MED)
    lb2.Position = UDim2.new(0, 42, 0.5, -7)
    lb2.Size = UDim2.new(1, -50, 0, 14)
    lb2.TextTransparency = 1
    lb2.TextTruncate = Enum.TextTruncate.AtEnd
    sideLabels[#sideLabels + 1] = lb2
    local bar = new("Frame", {Size = UDim2.fromOffset(3, 6), Position = UDim2.new(0, -6, 0.5, -3),
        BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0}, btn)
    round(bar, 2)
    local page = new("Frame", {Size = UDim2.new(1, 0, 1, -HEAD), Position = UDim2.fromOffset(0, HEAD),
        BackgroundTransparency = 1, Visible = false}, content)
    local pIc = mkIcon(page, iconKey, T.text, 16)
    pIc.box.Position = UDim2.fromOffset(PADL + 8, 17)
    local pLb = mkLabel(page, name, 14, T.text, F_BOLD)
    pLb.Position = UDim2.fromOffset(PADL + 24, 2); pLb.Size = UDim2.new(1, -PADL - 24, 0, 30)
    local scroll = new("ScrollingFrame", {Size = UDim2.new(1, 0, 1, -34), Position = UDim2.fromOffset(0, 34),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = Color3.fromRGB(70, 70, 74),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new()}, page)
    pad(scroll, 0, 2, 0, 14)
    -- lebar & posisi eksplisit: kiri/kanan sama-sama PADL/PADR (dulu UIPadding kiri bikin kolom kanan kepotong)
    local cols = new("Frame", {Size = UDim2.new(1, -(PADL + PADR), 0, 0), Position = UDim2.fromOffset(PADL, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, scroll)
    local colList = {}
    if single then
        vlist(cols, 0)
        local c1 = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, cols)
        vlist(c1, 8)
        colList = {c1}
    else
        vlist(cols, 14, Enum.FillDirection.Horizontal)
        local c1 = new("Frame", {Size = UDim2.new(0.5, -7, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1}, cols)
        vlist(c1, 14)
        local c2 = new("Frame", {Size = UDim2.new(0.5, -7, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2}, cols)
        vlist(c2, 14)
        colList = {c1, c2}
    end
    local t = setmetatable({name = name, btn = btn, ic = ic, lb2 = lb2, bar = bar, page = page, scroll = scroll,
        cols = colList, nextCol = 1, load = {0, 0}}, Tab)
    tabList[#tabList + 1] = t
    track(btn.MouseButton1Click:Connect(function() selectTab(t) end))
    track(btn.MouseEnter:Connect(function() if not t.sel then tw(btn, 0.12, {BackgroundTransparency = 0.6}) end end))
    track(btn.MouseLeave:Connect(function() if not t.sel then tw(btn, 0.15, {BackgroundTransparency = 1}) end end))
    return t
end
local function sectionLabel(parent, text, order)
    local l = mkLabel(parent, string.upper(text), 10, T.dim, F_BOLD)
    l.Size = UDim2.new(1, 0, 0, 16)
    l.LayoutOrder = order or 1
    l.TextTruncate = Enum.TextTruncate.AtEnd
    new("UIPadding", {PaddingLeft = UDim.new(0, 4)}, l)
    return l
end
function Tab:Group(titleText, col)
    -- grup diarahin ke sub-tab lewat self.route[judul]; kolom dipilih otomatis (yang paling sepi), argumen `col` diabaikan
    local rt = self.route and (self.route[titleText] or self.route.default)
    if rt then return rt:Group(titleText, col) end
    self.load = self.load or {0, 0}
    if #self.cols == 1 then col = 1 else col = (self.load[1] <= self.load[2]) and 1 or 2 end
    self.load[col] = self.load[col] + 1.5
    local holder = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1}, self.cols[col])
    vlist(holder, 8)
    sectionLabel(holder, titleText, 1)
    local card = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = T.card, BorderSizePixel = 0, LayoutOrder = 2}, holder)
    round(card, 12)
    panel(card)
    outline(card).Transparency = 0.45
    pad(card, 16, 14, 16, 14)
    vlist(card, 12)
    return setmetatable({body = card, tab = self, order = 0, col = col, title = titleText}, Card)
end
function Tab:SelectSub(sub)
    for _, o in ipairs(self.subs) do
        local sel = (o == sub)
        o.sel = sel
        if sel and not o.frame.Visible then
            o.frame.Position = UDim2.fromOffset(PADL, 10)
            o.frame.Visible = true
            tw(o.frame, 0.28, {Position = UDim2.fromOffset(PADL, 0)}, Enum.EasingStyle.Quint)
        elseif not sel then
            o.frame.Visible = false
        end
        tw(o.btn, 0.18, {BackgroundTransparency = sel and 0 or 1, BackgroundColor3 = T.pill, TextColor3 = sel and T.pillText or T.dim})
    end
    self.scroll.CanvasPosition = Vector2.new(0, 0)
end
function Tab:Sub(name)
    if not self.subs then
        self.subs = {}
        self.cols[1].Parent.Visible = false
        self.strip = new("Frame", {Size = UDim2.new(1, -PADL, 0, 30), Position = UDim2.fromOffset(PADL, 36), BackgroundTransparency = 1}, self.page)
        vlist(self.strip, 8, Enum.FillDirection.Horizontal)
        self.scroll.Position = UDim2.fromOffset(0, 76)
        self.scroll.Size = UDim2.new(1, 0, 1, -76)
    end
    local frame = new("Frame", {Size = UDim2.new(1, -(PADL + PADR), 0, 0), Position = UDim2.fromOffset(PADL, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false}, self.scroll)
    vlist(frame, 14, Enum.FillDirection.Horizontal)
    local c1 = new("Frame", {Size = UDim2.new(0.5, -7, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1}, frame)
    vlist(c1, 14)
    local c2 = new("Frame", {Size = UDim2.new(0.5, -7, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2}, frame)
    vlist(c2, 14)
    local btn = new("TextButton", {Size = UDim2.fromOffset(#name * 7 + 30, 28), BackgroundColor3 = T.pill, BackgroundTransparency = 1,
        Text = name, TextSize = 12, Font = F_BOLD, TextColor3 = T.dim, AutoButtonColor = false, LayoutOrder = #self.subs + 1}, self.strip)
    round(btn, 14)
    local sub = setmetatable({name = name, parentTab = self, cols = {c1, c2}, nextCol = 1, load = {0, 0}, frame = frame, btn = btn, scroll = self.scroll}, Tab)
    self.subs[#self.subs + 1] = sub
    local owner = self
    track(btn.MouseButton1Click:Connect(function() owner:SelectSub(sub) end))
    track(btn.MouseEnter:Connect(function() if not sub.sel then tw(btn, 0.12, {BackgroundTransparency = 0.9}) end end))
    track(btn.MouseLeave:Connect(function() if not sub.sel then tw(btn, 0.15, {BackgroundTransparency = 1}) end end))
    if #self.subs == 1 then self:SelectSub(sub) end
    return sub
end
function Card:nextOrder()
    local t = self.tab
    if t and t.load and self.col then t.load[self.col] = t.load[self.col] + 1 end
    self.order = self.order + 2
    return self.order
end
function Card:Toggle(id, txt, default, cb, color)
    local o = self:nextOrder()
    local row = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = o}, self.body)
    indexFeature(self, txt, row)
    local lb = mkLabel(row, txt, 12, T.text)
    lb.Size = UDim2.new(1, color and -78 or -50, 1, 0)
    lb.TextTruncate = Enum.TextTruncate.AtEnd
    local state = default
    local sw = new("Frame", {Size = UDim2.fromOffset(38, 22), Position = UDim2.new(1, -38, 0.5, -11),
        BackgroundColor3 = WHITE, BorderSizePixel = 0}, row)
    round(sw, 11)
    local swg = grad(sw, T.acc0, T.acc1, 0, "acc0", "acc1")
    local knob = new("Frame", {Size = UDim2.fromOffset(16, 16),
        Position = state and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8),
        BackgroundColor3 = WHITE, BorderSizePixel = 0}, sw)
    round(knob, 8)
    local function paint()
        sw.BackgroundColor3 = state and WHITE or T.off
        swg.Enabled = state
        knob.BackgroundColor3 = state and T.knobOn or T.knobOff
    end
    paint()
    themeHooks[#themeHooks + 1] = paint
    local hit = new("TextButton", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 2}, row)
    local function set(v, silent)
        state = v and true or false
        swg.Enabled = state
        tw(sw, 0.22, {BackgroundColor3 = state and WHITE or T.off}, Enum.EasingStyle.Quint)
        tw(knob, 0.22, {
            Position = state and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8),
            BackgroundColor3 = state and T.knobOn or T.knobOff,
        }, Enum.EasingStyle.Quint)
        if not silent then cb(state) touch() end
    end
    track(hit.MouseButton1Click:Connect(function() set(not state) end))
    Reg[id] = {get = function() return state end, set = function(v) set(v) end}
    if color then
        local col = color.default
        local dot = new("TextButton", {Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -64, 0.5, -8),
            BackgroundColor3 = col, Text = "", ZIndex = 3, AutoButtonColor = false}, row)
        round(dot, 8)
        outline(dot, Color3.fromRGB(110, 110, 120))
        local pop = new("Frame", {Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = T.btn, Visible = false,
            BorderSizePixel = 0, LayoutOrder = o + 1}, self.body)
        round(pop, 8)
        local function setColor(c, silent)
            col = c
            dot.BackgroundColor3 = c
            if not silent then color.cb(c) touch() end
        end
        for i, pc in ipairs(PALETTE) do
            local s = new("TextButton", {Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(6 + (i - 1) * 22, 6),
                BackgroundColor3 = pc, Text = "", AutoButtonColor = false}, pop)
            round(s, 9)
            track(s.MouseButton1Click:Connect(function() setColor(pc) end))
        end
        local hue = new("Frame", {Size = UDim2.new(1, -12, 0, 14), Position = UDim2.fromOffset(6, 32),
            BackgroundColor3 = WHITE, BorderSizePixel = 0}, pop)
        round(hue, 7)
        new("UIGradient", {Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)), ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17, 1, 1)),
            ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)), ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5, 1, 1)),
            ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67, 1, 1)), ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
            ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1))})}, hue)
        local hueHit = new("TextButton", {Size = UDim2.new(1, 0, 0, 26), Position = UDim2.new(0, 0, 0.5, -13),
            BackgroundTransparency = 1, Text = "", ZIndex = 2}, hue)
        dragBar(hueHit, self.tab.scroll, function(x)
            local p = math.clamp((x - hue.AbsolutePosition.X) / hue.AbsoluteSize.X, 0, 1)
            setColor(Color3.fromHSV(p, 1, 1))
        end)
        track(dot.MouseButton1Click:Connect(function()
            pop.Visible = not pop.Visible
            if pop.Visible then fadeIn(pop, 0.18) end
        end))
        Reg[color.id] = {
            get = function()
                local c = col
                if typeof(c) ~= "Color3" then c = color.default end
                if typeof(c) ~= "Color3" then c = Color3.new(1, 1, 1) end
                return {math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)}
            end,
            set = function(v) if type(v) == "table" and #v == 3 then setColor(Color3.fromRGB(v[1], v[2], v[3])) end end,
        }
    end
end
function Card:Slider(id, txt, min, max, default, step, cb, suffix)
    local row = new("Frame", {Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, LayoutOrder = self:nextOrder()}, self.body)
    indexFeature(self, txt, row)
    local lb = mkLabel(row, txt, 12, T.text)
    lb.Size = UDim2.new(1, -64, 0, 16)
    lb.TextTruncate = Enum.TextTruncate.AtEnd
    local val = mkLabel(row, "", 12, T.dim, F_MED, RIGHT)
    val.Size = UDim2.fromOffset(60, 16); val.Position = UDim2.new(1, -60, 0, 0)
    local bar = new("Frame", {Size = UDim2.new(1, 0, 0, 4), Position = UDim2.fromOffset(0, 32), BackgroundColor3 = T.off, BorderSizePixel = 0}, row)
    round(bar, 2)
    local fill = new("Frame", {Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0}, bar)
    round(fill, 2)
    grad(fill, T.acc0, T.acc1, 0, "acc0", "acc1")
    local knob = new("Frame", {Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = WHITE, BorderSizePixel = 0}, bar)
    new("UICorner", {CornerRadius = UDim.new(0.5, 0)}, knob)
    themeHooks[#themeHooks + 1] = function() knob.BackgroundColor3 = T.knob end
    local hit = new("TextButton", {Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 18), BackgroundTransparency = 1, Text = "", ZIndex = 2}, row)
    local value = default
    local function render(instant)
        local p = (value - min) / (max - min)
        if instant then
            fill.Size = UDim2.new(p, 0, 1, 0)
            knob.Position = UDim2.new(p, 0, 0.5, 0)
        else
            tw(fill, 0.09, {Size = UDim2.new(p, 0, 1, 0)})
            tw(knob, 0.09, {Position = UDim2.new(p, 0, 0.5, 0)})
        end
        val.Text = tostring(value) .. (suffix or "")
    end
    local function set(v, silent)
        v = math.clamp(min + math.floor((v - min) / step + 0.5) * step, min, max)
        if v == value and not silent then return end
        value = v
        render()
        if not silent then cb(v) touch() end
    end
    render(true)
    dragBar(hit, self.tab.scroll, function(x)
        local p = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        set(min + p * (max - min))
    end)
    track(hit.MouseEnter:Connect(function() tw(knob, 0.12, {Size = UDim2.fromOffset(18, 18)}, Enum.EasingStyle.Quint) end))
    track(hit.MouseLeave:Connect(function() tw(knob, 0.16, {Size = UDim2.fromOffset(14, 14)}, Enum.EasingStyle.Quint) end))
    Reg[id] = {get = function() return value end, set = function(v) if type(v) == "number" then set(v) end end}
end
function Card:Dropdown(id, txt, values, default, cb)
    local o = self:nextOrder()
    local row = new("TextButton", {Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.btn, Text = "",
        AutoButtonColor = false, LayoutOrder = o}, self.body)
    round(row, 9)
    indexFeature(self, txt, row)
    hover(row, T.btn, T.off)
    local lb = mkLabel(row, txt, 12, T.dim)
    lb.Position = UDim2.fromOffset(10, 0); lb.Size = UDim2.new(0.4, -10, 1, 0)
    local cur = mkLabel(row, default, 12, T.text, F_BOLD, RIGHT)
    cur.Size = UDim2.new(0.6, -28, 1, 0); cur.Position = UDim2.new(0.4, 0, 0, 0)
    cur.TextTruncate = Enum.TextTruncate.AtEnd
    lb.TextTruncate = Enum.TextTruncate.AtEnd
    local arrow = mkIcon(row, "down", T.dim, 9)
    arrow.box.Position = UDim2.new(1, -14, 0.5, 0)
    local lst = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = T.btn,
        Visible = false, BorderSizePixel = 0, LayoutOrder = o + 1}, self.body)
    round(lst, 9)
    pad(lst, 4, 4, 4, 4)
    vlist(lst, 2)
    local value = default
    local function set(v, silent)
        value = v
        cur.Text = v
        lst.Visible = false
        tw(arrow.box, 0.15, {Rotation = 0})
        if not silent then cb(v) touch() end
    end
    for _, v in ipairs(values) do
        local b = new("TextButton", {Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = v, TextColor3 = T.text,
            Font = F_MED, TextSize = 12, AutoButtonColor = false}, lst)
        round(b, 7)
        track(b.MouseEnter:Connect(function() tw(b, 0.1, {BackgroundTransparency = 0.88, BackgroundColor3 = T.text}) end))
        track(b.MouseLeave:Connect(function() tw(b, 0.12, {BackgroundTransparency = 1}) end))
        track(b.MouseButton1Click:Connect(function() set(v) end))
    end
    track(row.MouseButton1Click:Connect(function()
        lst.Visible = not lst.Visible
        tw(arrow.box, 0.2, {Rotation = lst.Visible and 180 or 0}, Enum.EasingStyle.Quint)
        if lst.Visible then fadeIn(lst, 0.2) end
    end))
    Reg[id] = {get = function() return value end, set = function(v) if table.find(values, v) then set(v) end end}
end
function Card:Button(txt, cb)
    local b = new("TextButton", {Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = T.btn, Text = txt, TextColor3 = T.text,
        Font = F_MED, TextSize = 12, AutoButtonColor = false, LayoutOrder = self:nextOrder()}, self.body)
    round(b, 9)
    outline(b, T.stroke, 1)
    indexFeature(self, txt, b)
    b.TextScaled = true -- teks ngecilin sendiri biar muat di layar sempit (4:3)
    new("UITextSizeConstraint", {MaxTextSize = 12, MinTextSize = 8}, b)
    pad(b, 8, 0, 8, 0)
    hover(b, T.btn, T.hov)
    track(b.MouseButton1Down:Connect(function() tw(b, 0.08, {BackgroundColor3 = T.off}) end))
    track(b.MouseButton1Up:Connect(function() tw(b, 0.14, {BackgroundColor3 = T.hov}) end))
    track(b.MouseButton1Click:Connect(function() cb() end))
end
function Card:Label(txt)
    local l = mkLabel(self.body, txt, 11, T.dim)
    l.Size = UDim2.new(1, 0, 0, 0)
    l.AutomaticSize = Enum.AutomaticSize.Y
    l.TextWrapped = true
    l.TextYAlignment = Enum.TextYAlignment.Top
    l.LayoutOrder = self:nextOrder()
    return l
end
local function sideHeader(text, first)
    local h = new("Frame", {Size = UDim2.new(1, -12, 0, first and 14 or 17), BackgroundTransparency = 1, LayoutOrder = nextNav()}, tabHolder)
    if not first then
        new("Frame", {Size = UDim2.new(1, -4, 0, 1), Position = UDim2.fromOffset(2, 1), BackgroundColor3 = T.stroke,
            BackgroundTransparency = 0.4, BorderSizePixel = 0}, h)
    end
    local l = mkLabel(h, string.upper(text), 9, T.dim, F_BOLD, LEFT)
    l.Size = UDim2.new(1, -8, 0, 12)
    l.Position = UDim2.fromOffset(8, first and 1 or 4)
    local e = {h = h, l = l, first = first}
    sideHeads[#sideHeads + 1] = e
    styleHead(e, sideOpen)
    return h
end
sideHeader("Menu", true)
tHome = addTab("Dashboard", "home", true)
local tSurv = addTab("Survivor", "user")
tKill = addTab("Killer", "blade")
sideHeader("Tools")
local tESP = addTab("ESP", "eye")
tMisc = addTab("Misc", "sliders")
sideHeader("General")
tSet = addTab("Settings", "gear")
do
    -- Survivor: umum dulu, sisanya dipecah per item/karakter biar ga numpuk
    -- (pake tabel, bukan local satu-satu: batas 200 local per chunk)
    local sv = {}
    for _, n in ipairs({"Auto", "Gerak", "Dagger", "Twist of Fate", "Riot Shield"}) do sv[n] = tSurv:Sub(n) end
    tSurv.route = {
        ["Auto skill check"] = sv.Auto, ["Auto Play (survivor)"] = sv.Auto,
        ["Movement"] = sv.Gerak,
        ["Auto parry (Dagger)"] = sv.Dagger, ["Auto parry - lanjutan"] = sv.Dagger,
        ["Silent aim (Twist of Fate)"] = sv["Twist of Fate"], ["Silent aim: tracer"] = sv["Twist of Fate"], ["Silent aim: crosshair instan"] = sv["Twist of Fate"],
        ["Riot Shield"] = sv["Riot Shield"], default = sv.Auto,
    }
    -- Killer: tab sendiri per killer (Hidden, Stalker, Veil), fitur lintas killer di "Umum"
    local kl = {}
    for _, n in ipairs({"Umum", "Hidden", "Stalker", "Veil"}) do kl[n] = tKill:Sub(n) end
    tKill.route = {
        ["Semua Killer"] = kl.Umum, ["Aimlock basic attack"] = kl.Umum, ["Prediksi killer berikutnya"] = kl.Umum,
        ["Hidden lock (skill 1)"] = kl.Hidden, ["Hidden combo (loncat + dash)"] = kl.Hidden,
        ["Stalker"] = kl.Stalker,
        ["Silent Veil (tombak)"] = kl.Veil, ["Veil lock"] = kl.Veil,
        default = kl.Umum,
    }
    local mV, mP, mF = tMisc:Sub("View"), tMisc:Sub("Performa"), tMisc:Sub("Fun")
    tMisc.route = {
        ["View"] = mV, ["Fullbright"] = mV, ["Crosshair custom"] = mV, ["Spectator"] = mV,
        ["Anti lag: efek"] = mP, ["Anti lag: map"] = mP,
        ["Fun menu"] = mF, ["Speed boost"] = mF,
        default = mV,
    }
end
do
local homeCol = tHome.cols[1]
local selectedUid = lp.UserId
curFps = 0
local chipSig = ""
local avatarTag = {}
local wel = new("Frame", {Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = T.card, BorderSizePixel = 0, LayoutOrder = 1}, homeCol)
round(wel, 12)
panel(wel)
outline(wel)
local wTitle = mkLabel(wel, ("Welcome back, %s!"):format(lp.DisplayName), 15, T.text, F_BOLD)
wTitle.Position = UDim2.fromOffset(12, 12); wTitle.Size = UDim2.new(1, -78, 0, 18)
wTitle.TextTruncate = Enum.TextTruncate.AtEnd
local wSub = mkLabel(wel, "", 11, T.dim)
wSub.Position = UDim2.fromOffset(12, 34); wSub.Size = UDim2.new(1, -78, 0, 16)
wSub.TextTruncate = Enum.TextTruncate.AtEnd
local ring = new("Frame", {Size = UDim2.fromOffset(44, 44), AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -12, 0.5, 0), BackgroundTransparency = 1}, wel)
round(ring, 22)
outline(ring, T.text, 1.5)
local wAvF = mkAvatar(ring, 36, lp.UserId, lp.DisplayName)
wAvF.Position = UDim2.fromOffset(4, 4)
sectionLabel(homeCol, "Player statistics", 2)
local chipScroll = new("ScrollingFrame", {Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X,
    ScrollingDirection = Enum.ScrollingDirection.X, LayoutOrder = 3}, homeCol)
vlist(chipScroll, 6, Enum.FillDirection.Horizontal)
local det = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = T.card,
    BorderSizePixel = 0, LayoutOrder = 4}, homeCol)
round(det, 12)
panel(det)
outline(det)
pad(det, 12, 10, 12, 12)
vlist(det, 8)
local dh = new("Frame", {Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, LayoutOrder = 1}, det)
local dAvF, dAva = mkAvatar(dh, 22, lp.UserId, lp.DisplayName)
dAvF.Position = UDim2.fromOffset(0, 1)
local dName = mkLabel(dh, "", 12, T.text, F_BOLD)
dName.Position = UDim2.fromOffset(30, 0); dName.Size = UDim2.new(1, -30, 1, 0)
dName.TextTruncate = Enum.TextTruncate.AtEnd
new("Frame", {Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = T.stroke, BorderSizePixel = 0, LayoutOrder = 2}, det)
local function statGrid(parent, order, rows)
    local g = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        LayoutOrder = order}, parent)
    new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder}, g)
    local out = {}
    for ci = 1, 2 do
        local c = new("Frame", {Size = UDim2.new(0.5, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1, LayoutOrder = ci}, g)
        vlist(c, 5)
        out[ci] = {}
        for r = 1, rows do
            local l = new("TextLabel", {Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "", TextSize = 12,
                Font = F_MED, TextColor3 = T.text, TextXAlignment = LEFT, RichText = true, LayoutOrder = r}, c)
            l.TextTruncate = Enum.TextTruncate.AtEnd
            out[ci][r] = l
        end
    end
    return out
end
local function setStat(l, name, value, color)
    l.Text = ('<font color="#%s">%s:</font> <font color="#%s"><b>%s</b></font>'):format(
        T.dim:ToHex(), esc(name), (color or T.text):ToHex(), esc(value))
end
local dGrid = statGrid(det, 3, 6)
local STAT_ORDER = {"Level", "EXP", "Screws", "Gears", "KillerChance", "Ornaments", "PassExp", "PassClaimed"}
local function fmt(v)
    if type(v) ~= "number" then return tostring(v) end
    local s = ("%.0f"):format(math.floor(math.abs(v))):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    return v < 0 and ("-" .. s) or s
end
local function collectStats(plr)
    local list, seen = {}, {}
    local function add(n, v)
        if #list >= 6 or seen[n] then return end
        seen[n] = true
        list[#list + 1] = {n, fmt(v)}
    end
    for _, k in ipairs(STAT_ORDER) do
        local v = plr:GetAttribute(k)
        if v ~= nil then add(k, v) end
    end
    local ls = plr:FindFirstChild("leaderstats")
    if ls then
        for _, v in ipairs(ls:GetChildren()) do
            if v:IsA("ValueBase") then add(v.Name, v.Value) end
        end
    end
    return list
end
sectionLabel(homeCol, "Round info", 5)
local rc = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = T.card,
    BorderSizePixel = 0, LayoutOrder = 6}, homeCol)
round(rc, 12)
panel(rc)
outline(rc)
pad(rc, 12, 10, 12, 10)
local rGrid = statGrid(rc, 1, 3)
local function cnt(k) local n = 0 for _ in pairs(found[k]) do n = n + 1 end return n end
local function rebuildChips(list)
    for _, c in ipairs(chipScroll:GetChildren()) do
        if c:IsA("GuiButton") then c:Destroy() end
    end
    for i, plr in ipairs(list) do
        local b = new("TextButton", {Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = T.sel, BackgroundTransparency = (plr.UserId == selectedUid) and 0 or 1,
            Text = "", AutoButtonColor = false, LayoutOrder = i}, chipScroll)
        round(b, 14)
        pad(b, 5, 0, 10, 0)
        new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
            VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder}, b)
        local av = mkAvatar(b, 20, plr.UserId, plr.DisplayName)
        av.LayoutOrder = 1
        local nl = new("TextLabel", {Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1,
            Text = plr.DisplayName, TextSize = 11, Font = F_MED, TextColor3 = T.text, LayoutOrder = 2}, b)
        track(b.MouseButton1Click:Connect(function()
            selectedUid = plr.UserId
            chipSig = ""
            pcall(function() getgenv().JinHub.Refresh() end)
        end))
    end
end
function refreshDash()
    local players = Players:GetPlayers()
    table.sort(players, function(a, b)
        if a == b then return false end
        if a == lp then return true end
        if b == lp then return false end
        return a.Name:lower() < b.Name:lower()
    end)
    local ping = 0
    pcall(function() ping = math.floor(lp:GetNetworkPing() * 1000 + 0.5) end)
    wSub.Text = ("Executor: %s | Players: %d | FPS: %d | Ping: %dms"):format(EXEC, #players, curFps, ping)
    local ids = {}
    for _, p in ipairs(players) do ids[#ids + 1] = p.UserId end
    local sig = table.concat(ids, ",") .. "|" .. selectedUid
    if sig ~= chipSig then
        chipSig = sig
        rebuildChips(players)
    end
    local plr = Players:GetPlayerByUserId(selectedUid)
    if not plr then selectedUid = lp.UserId; plr = lp end
    if avatarTag.uid ~= plr.UserId then
        avatarTag.uid = plr.UserId
        setAvatar(dAva, plr.UserId)
        local ch = dAvF:FindFirstChildOfClass("TextLabel")
        if ch then ch.Text = string.upper(string.sub(plr.DisplayName, 1, 1)) end
    end
    dName.Text = ("%s (@%s)"):format(plr.DisplayName, plr.Name)
    local char = plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local lhrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
    local role = roleOf(plr)
    local sKey = role
    if role == "survivor" and hum and hrp and hum.Health > 0 then
        sKey = survivorState(plr, char, hum, hrp, getKillers())
    end
    local lines = {
        {"Role", CAT[role].label, S.cat[role].color},
        {"Status", CAT[sKey].label, S.cat[sKey].color},
        {"Health", hum and ("%d/%d"):format(math.floor(hum.Health), math.floor(hum.MaxHealth)) or "-"},
        {"Distance", (plr ~= lp and hrp and lhrp) and ("%dm"):format(math.floor((hrp.Position - lhrp.Position).Magnitude)) or "-"},
        {"Team", plr.Team and plr.Team.Name or "-"},
        {"Account age", ("%d days"):format(plr.AccountAge)},
    }
    for _, e in ipairs(collectStats(plr)) do lines[#lines + 1] = e end
    for i = 1, 12 do
        local l = dGrid[(i % 2 == 1) and 1 or 2][math.floor((i + 1) / 2)]
        local e = lines[i]
        if e then
            setStat(l, e[1], e[2], e[3])
            l.Visible = true
        else
            l.Text = ""
            l.Visible = false
        end
    end
    local surv, killer = 0, "-"
    for _, p in ipairs(players) do
        if roleOf(p) == "killer" then killer = p.DisplayName elseif not isSpectator(p) then surv = surv + 1 end
    end
    setStat(rGrid[1][1], "Survivors", tostring(surv))
    setStat(rGrid[1][2], "Generators", tostring(cnt("generator")))
    setStat(rGrid[1][3], "Pallets", tostring(cnt("pallet")))
    setStat(rGrid[2][1], "Killer", killer)
    setStat(rGrid[2][2], "Hooks", tostring(cnt("hook")))
    setStat(rGrid[2][3], "Windows", tostring(cnt("window")))
end
end
do
    local sP, sW = tESP:Sub("Player"), tESP:Sub("World")
    local sD = tESP:Sub("Tampilan")
    local cPlayers, cObj = sP:Group("Players", 1), sW:Group("Objek", 1)
    cObj:Toggle("ESP_ObjOn", "ESP objek lain", false, function(v) S.objOn = v end)
    for _, c in ipairs(CATS) do
        local key = c.key
        local target = c.player and cPlayers or cObj
        target:Toggle("T_" .. key, c.label, c.on,
            function(v) S.cat[key].on = v end,
            key ~= "chased" and {id = "C_" .. key, default = S.cat[key].color, cb = function(col) S.cat[key].color = col end} or nil)
    end
    local cChase = sP:Group("Chase (dikejar killer)", 1)
    cChase:Slider("ESP_ChaseDist", "Jarak chase (0 = off)", 0, 120, 40, 5, function(v) S.chaseDist = v end, "m")
    local cRange = sW:Group("Jarak", 2)
    cRange:Slider("ESP_MaxDist", "Jarak max objek (0 = bebas)", 0, 3000, 600, 50, function(v) S.maxDist = v end, "m")
    S.box.g = sD:Group("Gaya ESP", 7)
    S.box.g:Dropdown("ESP_Style", "Gaya ESP (player)", S.box.styles, "Highlight", function(v) S.box.style = v end)
    S.box.g:Slider("ESP_BoxThick", "Tebal garis corner", 1, 4, 2, 1, function(v) S.box.thick = v end)
    S.box.g:Slider("ESP_BoxScale", "Skala box corner", 0.6, 1.6, 1, 0.05, function(v) S.box.scale = v end)
    S.box.g:Button("Muat ulang ikon item", function() S.box.icons, S.box.dl, S.box.manifest = {}, {}, nil notify("Ikon item dimuat ulang") end)
    S.box.g:Button("Dump atribut player + item (debug)", function() S.box.dump() end)
    S.box.g:Label("Dua gaya: Highlight (siluet) atau Corner + Item (corner box, nama di atas, ikon item + jarak di bawah). Ikon diunduh otomatis dari GitHub (atau taruh manual: jin_hub/jin_icon/item_<nama>.png). Cuma buat player; objek masih Highlight.")
    local cLbl = sD:Group("Label", 1)
    cLbl:Toggle("ESP_Names", "Nama", true, function(v) S.names = v end)
    cLbl:Toggle("ESP_Dist", "Jarak ke player", true, function(v) S.dist = v end)
    cLbl:Toggle("ESP_ObjDist", "Jarak ke objek", false, function(v) S.objDist = v end)
    cLbl:Slider("ESP_TextSize", "Ukuran teks", 10, 24, 13, 1, function(v) S.textSize = v end)
    cLbl:Slider("ESP_TextDist", "Jarak teks player", 0, 1000, 0, 50, function(v) S.textDist = v end, "m")
    cLbl:Toggle("ESP_Outline", "Outline teks", true, function(v) S.outline = v if S.espRestyle then S.espRestyle() end end)
    local cPerf = sD:Group("Performa ESP", 2)
    cPerf:Slider("ESP_Rate", "Refresh ESP", 100, 1000, 250, 50, function(v) S.espMs = v end, "ms")
    cPerf:Slider("ESP_HLMax", "Maks highlight objek", 0, 27, 8, 1, function(v) S.hlMax = v end)
    local cCone = sP:Group("Area liat killer (tanah)", 2)
    cCone:Toggle("Cone_On", "Aktif", true, function(v) S.cone.on = v end)
    cCone:Slider("Cone_Angle", "Sudut area killer", 20, 120, 60, 5, function(v) S.cone.angle = v end)
    cCone:Toggle("Cone_Line", "Garis arah kamera", true, function(v) S.cone.line = v end,
        {id = "Cone_LineCol", default = S.cone.lineColor, cb = function(c) S.cone.lineColor = c end})
    cCone:Toggle("Cone_Body", "Garis arah badan", false, function(v) S.cone.body = v end,
        {id = "Cone_BodyCol", default = S.cone.bodyColor, cb = function(c) S.cone.bodyColor = c end})
    cCone:Slider("Cone_LineLen", "Panjang garis", 5, 40, 15, 5, function(v) S.cone.lineLen = v end, "m")
    cCone:Slider("Cone_Range", "Jarak area killer", 10, 80, 35, 5, function(v) S.cone.range = v end, "m")
    -- Radar Rat (Jacket mask Rat): cakram tipis di tanah sekitar killer. Merah 40 stud = aura survivor kebuka 4 dtk; kuning 80 stud = killer dapat speed boost 8.6% kalau ga ada survivor di dalamnya.
    -- Mask Jacket (kata user): Richard, Tony, Brandon, Jake, Ritcher, Graham, Alex. Rat = Richter/Ritcher (belum terverifikasi di atribut Mask, cuma Richard & Tony yang pernah ke-scan), dicocokin ke "rat"/"richter"/"ritcher"; label di bawah nampilin nama mask killer sekarang buat ngecek.
    local R = {on = false, warn = true, any = false, t = 0, inside = false, mask = "-"}
    local cRat = sP:Group("Radar Rat (Jacket)", 2)
    cRat:Toggle("RAT_On", "Radar Rat (40/80 stud)", false, function(v) R.on = v end)
    cRat:Toggle("RAT_Warn", "Notif masuk 40 stud", true, function(v) R.warn = v end)
    cRat:Toggle("RAT_Any", "Semua mask Jacket (beta)", false, function(v) R.any = v end)
    local ratLbl = cRat:Label("Mask killer: -")
    local ratFolder = Instance.new("Folder")
    ratFolder.Name = tostring(math.random(1000000, 9999999))
    S.ratFolder = ratFolder
    local function ratDisc(r, col, tr)
        local d = Instance.new("Part")
        d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
        d.Shape = Enum.PartType.Cylinder
        d.Material = Enum.Material.Neon
        d.Color, d.Transparency = col, tr
        d.Size = Vector3.new(0.12, r * 2, r * 2)
        d.Parent = ratFolder
        return d
    end
    local ratA = ratDisc(40, Color3.fromRGB(255, 50, 50), 0.86)
    local ratB = ratDisc(80, Color3.fromRGB(255, 220, 0), 0.93)
    track(RS.Heartbeat:Connect(function()
        local now = os.clock()
        if now - R.t < 0.1 then return end
        R.t = now
        local best
        if R.on and not S.lobby then
            for _, k in ipairs(getKillers()) do
                local c = k.char
                local mk = c and c:GetAttribute("MorphedKiller")
                if type(mk) == "string" and mk:lower():find("mask", 1, true) and k.hrp and k.hrp.Parent then
                    local m = c:GetAttribute("Mask")
                    local ml = type(m) == "string" and m:lower() or ""
                    if ml ~= "" and R.mask ~= m then
                        R.mask = m
                        pcall(function() ratLbl.Text = "Mask killer: " .. m end)
                    end
                    if R.any or ml:find("rat", 1, true) or ml:find("richter", 1, true) or ml:find("ritcher", 1, true) then best = k break end
                end
            end
        end
        if not best then
            R.inside = false
            if ratFolder.Parent then ratFolder.Parent = nil end
            return
        end
        local pos = best.hrp.Position - Vector3.new(0, 3, 0)
        local cf = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
        ratA.CFrame, ratB.CFrame = cf, cf
        if ratFolder.Parent ~= workspace then ratFolder.Parent = workspace end
        local ch = lp.Character
        local me = ch and ch:FindFirstChild("HumanoidRootPart")
        if R.warn and me and best.char ~= ch then
            local inside = (me.Position - best.hrp.Position).Magnitude <= 40
            if inside and not R.inside then notify("Rat", "kamu kena aura (dalam 40 stud)") end
            R.inside = inside
        end
    end))
end
local cSC = tSurv:Group("Auto skill check", 1)
cSC:Toggle("SC_Enabled", "Aktif (F6)", true, function(v) S.sc.enabled = v end)
cSC:Dropdown("SC_Mode", "Mode", {"Perfect", "Great", "Random"}, "Perfect", function(v) S.sc.mode = (v == "Instant") and "Perfect" or v end) -- "Instant" dibuang (game: jarum lompat = generator meledak); config lama dipetakan ke Perfect
do local function parryInit()
    S.parry = {on = false, aggr = false, dist = 14, last = 0, busy = false, method = 2, hitOnly = false, circle = false, color = Color3.fromRGB(170, 0, 255), detect = false, learn = true, pre = false, hitDot = 0.55, block = 0, cdLo = 0, nl = 0, face = false, human = true, earlyK = 0.043}
    local PARRY_DEBUG = false
    local PARRY_LOG = false -- nyala biar kejadian meleset/salah tembak kecatet ke jin_parry_log.txt buat didiagnosis
    local ATTACK_ANIMS = {}
    for _, id in ipairs({
        "135002183282873", "121216847022485",
        "81963230963908", "84926129581106",
        "117042998468241", "133963973694098", "105374834496520", "111920872708571", "101636125032002",
        "129626174716003", "113691709436161", "130593238885843",
        "83333467665074",
        "98163597193511",
        "122812055447896",
        "132817836308238", "129784271201071", "82666958311998",
        "78432063483146", "118907603246885", "80411309607666",
        "139369275981139", "110355011987939",
        "138720291317243", "115244153053858",
        "74968262036854", "113255068724446",
        "106871536134254",
    }) do ATTACK_ANIMS[id] = true end
    -- ID tambahan dari hanxhub (hasil decode _AA). Sudah disaring: ID di NOT_SWING, ID spear, dan ID lama yang pendek (2874840706, 72042024) tidak ikut.
    for _, id in ipairs({
        "71008020992570", "72742711718023", "72908958549833", "73923929500477",
        "76385865186777", "76503974441748", "77081789642514", "78935059863801",
        "79935565590141", "79965656177566", "83873880822918", "84525330720658",
        "85030641905220", "89185525343404", "92125118598365", "92362656727126",
        "92554564590253", "96839438835309", "99472251587670", "102055678391920",
        "104689417033027", "109402730355822", "112166042383605", "112633191985365",
        "112840768179724", "117207742458428", "119752564209631", "121571390309073",
        "123047897844134", "123812278891591", "124706657239027", "124735239320776",
        "125224839697689", "126081405469607", "126497551689502", "126527634689050",
        "126626340093785", "126751859125353", "128241974219045", "130012819736632",
        "130585295123651", "133002120549396", "133881825716964", "134838390519433",
        "135403091566760", "135727476735024", "136365031119137", "137504605181913",
        "137688077908355", "137795837089724", "137846825408335", "138045669415653",
        "117187218825161", "105221485497534", "86868198964957", "134758728973154",
        "132636403911470", "125350153877085", "110850539331763",
        "75618342544502", "93902163029544", "79310600168078", "104540716539347",
        "73681849513551", "100014992013740",
    }) do ATTACK_ANIMS[id] = true end
    local EARLY_ANIMS = {["125430111937587"] = 0.048, ["127417297154354"] = 0.036}
    -- Killer Matchup: delay bawaan (detik) + BonusDist (stud) per killer. Killer ga dikenal -> "killer" (umum).
    local KDELAY = {killer = 0.04, butcher = 0.04, abysswalker = 0.12, hidden = 0, masked = 0.05, stalker = 0, veil = 0.04, slasher = 0.05, cure = 0.03}
    local KBONUS = {killer = 1, butcher = 1, abysswalker = 3.6, veil = 3.5, hidden = 2.2, cure = 2, stalker = 2.0, masked = 1.5, slasher = 1.2} -- Thanksgiving patch: veil lunge 23->25, abyss severance 38.5->40, stalker grab 27->30 (bonus diskala sebanding)
    local KPAT = {{"abysswalker", "abyss"}, {"hidden", "hidden"}, {"masked", "masked"}, {"stalker", "stalker"}, {"veil", "veil"}, {"slasher", "slasher"}, {"cure", "cure"}, {"butcher", "butcher"}}
    local kKeyC = setmetatable({}, {__mode = "k"})
    -- nama killer dibaca dari atribut MorphedKiller / SelectedKiller (char atau player). Terverifikasi scan: Veil (2026-11-25); Abysswalker, Masked (Jacket), Butcher, dan "Killer" (= Jeff, punya atribut Frenzy) via char.MorphedKiller (2026-11-30). Slasher/Stalker/Hidden/Cure belum dicek; kalau beda, status parry nulis "(killer)".
    local function killerKey(k)
        local now, c = os.clock(), kKeyC[k.char]
        if c and now - c.t < 0.5 then return c.key end
        local pl = Players:GetPlayerFromCharacter(k.char)
        local cand = {k.char:GetAttribute("MorphedKiller"), k.char:GetAttribute("SelectedKiller"), pl and pl:GetAttribute("SelectedKiller"), pl and pl:GetAttribute("MorphedKiller")}
        local key = "killer"
        for i = 1, 4 do
            local v = cand[i]
            if type(v) == "string" then
                local lv = v:lower()
                for _, e in ipairs(KPAT) do
                    if lv:find(e[2], 1, true) then key = e[1] break end
                end
                if key ~= "killer" then break end
            end
        end
        kKeyC[k.char] = {key = key, t = now}
        return key
    end
    local function kDelay(k)
        local P = S.parry
        return math.max(0, P.delayOff or 0) -- delay matchup tetap dibuang: waktu tembak dihitung dari model waktu-hit (holdDelay)
    end
    -- killer udah dempet = ga ada waktu nunggu: delay matchup/offset dilewat, tembak langsung
    local function kDelayAt(k, d)
        if d <= 6 then return 0 end
        return kDelay(k)
    end
    local function killerStunned(k)
        local c = k.char
        return c and (c:GetAttribute("IsStunned") or c:GetAttribute("Stunned")) and true or false
    end
    local function stunTag(k)
        local c = k.char
        local part = c and (c:FindFirstChild("Head") or k.hrp)
        if not part then return end
        local bb = Instance.new("BillboardGui")
        bb.Size = UDim2.fromOffset(160, 30)
        bb.StudsOffset = Vector3.new(0, 3.2, 0)
        bb.AlwaysOnTop = true
        bb.LightInfluence = 0
        bb.Adornee = part
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.GothamBold
        lbl.Text = "STUN!"
        lbl.TextSize = 20
        lbl.TextColor3 = Color3.new(1, 1, 1)
        lbl.TextStrokeTransparency = 0.35
        lbl.Parent = bb
        attach(bb)
        return bb
    end
    -- Sistem Lunge: jangkauan serangan = panjang lunge (atribut char lungespeed x lungeduration, stud) + jangkauan tangan.
    -- Jalur lunge dipotong raycast badan kalau kehalang objek solid (pallet / window / tembok), jadi killer di balik penghalang
    -- ga dianggap nyampe cuma gara-gara radius flat. Killer tanpa atribut lunge pakai zona lama (dist + bonus) sebagai panjang lunge.
    local LUNGE_BODY, LUNGE_LEAD = 1.2, 0.12
    -- penghalang cuma dianggap ngalangin kalau pusat kotaknya lebih deket ke killer daripada ke kita (selisih minimal segini, stud).
    -- Tanpa ini, kotak window/pallet yang gede (kena trigger/zona vault) nelen posisi kita pas kita di depannya, killer di belakang.
    local MAP_FRONT_MARGIN = 1.5
    local function lungeLen(k)
        local sp, du = k.char:GetAttribute("lungespeed"), k.char:GetAttribute("lungeduration")
        if type(sp) == "number" and type(du) == "number" and sp > 0 and du > 0 then return sp * du end
        return nil
    end
    -- raycast yang nembus part dekoratif (CanCollide false / transparan >= 0.4) dan nyari part solid beneran di belakangnya
    local function solidRay(from, vec)
        local ex = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then ex[#ex + 1] = p.Character end
        end
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = ex
        for _ = 1, 6 do
            local r = workspace:Raycast(from, vec, rp)
            if not r then return nil end
            local inst = r.Instance
            local okT, tr = pcall(function() return inst.Transparency end)
            if inst.CanCollide and not (okT and tr and tr >= 0.4) then return r end
            ex[#ex + 1] = inst
            rp.FilterDescendantsInstances = ex
        end
        return nil
    end
    -- tabrakan segmen (bidang XZ) vs kotak objek; balik t masuk (0..1) atau nil. Titik awal di dalam kotak = nil (killer lagi di atas objeknya).
    local function segBox(a, b, cf, size)
        local la, lb = cf:PointToObjectSpace(a), cf:PointToObjectSpace(b)
        local t0, t1 = 0, 1
        for _, s in ipairs({{la.X, lb.X - la.X, size.X / 2}, {la.Z, lb.Z - la.Z, size.Z / 2}}) do
            local p, d, h = s[1], s[2], s[3]
            if math.abs(d) < 1e-6 then
                if math.abs(p) > h then return nil end
            else
                local ta, tb = (-h - p) / d, (h - p) / d
                if ta > tb then ta, tb = tb, ta end
                t0, t1 = math.max(t0, ta), math.min(t1, tb)
                if t0 > t1 then return nil end
            end
        end
        if t0 <= 0 then return nil end
        return t0
    end
    -- pallet yang udah jatuh + window yang ada di jalur killer -> kita. Dibaca dari registry ESP (found) + palletDown,
    -- jadi ga bergantung CanCollide / Transparency part-nya. Balik jarak masuk (stud) + nama objek.
    local function mapBlock(a, b)
        local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
        local abl = ab.Magnitude
        if abl < 0.5 or type(found) ~= "table" then return nil end
        local bestD, bestN, ign
        for _, cat in ipairs({"pallet", "window"}) do
            local reg = found[cat]
            if reg then
                for o in pairs(reg) do
                    if o.Parent then
                        local okP, piv = pcall(function() return o:GetPivot().Position end)
                        if okP then
                            local t = math.clamp(((piv.X - a.X) * ab.X + (piv.Z - a.Z) * ab.Z) / (abl * abl), 0, 1)
                            local ox, oz = piv.X - (a.X + ab.X * t), piv.Z - (a.Z + ab.Z * t)
                            if ox * ox + oz * oz <= 225 then
                                local active = true
                                if cat == "pallet" then
                                    local okD, dv = pcall(S.palletDown, o)
                                    active = okD and dv == true
                                end
                                if active then
                                    local okB, cf, size = pcall(function()
                                        if o:IsA("Model") then return o:GetBoundingBox() end
                                        return o.CFrame, o.Size
                                    end)
                                    if okB and cf and size and cf.Position.Y - size.Y / 2 < a.Y + 2 and cf.Position.Y + size.Y / 2 > a.Y - 4 then
                                        local cp = cf.Position
                                        local along = ((cp.X - a.X) * ab.X + (cp.Z - a.Z) * ab.Z) / abl -- jarak pusat objek dari killer, searah killer -> kita
                                        if along > abl - MAP_FRONT_MARGIN then
                                            ign = ign or cat -- objek di depan / sejajar kita, bukan di antara killer dan kita
                                        else
                                            local te = segBox(a, b, cf, size)
                                            if te and (not bestD or te * abl < bestD) then bestD, bestN = te * abl, cat end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        return bestD, bestN, ign
    end
    -- nil = lunge killer bisa nyampe ke kita; string = alasan skip. Return ke-2 = info buat log.
    local function lungeVerdict(k, hrp)
        local P = S.parry
        if not P.lunge then return nil end
        local kp, tp = k.hrp.Position, hrp.Position
        local dv = Vector3.new(tp.X - kp.X, 0, tp.Z - kp.Z)
        local dh = dv.Magnitude
        -- kita juga lagi gerak: pakai posisi saat kena (LUNGE_LEAD dtk lagi) kalau itu lebih deket, biar ga salah skip pas kita lari ke arah killer
        local vl = hrp.AssemblyLinearVelocity
        local tpp = tp + Vector3.new(vl.X, 0, vl.Z) * LUNGE_LEAD
        local dvp = Vector3.new(tpp.X - kp.X, 0, tpp.Z - kp.Z)
        if dvp.Magnitude < dh then tp, dv, dh = tpp, dvp, dvp.Magnitude end
        local hand = P.lungeHand or 2.5
        if dh <= (P.nearIgnore or 6) then return nil, ("dempet %.1fm"):format(dh) end -- killer udah dekat: penghalang ga dipakai buat veto
        local Lr = lungeLen(k)
        local L = Lr or math.max(2, P.dist + (KBONUS[killerKey(k)] or KBONUS.killer) - hand)
        local info = ("jarak %.1f | lunge %.1f%s | tangan %.1f"):format(dh, L, Lr and "" or " (zona lama)", hand)
        if dh > L + hand then
            return ("lunge killer %.1fm + tangan %.1fm < jarak %.1fm"):format(L, hand, dh), info
        end
        local dir = dv.Unit
        local len = math.min(L, dh)
        local stop, blk = L, nil
        for _, off in ipairs({-1.5, 0, 1.5}) do
            local r = solidRay(kp + Vector3.new(0, off, 0), dir * len)
            if r then
                local s = math.max(0, r.Distance - LUNGE_BODY)
                if s < stop then stop, blk = s, r.Instance.Name end
            end
        end
        local od, on, ign = mapBlock(kp, tp)
        if ign then info = info .. (" | %s di depan kita (diabaikan)"):format(ign) end
        if od then
            local s = math.max(0, od - LUNGE_BODY)
            info = info .. (" | %s di %.1fm"):format(on, od)
            if s < stop then stop, blk = s, on end
        end
        info = info .. (" | stop %.1f"):format(stop)
        if blk and dh > stop + hand then
            return ("lunge kehalang %s di %.1fm (jangkauan %.1fm < jarak %.1fm)"):format(blk, stop, stop + hand, dh), info
        end
        return nil, info
    end
    -- Jacket (masked): panjang lunge beda per mask (atribut char lungespeed x lungeduration; Richard 27x0.6=16.2, Tiger/Tony 27x0.2=5.4). KBONUS.masked dianggap buat 16.2, diskala sebanding, minimal 0.5.
    local function kZone(k)
        local P = S.parry
        if P.lunge then
            local L = lungeLen(k)
            if L then return L + (P.lungeHand or 2.5) end
        end
        if not P.match then return P.dist end
        local key = killerKey(k)
        local bonus = KBONUS[key] or KBONUS.killer
        if key == "masked" then
            local sp, du = k.char:GetAttribute("lungespeed"), k.char:GetAttribute("lungeduration")
            if type(sp) == "number" and type(du) == "number" and sp > 0 and du > 0 then
                bonus = math.max(0.5, KBONUS.masked * (sp * du) / 16.2)
            end
        end
        return P.dist + bonus
    end
    local NOT_SWING = {["117070354890871"] = true, ["81198376178242"] = true, ["70719237641923"] = true, ["78196404793645"] = true, ["108286715411226"] = true, ["75857500533792"] = true,
        ["77303734522729"] = true, ["101443662521580"] = true, ["127622545856523"] = true, ["129669521834246"] = true, ["79809716042968"] = true, ["87436543050891"] = true, ["84404617799721"] = true}
    local cPar = tSurv:Group("Auto parry (Dagger)", 2)
    cPar:Toggle("PAR_On", "Auto Parry", false, function(v)
        S.parry.on = v
        if v and S.sa and S.sa.on and Reg.SA_On then
            Reg.SA_On.set(false)
            notify("Auto parry", "Silent aim dimatiin (item beda)")
        end
    end)
    S.parry.pre = false
    S.parry.aimGate, S.parry.aimMin, S.parry.closeMin = false, -0.25, 8
    S.parry.rayGate, S.parry.rayTol, S.parry.zoneManual, S.parry.rayMinD = false, 4, false, 5
    S.parry.zoneMax, S.parry.swingDot = 22, 0
    S.parry.baitCheck, S.parry.baitDot = true, 0.3
    S.parry.close, S.parry.closeR, S.parry.lateSkip = false, 4.0, false
    S.parry.losGate, S.parry.losTol = true, 1.5
    S.parry.match, S.parry.delayOff = true, 0
    S.parry.lunge, S.parry.lungeHand, S.parry.nearIgnore = true, 2.5, 6
    S.parry.notifFail = true
    S.parry.late, S.parry.faceDot = true, 0.7
    S.parry.circle = true
    S.parry.circShow = 60
    S.parry.order, S.parry.orderSlack, S.parry.lead = true, 2.0, 0.03
    -- Semua penyetelan manual dibuang: jarak zona = panjang lunge killer (atribut) / zona bawaan, waktu tembak dihitung otomatis
    -- dari jeda anim->hit yang dipelajari + ping + startup parry, arah = jalur lunge killer. Tinggal nyalain.
    local stLbl = cPar:Label("Status: OFF")
    cPar:Toggle("PAR_Notif", "Notif kalau parry gagal", true, function(v) S.parry.notifFail = v end)
    cPar:Toggle("PAR_Circle", "Garis zona parry", true, function(v) S.parry.circle = v end,
        {id = "PAR_CircleCol", default = S.parry.color, cb = function(c) S.parry.color = c end})
    cPar:Toggle("PAR_Order", "Urutan target (paling dekat killer)", true, function(v) S.parry.order = v end)
    cPar:Slider("PAR_Lead", "Anti telat: tembak lebih awal", 0, 120, 30, 5, function(v) S.parry.lead = v / 1000 end, "ms")
    cPar:Label("Urutan: kalau lagi ngumpul, parry jalan kalau lo yang paling dekat ke killer (atau selisihnya tipis), walau killer 'ngejar' orang lain. Anti telat: parry ditembak lebih awal segini ms, ping dihitung dari puncak terakhir biar ga telat pas ping naik.")
    local cParX = tSurv:Group("Auto parry - lanjutan", 2)
    cParX:Toggle("PAR_Log", "Catat log parry (debug)", false, function(v) PARRY_LOG = v end)

    local learned, recent, nopar, stats, idReach, idLag = {}, {}, {}, {}, {}, {}
    local PFILE = JH.dir("config") .. "jin_parry_btn.json" -- cuma nyimpen tombol/key parry; data animasi ga ditulis ke file
    local pDirty = false
    local function pWrite()
        pDirty = false
        if not writefile then return end
        pcall(function()
            writefile(PFILE, HttpService:JSONEncode({btn = S.parry.btn, key = S.parry.key and S.parry.key.Name}))
        end)
    end
    -- DITUNDA: dulu tiap parry (+0.9 dtk) nulis+encode JSON sinkron di main thread -> drop FPS tiap parry.
    -- Sekarang cuma nandain dirty, ditulis pas lagi tenang (10 dtk tanpa parry/hit) atau pas unload.
    local function saveP() pDirty = true end
    S.parryFlush = function() if pDirty then pWrite() end end
    task.spawn(function()
        while running do
            task.wait(4)
            local P = S.parry
            local nowF = os.clock()
            if pDirty and P and nowF - (P.firedT or 0) > 10 and nowF - (P.lastHitT or 0) > 10 then pcall(pWrite) end
        end
    end)
    local function addLearn(id, why)
        learned[id] = true
        S.parry.nl = S.parry.nl + 1
        saveP()
        notify("Auto parry", "belajar serangan baru")
    end
    -- data animasi bawaan (dulu di jin_parry.json), sekarang di dalam script. Hasil belajar baru cuma hidup selama sesi.
    for _, id in ipairs({"125430111937587", "127622545856523"}) do learned[id] = true S.parry.nl = S.parry.nl + 1 end
    for _, id in ipairs({"129626174716003"}) do nopar[id] = true end
    stats = {
        ["101636125032002"] = {bo = 1, pf = 0, po = 0, bf = 0}, ["84926129581106"] = {bo = 1, pf = 0, po = 0, bf = 0},
        ["117042998468241"] = {bo = 0, pf = 0, po = 0, bf = 1}, ["113691709436161"] = {bo = 2, pf = 0, po = 0, bf = 2},
        ["100014992013740"] = {bo = 0, pf = 1, po = 0, bf = 0}, ["83333467665074"] = {bo = 2, pf = 0, po = 0, bf = 0},
        ["127417297154354"] = {bo = 3, pf = 0, po = 0, bf = 0}, ["113255068724446"] = {bo = 1, pf = 0, po = 0, bf = 0},
        ["98163597193511"] = {bo = 1, pf = 0, po = 0, bf = 0}, ["133963973694098"] = {bo = 0, pf = 0, po = 0, bf = 1},
        ["129626174716003"] = {bo = 0, pf = 4, po = 2, bf = 1},
    }
    for id, v in pairs({
        ["101636125032002"] = {3, 0.12}, ["100014992013740"] = {1, 0.32418207701994106},
        ["125430111937587"] = {1, 0.2033179230056703}, ["113255068724446"] = {2, 0.7809002319700085},
        ["117042998468241"] = {2, 0.6697984610218555}, ["129626174716003"] = {18, 3.9918515401659533},
        ["104540716539347"] = {1, 0.49455784604651853}, ["83333467665074"] = {8, 1.0751499999314547},
    }) do idLag[id] = {n = v[1], sum = v[2]} end
    for id, r in pairs({["104540716539347"] = 19.969022750854492, ["117042998468241"] = 13.568427085876465}) do idReach[id] = r end
    pcall(function()
        if isfile and readfile and isfile(PFILE) then
            local d = HttpService:JSONDecode(readfile(PFILE))
            if type(d.btn) == "table" then S.parry.btn = d.btn end
            if type(d.key) == "string" then S.parry.key = Enum.KeyCode[d.key] end
        end
    end)
    idReach["106871536134254"] = math.max(idReach["106871536134254"] or 0, 16)
    for id, r in pairs({
        ["83333467665074"] = 12,
        ["84926129581106"] = 15, ["81963230963908"] = 15,
        ["129626174716003"] = 14, ["113691709436161"] = 14,
        ["75618342544502"] = 17, ["93902163029544"] = 17,
        ["74968262036854"] = 17, ["113255068724446"] = 17,
        ["105374834496520"] = 17, ["111920872708571"] = 17,
        ["130593238885843"] = 22, ["115244153053858"] = 17, ["98163597193511"] = 12,
        ["122812055447896"] = 15, ["129784271201071"] = 15, ["118907603246885"] = 15, ["110355011987939"] = 15,
    }) do idReach[id] = math.max(idReach[id] or 0, r) end
    if not idLag["101636125032002"] then idLag["101636125032002"] = {n = 3, sum = 0.12} end
    local idLagD = {}
    local function lagAdd(id, dist, lag)
        local r = idLagD[id]
        if not r then r = {n = 0, sx = 0, sy = 0, sxx = 0, sxy = 0} idLagD[id] = r end
        if r.n >= 40 then
            local f = 0.9
            r.n, r.sx, r.sy, r.sxx, r.sxy = r.n * f, r.sx * f, r.sy * f, r.sxx * f, r.sxy * f
        end
        r.n, r.sx, r.sy, r.sxx, r.sxy = r.n + 1, r.sx + dist, r.sy + lag, r.sxx + dist * dist, r.sxy + dist * lag
    end
    local function lagPredict(id, dist)
        local r = idLagD[id]
        if not (r and r.n >= 3) then return nil end
        local den = r.n * r.sxx - r.sx * r.sx
        if den < 4 then return nil end
        local b = math.max(0, (r.n * r.sxy - r.sx * r.sy) / den)
        local a = (r.sy - b * r.sx) / r.n
        return math.min(1.5, math.max(0.02, a + b * dist))
    end
    for _, pt in ipairs({{2.2, 0.13}, {8.5, 0.24}, {7.0, 0.22}}) do lagAdd("129626174716003", pt[1], pt[2]) end
    -- jeda anim mulai -> hit. Urutan sumber: regresi jarak per anim -> rata2 per anim -> regresi gabungan semua anim -> prior kasar.
    -- Prior 0.09 + 0.0175*jarak diturunkan dari data seed anim 129626174716003 (2.2m=0.13, 7m=0.22, 8.5m=0.24); sifatnya tebakan awal, ditimpa data nyata.
    local function lagModel(id, dist)
        local v = lagPredict(id, dist)
        if v then return v, "anim" end
        local lg = idLag[id]
        if lg and lg.n >= 2 then return lg.sum / lg.n, "avg" end
        v = lagPredict("*", dist)
        if v then return v, "pool" end
        return math.min(0.6, math.max(0.08, 0.09 + 0.0175 * dist)), "prior"
    end
    local LOGF = JH.dir("log") .. "jin_parry_log.txt"
    local logbuf, logBusy = {}, false
    local function plog(...)
        if not (PARRY_DEBUG or PARRY_LOG) then return end
        local a = table.pack(...)
        for i = 1, a.n do a[i] = tostring(a[i]) end
        logbuf[#logbuf + 1] = ("[%.2f] %s"):format(os.clock(), table.concat(a, " ", 1, a.n))
        if #logbuf > 600 then table.remove(logbuf, 1) end
        if writefile and not logBusy then
            logBusy = true
            task.delay(3, function()
                logBusy = false
                pcall(writefile, LOGF, table.concat(logbuf, "\n"))
            end)
        end
    end
    local function attrDump(inst)
        local o = {}
        if inst then
            for k, v in pairs(inst:GetAttributes()) do o[#o + 1] = k .. "=" .. tostring(v) end
        end
        table.sort(o)
        return table.concat(o, ",")
    end
    local function toolLoc(ch)
        local bp = lp:FindFirstChild("Backpack")
        if ch:FindFirstChild("Parrying Dagger") then return "char" end
        if bp and bp:FindFirstChild("Parrying Dagger") then return "backpack" end
        return "ga ada"
    end
    local function pubWhy(s)
        s = tostring(s):gsub("[Aa]nim%s+%d%d%d%d%d+", "serangan")
        s = s:gsub("%d%d%d%d%d%d+", "")
        return s
    end
    local function render(base)
        local P = S.parry
        local t = base
        local function mask(s) return PARRY_DEBUG and s or (s:gsub("%d%d%d%d%d%d+", "#")) end
        if P.res and os.clock() - P.resT < 6 then t = t .. " | " .. mask(P.res) end
        if PARRY_DEBUG and P.anim then t = t .. " | anim killer: " .. P.anim end
        if PARRY_DEBUG then t = t .. " | learned " .. P.nl end
        if P.why and os.clock() - (P.whyT or 0) < 6 then t = t .. " | skip: " .. mask(P.why) end
        if PARRY_DEBUG and P.cdAttr then t = t .. " | " .. P.cdAttr end
        if P.stat ~= t then P.stat = t stLbl.Text = t end
    end
    local function attr(k)
        local v = lp:GetAttribute(k)
        if v == nil and lp.Character then v = lp.Character:GetAttribute(k) end
        return v
    end
    local function rm(...)
        local o = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
        for _, n in ipairs({...}) do o = o and o:FindFirstChild(n) end
        return o
    end
    local pc = {t = 0}
    local function parryBtn()
        local pgui = lp:FindFirstChild("PlayerGui")
        local m = pgui and pgui:FindFirstChild("Survivor-mob")
        local c = m and m:FindFirstChild("Controls")
        return c and c:FindFirstChild("Gui-mob")
    end
    local function findParryObj()
        local b = parryBtn()
        local gu = (debug and debug.getupvalues) or getupvalues
        if not (b and getconnections and gu) then return nil end
        local ok, cs = pcall(getconnections, b.MouseButton1Down)
        if not ok then return nil end
        for _, c in ipairs(cs) do
            local f = c.Function
            local okS, sc = pcall(function() return getfenv(f).script end)
            if f and okS and sc and sc.Name == "ParryClient" then
                local okU, us = pcall(gu, f)
                if okU and type(us) == "table" then
                    for _, u in pairs(us) do
                        if type(u) == "table" and rawget(u, "parryEvent") then
                            pc.self = u
                            plog("PARRYOBJ ketemu | tool", tostring(u.tool and u.tool:GetFullName()), "| lockDuration", tostring(u.lockDuration), "| attr dagger:", attrDump(u.tool))
                            return u
                        end
                    end
                end
            end
        end
        return nil
    end
    local function parryObj()
        local s = pc.self
        if s and s.tool and s.tool.Parent and s.character == lp.Character then return s end
        if os.clock() - pc.t < 1 then return nil end
        pc.t = os.clock()
        pc.self = nil
        return findParryObj()
    end
    task.spawn(function()
        local ok, r = pcall(function()
            return game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 30):WaitForChild("Items", 30):WaitForChild("Parrying Dagger", 30):WaitForChild("parryResult", 30)
        end)
        if ok and r then
            track(r.OnClientEvent:Connect(function(...)
                local a = table.pack(...)
                local cdSrv = tonumber(a[2])
                for i = 1, a.n do a[i] = tostring(a[i]) end
                plog("PARRYRESULT", table.concat(a, " | ", 1, a.n))
                if cdSrv and cdSrv > 0 and cdSrv <= 120 then
                    local P = S.parry
                    if P.blockCh ~= lp.Character then P.block, P.blockCh = 0, lp.Character end
                    P.block = math.max(P.block or 0, os.clock() + cdSrv)
                end
            end))
        end
    end)
    local function ready()
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not (hrp and hum and hum.Health > 0) then return nil, "belum spawn / mati" end
        if roleOf(lp) == "killer" then return nil, "kamu killer" end
        local eq = attr("EquippedItem")
        if eq ~= nil and eq ~= "Parrying Dagger" then return nil, "item = " .. tostring(eq) .. ", bukan dagger" end
        do
            local P0 = S.parry
            if P0.blockCh ~= ch then
                P0.blockCh, P0.block, P0.cdLo, P0.okT = ch, 0, 0, nil
                P0.pending, P0.early, P0.lastSkip, P0.watchTok = nil, nil, nil, (P0.watchTok or 0) + 1
            end
        end
        if ch:GetAttribute("ParrySpent") then
            local P0 = S.parry
            local mine = P0.firedCh == ch and P0.firedT
            local src = mine and ("script nembak %.0f dtk lalu (%s)"):format(os.clock() - mine, tostring(P0.lastReason)) or "script ga nembak di ronde ini (kepake manual / cooldown dari game)"
            if pc.self and pc.self.isSilenced then return nil, "dagger udah kepake (silenced) | " .. src end
            return nil, "cooldown dagger (ParrySpent aktif) | " .. src
        end
        if ch:GetAttribute("Parry") or ch:GetAttribute("Knocked") then return nil, "parry lagi aktif / knocked" end
        if hum.PlatformStand then return nil, "PlatformStand (kena stun / ragdoll)" end
        for an, av in pairs(ch:GetAttributes()) do
            if av == true then
                local ln = string.lower(tostring(an))
                if ln:find("knock") or ln:find("downed") or ln:find("carried") or ln:find("hooked") or ln:find("incap") or ln:find("grab") then
                    return nil, "kamu lagi downed / digendong / di-hook (" .. tostring(an) .. ")"
                end
            end
        end
        local P = S.parry
        local now = os.clock()
        if now < P.block then return nil, ("dagger cooldown ~%.1f dtk"):format(P.block - now) end
        local po = parryObj()
        if po then
            local okC, can = pcall(po.CanUse, po)
            if okC and can == false then
                local function q(name) local okq, v = pcall(po[name], po) if okq then return v end return nil end
                local why = {}
                if q("_isEquipped") == false then why[#why + 1] = "dagger ga di-equip" end
                if po.isSilenced then why[#why + 1] = "silenced" end
                if po.isParryOnCooldown then why[#why + 1] = "cooldown" end
                if po.isParryResolving then why[#why + 1] = "nunggu hasil server" end
                if q("_isBusy") then why[#why + 1] = "lagi aksi (vault/pallet/gen/dll)" end
                if q("_isLowHealth") then why[#why + 1] = "HP < 50%" end
                return nil, "dagger ga bisa: " .. (#why > 0 and table.concat(why, ", ") or "?")
            end
        end
        local out = {}
        local bp = lp:FindFirstChild("Backpack")
        for _, inst in ipairs({ch, ch:FindFirstChild("Parrying Dagger") or (bp and bp:FindFirstChild("Parrying Dagger"))}) do
            for n, v in pairs(inst:GetAttributes()) do
                if n:lower():find("cool") then out[#out + 1] = n .. "=" .. tostring(v) end
            end
        end
        P.cdAttr = #out > 0 and table.concat(out, ",") or nil
        for _, o in ipairs(out) do if o:find("=true$") then return nil, "attr " .. o end end
        return ch, hum, hrp
    end
    local UIS = game:GetService("UserInputService")
    local lastIn, lastKey, hookedBtn = {t = 0}, {t = 0}, setmetatable({}, {__mode = "k"})
    local function hookBtn(b)
        if hookedBtn[b] or not b:IsA("GuiButton") then return end
        hookedBtn[b] = true
        track(b.Activated:Connect(function() lastIn = {t = os.clock(), btn = b, name = b:GetFullName()} end))
    end
    task.spawn(function()
        local pg = lp:WaitForChild("PlayerGui", 15)
        if not pg then return end
        for _, d in ipairs(pg:GetDescendants()) do hookBtn(d) end
        track(pg.DescendantAdded:Connect(hookBtn))
    end)
    track(UIS.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Keyboard then lastKey = {t = os.clock(), code = i.KeyCode} end
    end))
    local SKIN_NAME = {
        ["109133187196613"] = "Default", ["75939529748815"] = "Shield/BloodShield", ["126894569253341"] = "Robot/Feedbacker",
        ["127096285501517"] = "Katana/Enten", ["123307242865945"] = "Fish/Fih", ["81793464499285"] = "Watcher/StopWatch",
    }
    local skinStats = {}
    -- Ping buat hitung waktu tembak: ambil yang paling gede dari ping sekarang, rata-rata (EMA), dan 60% puncak 3 dtk terakhir.
    -- Lonjakan ping sesaat ga bikin parry telat (dulu cuma pakai ping sesaat). Ping Roblox = satu arah, sama kayak sebelumnya.
    local PINGST = {ema = nil, peak = 0, peakT = 0}
    local function pingEst()
        local p = 0
        pcall(function() p = lp:GetNetworkPing() end)
        p = math.min(p, 0.25)
        local now = os.clock()
        PINGST.ema = PINGST.ema and (PINGST.ema * 0.8 + p * 0.2) or p
        if p >= PINGST.peak or now - PINGST.peakT > 3 then PINGST.peak, PINGST.peakT = p, now end
        return math.min(0.25, math.max(p, PINGST.ema, PINGST.peak * 0.6))
    end
    local function startupEst()
        local st = skinStats[S.parry.fireSkin or ""]
        if st and (st.nNP or 0) >= 1 then return math.min(math.max(st.sumNP / st.nNP, 0.03), 0.2) end
        return 0.10
    end
    local parryHooked = setmetatable({}, {__mode = "k"})
    local function watchParryAttr()
        local ch = lp.Character
        if not ch or parryHooked[ch] then return end
        parryHooked[ch] = true
        -- lama jendela parry yang kebaca di client (nyala -> mati). Dipakai holdMargin() buat nentuin seberapa awal parry ditembak.
        track(ch:GetAttributeChangedSignal("Parry"):Connect(function()
            local P = S.parry
            local now = os.clock()
            if ch:GetAttribute("Parry") then P.attrOnT = now
            elseif P.attrOnT then
                local w = now - P.attrOnT
                P.attrOnT = nil
                if w >= 0.05 and w <= 3 then
                    P.win = P.win and (P.win * 0.6 + w * 0.4) or w
                    plog("PARRYWIN", ("%.3fs | rata2 %.3fs"):format(w, P.win))
                end
            end
        end))
        track(ch:GetAttributeChangedSignal("Parry"):Connect(function()
            local P = S.parry
            if ch:GetAttribute("Parry") and P.firedT and os.clock() - P.firedT < 1.2 then
                plog("PARRY ATTR nyala", ("+%.3fs sejak FIRE"):format(os.clock() - P.firedT))
                local dly, pg0, sk = os.clock() - P.firedT, P.firePing or 0, P.fireSkin or "?"
                local st = skinStats[sk]
                if not st then st = {n = 0, sum = 0, min = 9, max = 0} skinStats[sk] = st end
                st.n, st.sum, st.min, st.max = st.n + 1, st.sum + dly, math.min(st.min, dly), math.max(st.max, dly)
                if pg0 > 0 and pg0 <= 0.4 then st.sumNP, st.nNP = (st.sumNP or 0) + (dly - pg0), (st.nNP or 0) + 1 end
                plog("PARRYTIME skin", sk, SKIN_NAME[sk] or "?", ("| delay %.3f | ping %.3f | delay-ping %.3f | n %d avg %.3f min %.3f max %.3f"):format(dly, pg0, dly - pg0, st.n, st.sum / st.n, st.min, st.max))
            end
            if not ch:GetAttribute("Parry") or os.clock() - (P.firedT or 0) < 1.2 then return end
            local now, info = os.clock(), {}
            if lastIn.btn and now - lastIn.t < 0.5 then
                P.btn, P.btnInst = {name = lastIn.btn.Name, parent = lastIn.btn.Parent and lastIn.btn.Parent.Name}, lastIn.btn
                info[#info + 1] = "tombol " .. lastIn.name
            end
            if lastKey.code and now - lastKey.t < 0.5 then P.key = lastKey.code info[#info + 1] = "key " .. lastKey.code.Name end
            P.res = "parry MANUAL kerekam: " .. (#info > 0 and table.concat(info, ", ") or "ga ada tombol/key (mungkin sentuhan layar / input lain)") .. " | item " .. tostring(attr("EquippedItem"))
            P.resT = os.clock()
            saveP()
        end))
    end
    local function findBtn()
        local P = S.parry
        if P.btnInst and P.btnInst.Parent then return P.btnInst end
        local pg, b = lp:FindFirstChild("PlayerGui"), P.btn
        if not (pg and b) then return end
        for _, d in ipairs(pg:GetDescendants()) do
            if d:IsA("GuiButton") and d.Name == b.name and d.Parent and d.Parent.Name == b.parent then P.btnInst = d return d end
        end
    end
    local function pressReal(ch, hum)
        local P = S.parry
        local bp = lp:FindFirstChild("Backpack")
        local tool = ch:FindFirstChild("Parrying Dagger") or (bp and bp:FindFirstChild("Parrying Dagger"))
        if tool and tool:IsA("Tool") then
            if tool.Parent ~= ch then hum:EquipTool(tool) task.wait(0.1) end
            tool:Activate()
            return
        end
        local b = findBtn()
        if b and firesignal then
            pcall(firesignal, b.Activated)
            pcall(firesignal, b.MouseButton1Click)
            return
        end
        if P.key then
            pcall(function()
                local vim = game:GetService("VirtualInputManager")
                vim:SendKeyEvent(true, P.key, false, game)
                task.wait(0.03)
                vim:SendKeyEvent(false, P.key, false, game)
            end)
        end
    end
    local function pressHandlerSlow()
        local b = parryBtn()
        if not b then return 0, "tombol Survivor-mob.Controls.Gui-mob ga ada" end
        if not getconnections then return 0, "getconnections ga ada" end
        local pos = b.AbsolutePosition + b.AbsoluteSize / 2
        local n = 0
        local ok, cs = pcall(getconnections, b.MouseButton1Down)
        if not ok then return 0, "getconnections error" end
        for _, c in ipairs(cs) do
            local f = c.Function
            local okS, sc = pcall(function() return getfenv(f).script end)
            if f and okS and sc and sc.Name == "ParryClient" then
                local ok2, err = pcall(f, pos.X, pos.Y)
                n = n + 1
                plog("  HANDLER ParryClient dipanggil | ok", ok2, err or "")
            end
        end
        return n, n == 0 and "ParryClient ga nyambung ke Gui-mob.MouseButton1Down" or nil
    end
    local function attempt(ch, hum)
        local P = S.parry
        local hn, hwhy
        local po = parryObj()
        if po then
            task.spawn(function()
                local okP, errP = pcall(po.Parry, po)
                plog("  Parry() selesai | ok", okP, errP or "")
            end)
            hn = 1
        else
            hn, hwhy = pressHandlerSlow()
        end
        if hn > 0 then
            task.delay(0.3, function()
                plog("  +0.3s setelah handler | Parry attr", tostring(ch:GetAttribute("Parry")), "| ParrySpent", tostring(ch:GetAttribute("ParrySpent")), "| WalkSpeed", hum.WalkSpeed)
            end)
            return 0
        end
        plog("  handler asli ga bisa:", hwhy)
        local function on()
            local t0 = os.clock()
            repeat
                if ch:GetAttribute("Parry") then return true end
                task.wait()
            until os.clock() - t0 > 0.3
            return false
        end
        local steps = {
            function() pressReal(ch, hum) end,
            function() local r = rm("Items", "Parrying Dagger", "parry") if r then r:FireServer(ch) end end,
            function()
                local e = rm("EmoteHandler")
                if e then e:FireServer("StopEmote") end
                local r = rm("Items", "Parrying Dagger", "parry")
                if r then r:FireServer(ch) end
            end,
        }
        local hasPress = P.btn or P.key or P.btnInst
        local order = {}
        for _, i in ipairs({P.method, 2, 3, 1}) do
            local dup = false
            for _, o in ipairs(order) do if o == i then dup = true end end
            if not dup and (i ~= 1 or hasPress) then order[#order + 1] = i end
        end
        for _, i in ipairs(order) do
            local okc, err = pcall(steps[i])
            local good = on()
            plog("  step", i, "pcall", okc, err or "", "-> Parry nyala:", good, "| EquippedItem", attr("EquippedItem"), "| dagger di", toolLoc(ch), "| ParrySpent", ch:GetAttribute("ParrySpent"))
            if good then P.method = i return i end
        end
        return nil
    end
    local function resolvePending(pd)
        if pd.done then return end
        pd.done = true
        local id = pd.pid or pd.id
        if not id then return end
        local st = stats[id]
        if not st then st = {pf = 0, bf = 0, po = 0, bo = 0} stats[id] = st end
        local key = (pd.pierced and "p" or "b") .. (pd.front and "f" or "o")
        st[key] = (st[key] or 0) + 1
        local arah = pd.front and "depan" or "samping/belakang"
        if pd.pierced then
            S.parry.res = ("KENA walau parry (%s)"):format(arah)
            S.parry.resT = os.clock()
            if pd.front and st.pf >= 2 and st.pf > st.bf and not nopar[id] then
                nopar[id] = true
                notify("Auto parry", "ada serangan yang tembus parry dari depan -> di-skip (ga bisa di-parry)")
            end
        end
        saveP()
    end
    local function nearInteract(k, toUs)
        local kp, look = k.hrp.Position, k.hrp.CFrame.LookVector
        local ours = look:Dot(toUs)
        for _, cat in ipairs({"generator", "pallet", "window"}) do
            for o in pairs(found[cat]) do
                if o.Parent then
                    local ok, pos = pcall(function() return o:GetPivot().Position end)
                    if ok then
                        local v = pos - kp
                        local dist = v.Magnitude
                        if dist > 0 and dist <= 8 and look:Dot(v.Unit) > ours then return cat end
                    end
                end
            end
        end
    end
    local function cuDetail()
        local P = S.parry
        local po = parryObj()
        if not po then return "ParryClient: ga ketemu" end
        local function f(name)
            local ok, v = pcall(po[name], po)
            return ok and tostring(v) or "err"
        end
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        return ("ParryClient: equipped %s | silenced %s | cooldown %s | resolving %s | busy %s | lowHP %s | HP %s/%s | block %.1fs"):format(
            f("_isEquipped"), tostring(po.isSilenced), tostring(po.isParryOnCooldown), tostring(po.isParryResolving), f("_isBusy"), f("_isLowHealth"),
            hum and ("%.0f"):format(hum.Health) or "?", hum and ("%.0f"):format(hum.MaxHealth) or "?", math.max(0, P.block - os.clock()))
    end
    local function tryFire(reason, k, id)
        local P = S.parry
        if P.busy then return end
        if P.lunge and k and k.hrp and k.hrp.Parent then
            local c0 = lp.Character
            local h0 = c0 and c0:FindFirstChild("HumanoidRootPart")
            local lw, li = nil, nil
            if h0 then lw, li = lungeVerdict(k, h0) end
            if li then plog("LUNGE", reason, "id", id, "|", li, "->", lw and ("SKIP: " .. lw) or "ok") end
            if lw then
                P.why, P.whyT = lw, os.clock()
                P.whyK, P.whyKT = lw, P.whyT
                return
            end
        end
        local ch, hum = ready()
        if not ch then
            local now = os.clock()
            if P.nfWhy ~= hum or now - (P.nfT or 0) > 1 then
                P.nfWhy, P.nfT = hum, now
                plog("NOFIRE", reason, "id", id, "|", hum, "|", cuDetail())
            end
            return
        end
        P.busy = true
        local t0 = os.clock()
        P.block = t0 + 0.35
        P.blockCh, P.firedCh, P.lastReason = ch, ch, reason
        P.firedT = t0
        do
            local okp, pgv = pcall(function() return lp:GetNetworkPing() end)
            P.firePing = okp and pgv or 0
            local dg = ch:FindFirstChild("Parrying Dagger")
            P.fireSkin = dg and (tostring(dg:GetAttribute("useanim")):gsub("rbxassetid://", "")) or "?"
        end
        task.spawn(function()
            local hrp = ch:FindFirstChild("HumanoidRootPart")
            if P.face and hrp and k and k.hrp.Parent then
                local kp = k.hrp.Position
                hrp.CFrame = CFrame.lookAt(hrp.Position, Vector3.new(kp.X, hrp.Position.Y, kp.Z))
                task.wait(0.05)
            end
            local front = false
            if hrp and k and k.hrp.Parent then
                local dir = k.hrp.Position - hrp.Position
                front = dir.Magnitude > 0 and hrp.CFrame.LookVector:Dot(dir.Unit) >= 0.5
            end
            local okA, m = pcall(attempt, ch, hum)
            if not okA then plog("attempt error", tostring(m)) m = nil end
            P.busy = false
            local since = P.okT and t0 - P.okT
            if since and since > 60 then since = nil end
            if m then
                if since and since < P.cdLo then P.cdLo = since end
                P.okT = t0
                P.block = t0 + (parryObj() and 0.8 or math.max(P.cdLo, 0.8))
                P.res = ("parry DITEKAN via %s (%s, killer di %s) | cd>=%.1fs"):format(m == 0 and "handler asli" or ("remote metode " .. m), reason, front and "depan" or "samping/belakang", P.cdLo)
                if m ~= 0 then notify("Auto parry", "Parry nyala (" .. reason .. ")") end
                local pd = {id = id, front = front, t = os.clock()}
                P.pending = pd
                task.delay(0.9, function() resolvePending(pd) end)
                if k and k.char then
                    task.spawn(function()
                        local tEnd = os.clock() + 1.5
                        while running and os.clock() < tEnd do
                            task.wait(0.05)
                            if killerStunned(k) then
                                plog("STUN-LAG", ("stun +%.3fs sejak FIRE | +%s sejak anim mulai"):format(os.clock() - t0, P.animT and ("%.3fs"):format(os.clock() - P.animT) or "?"))
                                P.res = "parry kena: killer " .. tostring(k.char.Name) .. " ke-stun"
                                P.resT = os.clock()
                                local bb = stunTag(k)
                                local tS = os.clock()
                                while running and killerStunned(k) and os.clock() - tS < 4 do task.wait(0.1) end
                                if bb then pcall(bb.Destroy, bb) end
                                break
                            end
                        end
                    end)
                end
            else
                if since then
                    P.cdLo = math.max(P.cdLo, since + 0.25)
                    P.block = math.max(P.okT + P.cdLo, os.clock() + 0.2)
                else
                    P.block = os.clock() + 1
                end
                P.res = ("parry GAGAL (kemungkinan cooldown) | cd>=%.1fs"):format(P.cdLo)
            end
            P.resT = os.clock()
        end)
        if PARRY_LOG or PARRY_DEBUG then plog("FIRE", reason, "id", id, "| sejak anim mulai", P.animT and ("%.3fs"):format(t0 - P.animT) or "-", "| ping", pcall(function() return lp:GetNetworkPing() end) and ("%.3f"):format(lp:GetNetworkPing()) or "?", "| char:", attrDump(ch)) end
    end
    -- chk (opsional): fungsi cek ulang yang dipanggil tepat sebelum nembak; return false, alasan = batal (anti rege bait)
    local function fireDelayed(reason, k, id, dly, chk)
        if dly <= 0.004 then return tryFire(reason, k, id) end
        local tq = os.clock()
        task.delay(dly, function()
            local P = S.parry
            if not (running and P.on and k.hrp.Parent) then return end
            if (P.lastHitT or 0) > tq then return end
            if os.clock() - (P.firedT or 0) < 0.35 then return end
            if chk then
                local okC, whyC = chk()
                if not okC then
                    P.why, P.whyT = whyC, os.clock()
                    P.whyK, P.whyKT = whyC, P.whyT
                    plog("SKIP pas mau nembak", id, "|", whyC)
                    return
                end
            end
            tryFire(reason, k, id)
        end)
    end
    local SWING_PRIO = {
        [Enum.AnimationPriority.Action] = true, [Enum.AnimationPriority.Action2] = true,
        [Enum.AnimationPriority.Action3] = true, [Enum.AnimationPriority.Action4] = true,
    }
    local function looksLikeSwing(tr)
        if tr.Looped or not SWING_PRIO[tr.Priority] then return false end
        local L = tr.Length
        return L == 0 or (L >= 0.3 and L <= 2.5)
    end
    local function aimOf(k)
        local cl = k.char:GetAttribute("CamLook")
        local v = (typeof(cl) == "Vector3") and cl or k.hrp.CFrame.LookVector
        v = Vector3.new(v.X, 0, v.Z)
        if v.Magnitude < 0.01 then
            local lv = k.hrp.CFrame.LookVector
            v = Vector3.new(lv.X, 0, lv.Z)
        end
        return v.Magnitude > 0.01 and v.Unit or Vector3.new(0, 0, 1)
    end
    local function aimDot(aim, from, to)
        local v = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
        if v.Magnitude < 0.01 then return 1 end
        return aim:Dot(v.Unit)
    end
    local losIgnore = setmetatable({}, {__mode = "k"})
    local function losBlocked(from, to)
        local d = to - from
        if d.Magnitude < 1 then return false end
        local ex = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then ex[#ex + 1] = p.Character end
        end
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = ex
        local r = workspace:Raycast(from, d, rp)
        if not r then return false end
        local inst = r.Instance
        -- part transparan / ga collide dianggap ga ngeblok beneran (dekorasi, bukan pallet/window yg masih utuh)
        if inst.CanCollide == false then return false end
        local okT, tr = pcall(function() return inst.Transparency end)
        if okT and tr and tr >= 0.4 then return false end
        return true
    end
    local function rayMiss(k, to)
        local aim = aimOf(k)
        local v = Vector3.new(to.X - k.hrp.Position.X, 0, to.Z - k.hrp.Position.Z)
        local along = v:Dot(aim)
        if along <= 0 then return v.Magnitude, along end
        return math.sqrt(math.max(0, v.Magnitude * v.Magnitude - along * along)), along
    end
    local AIM_MIN, AIM_MARGIN = 0.55, 0.15
    -- Urutan target: semua survivor yang ada di jalur lunge killer diurutin dari yang PALING DEKAT ke killer.
    -- Return: urutan kita (nil = kita di luar jalur), daftar urut. Dipakai buat nentuin parry atau enggak pas lagi ngumpul.
    local ORDER_NEAR = 3
    local function threatOrder(k, hrp)
        local P = S.parry
        local kp, aim = k.hrp.Position, aimOf(k)
        local zone = kZone(k)
        local list, myIdx = {}, nil
        local function add(name, h, me)
            local d = (h.Position - kp).Magnitude
            if d > zone + 6 then return end
            local tol = (P.lungeHand or 2.5) + LUNGE_BODY + 0.06 * d
            local inPath = d <= ORDER_NEAR or (aimDot(aim, kp, h.Position) > 0 and rayMiss(k, h.Position) <= tol)
            if inPath then list[#list + 1] = {name = name, d = d, me = me} end
        end
        add("kamu", hrp, true)
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= lp and roleOf(pl) ~= "killer" and not isSpectator(pl) then
                local c = pl.Character
                local h = c and c:FindFirstChild("HumanoidRootPart")
                local hm = c and c:FindFirstChildOfClass("Humanoid")
                if h and hm and hm.Health > 0 and not c:GetAttribute("Knocked") then add(pl.DisplayName, h, false) end
            end
        end
        table.sort(list, function(a, b) return a.d < b.d end)
        for i, e in ipairs(list) do if e.me then myIdx = i break end end
        return myIdx, list
    end
    -- true = kita termasuk yang kena duluan: urutan #1, atau selisih jarak ke yang paling dekat <= 2 stud (tangan killer bisa nyampe dua-duanya)
    local function orderOK(k, hrp)
        local P = S.parry
        local rk, list = threatOrder(k, hrp)
        P.rank, P.rankT = rk and {i = rk, n = #list} or nil, os.clock()
        if not rk then return false, nil, list end
        if rk == 1 then return true, rk, list end
        if list[rk].d - list[1].d <= (P.orderSlack or 2.0) then return true, rk, list end
        return false, rk, list
    end
    local function targetsUs(k, hrp)
        if k.char:GetAttribute("IsChasing") and k.char:GetAttribute("ChaseTargetUserId") == lp.UserId then return true end
        if S.parry.order then
            local okO, rk, list = orderOK(k, hrp)
            if okO then return true end
            if rk then
                return false, ("urutan #%d dari %d: %s lebih dekat ke killer (%.1fm vs %.1fm)"):format(rk, #list, list[1].name, list[1].d, list[rk].d)
            end
        end
        local aim, kp = aimOf(k), k.hrp.Position
        local mine = aimDot(aim, kp, hrp.Position)
        local dMine0 = (hrp.Position - kp).Magnitude
        do
            local cid = k.char:GetAttribute("ChaseTargetUserId")
            if k.char:GetAttribute("IsChasing") and type(cid) == "number" and cid ~= 0 and cid ~= lp.UserId then
                local pl = Players:GetPlayerByUserId(cid)
                local c = pl and pl.Character
                local h = c and c:FindFirstChild("HumanoidRootPart")
                local hm = c and c:FindFirstChildOfClass("Humanoid")
                if h and hm and hm.Health > 0 and not c:GetAttribute("Knocked") then
                    local dT = (h.Position - kp).Magnitude
                    if not (dMine0 < dT - 3 and mine >= AIM_MIN) then return false, "killer ngejar " .. pl.DisplayName end
                end
            end
        end
        local closeV = (k.hrp.AssemblyLinearVelocity - hrp.AssemblyLinearVelocity):Dot((hrp.Position - kp).Unit)
        local P = S.parry
        local tolOf = function(dd) return (P.lungeHand or 2.5) + LUNGE_BODY + 0.06 * dd end
        local missMe = rayMiss(k, hrp.Position)
        if dMine0 > 3 and closeV <= 8 and (mine <= 0 or missMe > tolOf(dMine0)) then
            return false, ("jalur lunge killer meleset %.1fm dari kita (toleransi %.1fm)"):format(missMe, tolOf(dMine0))
        end
        local dMine = (hrp.Position - kp).Magnitude
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= lp and roleOf(pl) ~= "killer" then
                local c = pl.Character
                local h = c and c:FindFirstChild("HumanoidRootPart")
                local hm = c and c:FindFirstChildOfClass("Humanoid")
                if h and hm and hm.Health > 0 and not c:GetAttribute("Knocked") then
                    local dv = (h.Position - kp).Magnitude
                    if dv <= dMine + 3 then
                        local missO = rayMiss(k, h.Position)
                        if missO <= tolOf(dv) and missO + 1.5 < missMe then
                            return false, "killer ngincer " .. pl.DisplayName
                        end
                    end
                end
            end
        end
        return true
    end
    local HIT_T, EVAL_DELAY = 0.12, 0
    local function willHit(k, hrp, tRem, id)
        local P = S.parry
        local kv, uv = k.hrp.AssemblyLinearVelocity, hrp.AssemblyLinearVelocity
        local kp = k.hrp.Position + Vector3.new(kv.X, 0, kv.Z) * tRem
        local up = hrp.Position + Vector3.new(uv.X, 0, uv.Z) * tRem
        local d = Vector3.new(up.X - kp.X, 0, up.Z - kp.Z).Magnitude
        local dot = aimDot(aimOf(k), kp, up)
        return d <= kZone(k) and (dot >= P.hitDot or d <= 2.5), d, dot
    end
    -- ===== Geometri ayunan + pantau ayunan yang mulai di luar zona =====
    -- swingFacing: killer harus ngadep kita (arah kamera/lunge) DAN garis lunge-nya lewat badan kita.
    -- Dempet (<= FACE_NEAR stud) dilonggarin karena tangan killer masih nyampe dari samping.
    -- Posisi kita dimajuin LUNGE_LEAD dtk (pakai yang lebih pas) biar lari menyamping ga salah dibilang "ga ngadep".
    local FACE_NEAR, HOLD_MARGIN = 3, 0.06
    local function swingFacing(k, hrp)
        local P = S.parry
        local kp, tp = k.hrp.Position, hrp.Position
        local d = Vector3.new(tp.X - kp.X, 0, tp.Z - kp.Z).Magnitude
        if d <= FACE_NEAR then return true, d, 1, 0 end
        local uv = hrp.AssemblyLinearVelocity
        local tpp = tp + Vector3.new(uv.X, 0, uv.Z) * LUNGE_LEAD
        local aim = aimOf(k)
        local dot, miss = aimDot(aim, kp, tp), rayMiss(k, tp)
        local dotP, missP = aimDot(aim, kp, tpp), rayMiss(k, tpp)
        if missP < miss then dot, miss = dotP, missP end
        local tol = (P.lungeHand or 2.5) + LUNGE_BODY + 0.06 * d -- slack 0.06*jarak = noise arah kamera killer (~3.5 derajat)
        return dot > 0 and miss <= tol, d, dot, miss
    end
    -- ayunan dibatalin killer = track berhenti jauh sebelum selesai (ciri rege bait). Track tanpa Length dilewat.
    local function animCancelled(tr, t0)
        local okP, playing = pcall(function() return tr.IsPlaying end)
        if not okP or playing then return false end
        local L = tr.Length
        return L > 0.3 and os.clock() - t0 < L * 0.5
    end
    -- Waktu tembak otomatis. Parry harus NYALA di server pas hit mendarat:
    --   tembak paling telat = t_anim + jeda_hit - (ping + startup)   [ping+startup = delay tombol -> Parry attr kelihatan, diukur]
    -- lalu digeser lebih awal sebesar margin (setengah jendela parry kalau udah kebaca) biar toleran ke salah-prediksi jeda hit.
    -- Jeda hit dari lagModel (anim -> rata2 -> gabungan -> prior). Ga ada delay manual.
    local function holdMargin(src)
        local P = S.parry
        local w = P.win
        local m = w and math.min(0.2, math.max(0.05, w * 0.45)) or 0.08
        if src == "prior" or src == "pool" then m = m + 0.03 end
        if w then m = math.min(m, math.max(0.02, w - 0.04)) end
        return m
    end
    local function holdDelay(k, id, dStart, t0)
        local P = S.parry
        local lag, src = lagModel(id, dStart)
        local need = pingEst() + startupEst() + (P.lead or 0)
        local dly = (t0 + lag - need - holdMargin(src)) - os.clock()
        plog("HOLD", id, ("| d %.1f | jeda-hit %.3f (%s) | need %.3f | margin %.3f | tunggu %.3f"):format(dStart, lag, src, need, holdMargin(src), math.max(0, math.min(dly, 0.4))))
        return math.max(0, math.min(dly, 0.4))
    end
    -- cek ulang tepat sebelum parry ditekan
    local function baitChk(k, tr, t0)
        return function()
            local P = S.parry
            if not P.baitCheck then return true end
            if tr and animCancelled(tr, t0) then return false, "ayunan dibatalin killer (anim berhenti) = rege bait" end
            local c = lp.Character
            local h = c and c:FindFirstChild("HumanoidRootPart")
            if not (h and k.hrp.Parent) then return false, "karakter ga ada" end
            if killerStunned(k) then return false, "killer lagi stun" end
            local okF, dF, dotF, missF = swingFacing(k, h)
            if not okF then return false, ("killer ga ngadep pas mau nembak (jalur meleset %.1fm) = rege bait"):format(missF) end
            if dF > kZone(k) + 2 then return false, ("killer ngejauh (%.1fm > zona %.1fm)"):format(dF, kZone(k)) end
            return true
        end
    end
    -- ayunan yang mulai di luar zona / belum ngadep: dipantau tiap frame selama anim jalan; begitu killer masuk zona + ngadep kita
    -- + jalur lunge ga ketutup -> tembak. Batal kalau kena hit, killer stun, anim dibatalin, atau lewat waktu hit (jeda anim->hit kebaca).
    local function watchSwing(k, tr, id, t0, kp0, why0)
        local P = S.parry
        P.watchTok = (P.watchTok or 0) + 1
        local tok = P.watchTok
        P.why, P.whyT = why0, os.clock()
        plog("WATCH mulai", id, "|", why0)
        task.spawn(function()
            local function stop(w)
                local P2 = S.parry
                if P2.watchTok ~= tok then return end
                P2.why, P2.whyT = w, os.clock()
                P2.whyK, P2.whyKT = w, P2.whyT
                plog("WATCH selesai", id, "|", w)
            end
            while running do
                task.wait()
                local P2 = S.parry
                local now = os.clock()
                if P2.watchTok ~= tok or not P2.on or not P2.late or not k.hrp.Parent then return end
                if now - t0 > 0.9 then return stop("ayunan selesai, killer ga masuk zona / ga ngadep (dilewat)") end
                if (P2.lastHitT or 0) > t0 or now - (P2.firedT or 0) < 0.35 then return end
                if killerStunned(k) then return stop("killer lagi stun") end
                if P2.baitCheck and animCancelled(tr, t0) then return stop("ayunan dibatalin killer sebelum masuk zona = rege bait") end
                local c = lp.Character
                local h = c and c:FindFirstChild("HumanoidRootPart")
                if not h then return end
                local dS = (h.Position - kp0).Magnitude
                local lag = lagPredict(id, dS)
                if not lag then
                    local lg = idLag[id]
                    if lg and lg.n >= 2 then lag = lg.sum / lg.n end
                end
                if lag and now > t0 + lag + 0.12 then return stop(("hit harusnya udah lewat (jeda %.2fs), parry bakal telat"):format(lag)) end
                local d = (h.Position - k.hrp.Position).Magnitude
                if d <= kZone(k) then
                    local okF, dF, dotF, missF = swingFacing(k, h)
                    if okF and not (P2.lunge and lungeVerdict(k, h)) and (targetsUs(k, h)) then
                        plog("WATCH masuk zona", id, ("| %.1fm (zona %.1f) | dot %.2f | jalur meleset %.1fm | +%.3fs sejak anim mulai"):format(d, kZone(k), dotF, missF, now - t0))
                        fireDelayed("ayunan (masuk zona)", k, id, holdDelay(k, id, dS, t0), baitChk(k, tr, t0))
                        return
                    end
                end
            end
        end)
    end
    local hooked = setmetatable({}, {__mode = "k"})
    local hookedChar = setmetatable({}, {__mode = "k"})
    local hookedAttr = setmetatable({}, {__mode = "k"})
    local kanimT = {}
    local KATTR_SKIP = {CamLook = true, VeilRenderedAt = true, AC_MovementGraceUntil = true, AC_StrictAllowedSpeedUntil = true, AC_AllowedSpeed = true, CorruptWaveAt = true, CorruptWaveFrom = true, CorruptWaveDir = true, CorruptWindupAt = true}
    local function hookKillerAttrs(k)
        if not PARRY_DEBUG or hookedAttr[k.char] then return end
        hookedAttr[k.char] = true
        local old, lastT = k.char:GetAttributes(), {}
        plog("KATTR awal", k.char.Name, "|", attrDump(k.char))
        track(k.char.AttributeChanged:Connect(function(name)
            if KATTR_SKIP[name] then return end
            local v = k.char:GetAttribute(name)
            local pv = old[name]
            old[name] = v
            local ch = lp.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            if not (hrp and k.hrp.Parent) then return end
            local d = (hrp.Position - k.hrp.Position).Magnitude
            if d > 30 then return end
            local now = os.clock()
            if typeof(v) == "number" and now - (lastT[name] or 0) < 0.25 then return end
            lastT[name] = now
            plog("KATTR", k.char.Name, name, tostring(pv), "->", tostring(v), ("| %.1fm"):format(d))
        end))
    end
    local function hookKiller(k)
        hookKillerAttrs(k)
        local cached = hookedChar[k.char]
        if cached and cached.Parent then return end
        local an = k.char:FindFirstChildWhichIsA("Animator", true)
        if not an then return end
        hookedChar[k.char] = an
        if hooked[an] then return end
        hooked[an] = true
        track(an.AnimationPlayed:Connect(function(tr)
            local a = tr.Animation
            local id = a and tostring(a.AnimationId):match("%d+")
            if not (id and k.hrp.Parent) then return end
            local P = S.parry
            if not tr.Looped then
                local now = os.clock()
                recent[#recent + 1] = {id = id, t = now, pos = k.hrp.Position, swing = looksLikeSwing(tr)}
                if ATTACK_ANIMS[id] or learned[id] then P.lastAtkT = now end
                while #recent > 0 and (now - recent[1].t > 2 or #recent > 30) do table.remove(recent, 1) end
            end
            local ch = lp.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            local off = hrp.Position - k.hrp.Position
            local d = off.Magnitude
            if PARRY_DEBUG and d <= 30 and d > 0 then
                local nk = os.clock()
                kanimT[id] = kanimT[id] or 0
                if nk - kanimT[id] > 0.5 then
                    kanimT[id] = nk
                    plog("KANIM", id, "| prio", tostring(tr.Priority):gsub("Enum.AnimationPriority.", ""), ("| len %.2f | %s | %.1fm | killer %s"):format(tr.Length, tr.Looped and "loop" or "once", d, k.char.Name))
                end
            end
            if d > 30 or d == 0 then return end
            local nowT = os.clock()
            if P.lastId == id and nowT - (P.lastIdT or 0) < 0.1 then return end
            P.lastId, P.lastIdT = id, nowT
            P.anim = ("%s %.2fs %.0fm %s"):format(id, tr.Length, d, tr.Looped and "loop" or "once")
            P.animT = os.clock()
            if not P.on then return end
            local E = P.early
            if E and E.k == k and (ATTACK_ANIMS[id] or learned[id]) and not E.stk and nowT - E.t > 0.05 and nowT - E.t < 1.2 then
                E.stk = true
                plog("STRIKE", id, ("| ancang->ayunan %.2fs | jarak ancang %.1fm"):format(nowT - E.t, E.d))
            end
            if EARLY_ANIMS[id] and not nopar[id] then
                local nowE = os.clock()
                local chasingUs = k.char:GetAttribute("IsChasing") and k.char:GetAttribute("ChaseTargetUserId") == lp.UserId
                local whyE
                local pingE = 0
                pcall(function() pingE = lp:GetNetworkPing() end)
                local needE = math.min(pingE, 0.25) + startupEst()
                local hitInE = ((P.earlyKs and P.earlyKs[id]) or EARLY_ANIMS[id]) * d
                local missE = P.rayGate and rayMiss(k, hrp.Position) or 0
                local zoneE = kZone(k)
                local lwE = (d <= zoneE) and lungeVerdict(k, hrp) or nil
                if d > zoneE then whyE = ("ancang-ancang tapi killer %.0fm (> zona %.0fm)"):format(d, zoneE)
                elseif lwE then whyE = "ancang-ancang tapi " .. lwE
                elseif P.rayGate and missE > P.rayTol * 1.5 and d > P.rayMinD then whyE = ("ancang-ancang tapi garis bidik meleset %.1fm (toleransi %.1f x1.5)"):format(missE, P.rayTol)
                elseif not (chasingUs or d <= 10 or (P.order and orderOK(k, hrp))) then whyE = ("ancang-ancang tapi killer ga ngejar kita (%.0fm)"):format(d)
                elseif killerStunned(k) then whyE = "ancang-ancang tapi killer lagi stun"
                elseif nowE - (P.lastHitT or 0) < 0.3 then whyE = "ancang-ancang tapi baru abis hit"
                elseif P.lateSkip and hitInE < needE - 0.03 then whyE = ("ancang-ancang tapi pasti telat: ancang->hit ~%.2fs < latensi parry %.2fs (dagger dihemat)"):format(hitInE, needE) end
                plog("EARLY anim", id, ("| %.1fm | ngejar kita %s | ->"):format(d, tostring(chasingUs and true or false)), whyE and ("SKIP: " .. whyE) or "TEMBAK")
                if whyE then P.why, P.whyT = whyE, nowE P.whyK, P.whyKT = whyE, nowE return end
                P.lastEval = nil
                P.early = {id = id, t = nowE, d = d, k = k}
                if not (P.human or P.baitCheck) then
                    fireDelayed("ancang-ancang", k, id, kDelay(k))
                    return
                end
                local lead = math.min(startupEst() + pingEst() + (P.lead or 0), 0.5)
                local K = (P.earlyKs and P.earlyKs[id]) or EARLY_ANIMS[id]
                local tFire = nowE + math.max(0, K * d - lead)
                local d0 = d
                task.spawn(function()
                    while running and os.clock() < tFire do task.wait() end
                    local P3 = S.parry
                    local c3 = lp.Character
                    local h3 = c3 and c3:FindFirstChild("HumanoidRootPart")
                    if not (running and P3.on and h3 and k.hrp.Parent) then return end
                    local d3 = (h3.Position - k.hrp.Position).Magnitude
                    local why3
                    local lw3 = P3.lunge and (lungeVerdict(k, h3)) or nil
                    if os.clock() - (P3.firedT or 0) < 1 then why3 = "udah ditembak lewat jalur lain"
                    elseif (P3.lastHitT or 0) > nowE then why3 = "udah ada hit sebelum waktunya"
                    elseif d3 > 18 or d3 > d0 + 4 then why3 = ("killer ngejauh (%.1fm -> %.1fm), kemungkinan pancingan"):format(d0, d3)
                    elseif lw3 then why3 = "ketutup penghalang / di luar jangkauan lunge (dicek ulang pas mau nembak)"
                    elseif P3.baitCheck and (tFire - nowE) >= 0.03 then
                        local okF3, _, _, miss3 = swingFacing(k, h3)
                        plog("EARLY cek arah", ("jalur meleset %.1fm | tunggu %.2fs"):format(miss3, tFire - nowE))
                        if not okF3 then why3 = ("killer muter kamera ke arah lain (jalur meleset %.1fm) = rege bait"):format(miss3) end
                    end
                    plog("EARLY tunda", ("%.2fs"):format(tFire - nowE), ("| jarak %.1f -> %.1f | K %.3f | lead %.2f |"):format(d0, d3, K, lead), why3 and ("BATAL: " .. why3) or "TEMBAK")
                    if why3 then P3.why, P3.whyT = why3, os.clock() P3.whyK, P3.whyKT = why3, os.clock() return end
                    tryFire("ancang-ancang (ditunda)", k, id)
                end)
                return
            end
            local toUs = off.Unit
            local known = ATTACK_ANIMS[id] or learned[id]
            local closing = (k.hrp.AssemblyLinearVelocity - hrp.AssemblyLinearVelocity):Dot(toUs)
            local base = kZone(k)
            local reach = base
            local why
            local outside = false -- ayunan mulai di luar zona -> dipantau (watchSwing) kalau P.late
            if NOT_SWING[id] then why = "anim recovery, bukan serangan"
            elseif not (known or (P.detect and looksLikeSwing(tr))) then why = "serangan belum dikenal"
            elseif nopar[id] then why = "serangan ini ga bisa di-parry"
            elseif not known and nowT - (P.lastHitT or 0) < 0.6 then why = "tebakan: baru abis hit (anim recovery)"
            elseif not known and (k.char:GetAttribute("IsCarrying") or k.char:GetAttribute("Immobile") or k.char:GetAttribute("IsStunned")) then why = "tebakan: killer lagi bawa / ga gerak / stun"
            elseif not known and not (k.char:GetAttribute("IsChasing") and k.char:GetAttribute("ChaseTargetUserId") == lp.UserId) and not (P.order and orderOK(k, hrp)) then
                why = "tebakan: killer ga lagi ngejar kita"
            elseif killerStunned(k) then why = "killer lagi stun (ga bisa nyerang)"
            elseif d > reach and not P.late then why = ("killer %.0fm, di luar jarak (reach %.0fm)"):format(d, reach) P.lastSkip = {id = id, t = os.clock(), d = d}
            else
                local lwhy, linfo
                if d > reach then outside = true else lwhy, linfo = lungeVerdict(k, hrp) end
                if linfo then plog("LUNGE ayunan", id, "|", linfo, "->", lwhy and ("SKIP: " .. lwhy) or "ok") end
                if PARRY_LOG or PARRY_DEBUG then
                    -- diagnostik: atribut killer (nyari atribut lunge) sekali per killer, + ukur seberapa jauh killer beneran maju
                    P.kAttrSeen = P.kAttrSeen or setmetatable({}, {__mode = "k"})
                    if not P.kAttrSeen[k.char] then
                        P.kAttrSeen[k.char] = true
                        plog("KILLER ATTR", killerKey(k), attrDump(k.char))
                    end
                    if not lwhy and not outside then
                        task.spawn(function()
                            local kp0 = k.hrp.Position
                            local d0m = (hrp.Position - kp0).Magnitude
                            local mx, mn = 0, d0m
                            for _ = 1, 16 do
                                task.wait(0.05)
                                if not (k.hrp.Parent and hrp.Parent) then break end
                                local kp1 = k.hrp.Position
                                mx = math.max(mx, Vector3.new(kp1.X - kp0.X, 0, kp1.Z - kp0.Z).Magnitude)
                                mn = math.min(mn, (hrp.Position - kp1).Magnitude)
                            end
                            plog("UKUR", id, ("| jarak awal %.1f | killer maju maks %.1f | jarak terdekat ke kita %.1f (0.8 dtk)"):format(d0m, mx, mn))
                        end)
                    end
                end
                if lwhy then why = lwhy
                else
                    local ok, w = targetsUs(k, hrp)
                    if not ok then why = w
                    else
                        local near = (not known) and nearInteract(k, toUs)
                        if near then why = "killer lagi ngerjain " .. near end
                    end
                end
            end
            if why then
                P.why, P.whyT = why, os.clock()
                if known then P.whyK, P.whyKT = why, os.clock() plog("SKIP anim", id, "|", why) end
                return
            end
            if outside then
                watchSwing(k, tr, id, nowT, k.hrp.Position, ("ayunan mulai di luar zona (%.0fm > %.0fm), dipantau sampai masuk zona"):format(d, reach))
                return
            end
            local reason = known and "ayunan" or "ayunan (tebakan)"
            local function evalFire()
                local P2 = S.parry
                if not (running and P2.on and k.hrp.Parent) then return end
                local c2 = lp.Character
                local h2 = c2 and c2:FindFirstChild("HumanoidRootPart")
                if not h2 then return end
                local ok2, d2, dot2 = willHit(k, h2, HIT_T - EVAL_DELAY, id)
                P2.lastEval = {id = id, t = os.clock(), d = d2, dot = dot2}
                plog("EVAL anim", id, ("| d_prediksi %.1f (range %.1f) | dot %.2f (min %.2f) | jarak skrg %.1f | ->"):format(d2, kZone(k), dot2, P2.hitDot, (h2.Position - k.hrp.Position).Magnitude), (ok2 or not P2.hitOnly) and "TEMBAK" or "SKIP (ga bakal kena)")
                if P2.rayGate then
                    local offv = h2.Position - k.hrp.Position
                    local closing2 = 0
                    if offv.Magnitude > 0.01 then
                        closing2 = (k.hrp.AssemblyLinearVelocity - h2.AssemblyLinearVelocity):Dot(offv.Unit)
                    end
                    local miss, along = rayMiss(k, h2.Position)
                    local bad = miss > P2.rayTol and closing2 < P2.closeMin and d2 > P2.rayMinD
                    local cs = P2.inClose and P2.inClose[k.char]
                    local bl = Vector3.new(k.hrp.CFrame.LookVector.X, 0, k.hrp.CFrame.LookVector.Z)
                    local tu = Vector3.new(offv.X, 0, offv.Z)
                    local bodyDot = (bl.Magnitude > 0.1 and tu.Magnitude > 0.1) and bl.Unit:Dot(tu.Unit) or -1
                    plog("RAYGATE", id, (" | garis meleset %.1fm (toleransi %.1f) | sepanjang garis %.1fm | badan dot %.2f | closing %.1f (min %.1f) | di <=4m sejak %s | ->"):format(miss, P2.rayTol, along, bodyDot, closing2, P2.closeMin, cs and ("%.2fs"):format(os.clock() - cs) or "-"), bad and "SKIP" or "ok")
                    if bad then
                        P2.why, P2.whyT = (" garis bidik killer meleset %.1fm dari kita (toleransi %.1f)"):format(miss, P2.rayTol), os.clock()
                        P2.whyK, P2.whyKT = P2.why, P2.whyT
                        return
                    end
                elseif P2.aimGate then
                    local offv = h2.Position - k.hrp.Position
                    local closing2 = 0
                    if offv.Magnitude > 0.01 then
                        closing2 = (k.hrp.AssemblyLinearVelocity - h2.AssemblyLinearVelocity):Dot(offv.Unit)
                    end
                    local bad = dot2 < P2.aimMin and d2 > 2.5 and closing2 < P2.closeMin
                    local cs = P2.inClose and P2.inClose[k.char]
                    plog("AIMGATE", id, (" | dot %.2f (min %.2f) | closing %.1f (min %.1f) | d_prediksi %.1f | di <=4m sejak %s | ->"):format(dot2, P2.aimMin, closing2, P2.closeMin, d2, cs and ("%.2fs"):format(os.clock() - cs) or "-"), bad and "SKIP" or "ok")
                    if bad then
                        P2.why, P2.whyT = (" ayunan ga ngadep kita (dot %.2f, closing %.1f)"):format(dot2, closing2), os.clock()
                        P2.whyK, P2.whyKT = P2.why, P2.whyT
                        return
                    end
                end
                if P2.baitCheck and dot2 < P2.swingDot and d2 > 2 then
                    P2.why, P2.whyT = (" arah kamera killer dot %.2f < min %.2f"):format(dot2, P2.swingDot), os.clock()
                    P2.whyK, P2.whyKT = P2.why, P2.whyT
                    plog("SKIP anim", id, ("| arah kamera dot %.2f < min %.2f (anti rege bait jalur ayun) | %.1fm"):format(dot2, P2.swingDot, d2))
                    return
                end
                if P2.baitCheck then
                    local okF, dF, dotF, missF = swingFacing(k, h2)
                    if not okF then
                        local wy = ("killer ga ngadep kita (jalur lunge meleset %.1fm)"):format(missF)
                        if P2.late then
                            watchSwing(k, tr, id, nowT, k.hrp.Position, wy .. ", dipantau")
                        else
                            P2.why, P2.whyT = wy, os.clock()
                            P2.whyK, P2.whyKT = wy, P2.whyT
                            plog("SKIP anim", id, "|", wy)
                        end
                        return
                    end
                end
                if P2.hitOnly and not ok2 then
                    P2.why, P2.whyT = ("ayunan diprediksi meleset (d %.1f > %.1f / dot %.2f)"):format(d2, kZone(k), dot2), os.clock()
                    P2.whyK, P2.whyKT = P2.why, P2.whyT
                    return
                end
                local lg = idLag[id]
                local lagD = lagPredict(id, d2)
                if (lg and lg.n >= 2) or lagD then
                    local png = 0
                    pcall(function() png = lp:GetNetworkPing() end)
                    png = math.min(png, 0.25)
                    local avg, need = lagD or (lg.sum / lg.n), png + startupEst()
                    if P2.lateSkip and avg < need then
                        P2.why, P2.whyT = ("serangan pasti telat (jeda %.2fs < latensi parry %.2fs)"):format(avg, need), os.clock()
                        P2.whyK, P2.whyKT = P2.why, P2.whyT
                        plog("SKIP anim", id, "| pasti telat: jeda anim->hit", (lagD and "(prediksi @ %.1fm)" or "(rata2)"):format(d2), ("%.3fs"):format(avg), "< latensi parry", ("%.3fs"):format(need), "| dagger dihemat biar ga kena cooldown 60 dtk")
                        return
                    end
                end
                fireDelayed(reason, k, id, holdDelay(k, id, d2, nowT), baitChk(k, tr, nowT))
            end
            if EVAL_DELAY > 0 then task.delay(EVAL_DELAY, evalFire) else evalFire() end
        end))
    end
    local hits, watched = {}, setmetatable({}, {__mode = "k"})
    local function watchHum(hum, mine)
        if watched[hum] then return end
        watched[hum] = true
        local last = hum.Health
        track(hum.HealthChanged:Connect(function(h)
            local drop = h < last - 0.5
            last = h
            if not drop then return end
            S.parry.lastHitT = os.clock()
            local vh = hum.Parent and hum.Parent:FindFirstChild("HumanoidRootPart")
            if not vh then return end
            local now = os.clock()
            local best
            for i = 1, #recent do
                local e = recent[i]
                local dt = now - e.t
                if dt <= 0.6 and dt >= 0.03 and (vh.Position - e.pos).Magnitude <= 22 then
                    if not best or (e.swing and not best.swing) then best = e end
                end
            end
            if mine then
                local rl, seenR = {}, {}
                for i = 1, #recent do
                    local e = recent[i]
                    if now - e.t <= 1.2 and not seenR[e.id] then seenR[e.id] = true rl[#rl + 1] = ("%s(-%.2fs)"):format(e.id, now - e.t) end
                end
                plog("RECENT anim <= 1.2s sebelum hit:", #rl > 0 and table.concat(rl, ", ") or "-")
                local Ee = S.parry.early
                if Ee and not Ee.cal and now - Ee.t > 0.05 and now - Ee.t < 1.5 then
                    Ee.cal = true
                    local ks = S.parry.earlyKs
                    if not ks then ks = {} S.parry.earlyKs = ks end
                    local oldK = ks[Ee.id] or EARLY_ANIMS[Ee.id] or 0.04
                    local obs = (now - Ee.t) / math.max(Ee.d, 1)
                    ks[Ee.id] = math.min(0.12, math.max(0.015, oldK * 0.6 + obs * 0.4))
                    plog("KALIBRASI ancang->hit", Ee.id, ("| %.2fs @ %.1fm | K %.3f -> %.3f"):format(now - Ee.t, Ee.d, oldK, ks[Ee.id]))
                end
                plog("HIT KITA | HP", ("%.0f/%.0f"):format(hum.Health, hum.MaxHealth), "| anim", best and best.id or "?", "| Parry", tostring(hum.Parent and hum.Parent:GetAttribute("Parry")), "| sejak FIRE", S.parry.firedT and ("%.3fs"):format(now - S.parry.firedT) or "-")
                local ls = S.parry.lastSkip
                if ls and (not best or ls.id == best.id) and now - ls.t <= 0.8 and ls.d > (idReach[ls.id] or S.parry.dist) then
                    local old = idReach[ls.id] or S.parry.dist
                    idReach[ls.id] = math.min(ls.d + 1.5, 22)
                    plog("KALIBRASI per-anim", ls.id, "| reach", ("%.1f -> %.1f"):format(old, idReach[ls.id]))
                    saveP()
                    notify("Auto parry: kalibrasi", "jangkauan serangan itu dilebarin dari hit tadi")
                    S.parry.lastSkip = nil
                end
                local pd = S.parry.pending
                if pd and not pd.done and now - pd.t <= 0.8 then
                    pd.pierced, pd.pid = true, best and best.id
                    resolvePending(pd)
                end
                local Pd = S.parry
                if Pd.on and now - (Pd.hitNotifT or 0) > 1.5 then
                    local nearK = best ~= nil
                    if not nearK then
                        for _, kk in ipairs(getKillers()) do
                            if kk.hrp.Parent and (kk.hrp.Position - vh.Position).Magnitude <= 25 then nearK = true break end
                        end
                    end
                    if nearK then
                        local since = Pd.firedT and (now - Pd.firedT) or nil
                        local why
                        local keepRes = false
                        if since and since <= 1.0 then
                            if since < 0.25 then why = ("TELAT: parry ditembak %.2fs sebelum hit (parry belum nyala / anim killer telat kebaca)"):format(since)
                            else why = ("tembus: parry ditembak %.2fs sebelum hit"):format(since) keepRes = true end
                        elseif (Pd.whyK and now - (Pd.whyKT or 0) < 1.5) or (Pd.nfWhy and now - (Pd.nfT or 0) < 1.5) then
                            local wOK = Pd.whyK and now - (Pd.whyKT or 0) < 1.5
                            local nOK = Pd.nfWhy and now - (Pd.nfT or 0) < 1.5
                            if nOK and (not wOK or (Pd.nfT or 0) >= (Pd.whyKT or 0)) then why = "ga bisa nembak: " .. tostring(Pd.nfWhy)
                            else why = "di-skip: " .. Pd.whyK end
                        else why = "ga ada anim serang ke-detect (anim belum dikenal?)" end
                        Pd.hitNotifT = now
                        if not keepRes then Pd.res, Pd.resT = "KENA HIT, " .. why, now end
                        plog("HIT DIAG |", why)
                        if Pd.notifFail ~= false then notify("Parry gagal", pubWhy(why)) end
                    end
                end
            end
            -- jeda anim -> hit: sampel dari hit ke siapa pun (survivor lain nambah data), cuma anim serangan yang dikenal / kelihatan ayunan
            if best and best.id and not NOT_SWING[best.id] and (best.swing or ATTACK_ANIMS[best.id] or learned[best.id]) then
                local lagS = now - best.t
                if lagS >= 0.05 and lagS < 1 then
                    local distS = (vh.Position - best.pos).Magnitude
                    local lg = idLag[best.id]
                    if not lg then lg = {n = 0, sum = 0} idLag[best.id] = lg end
                    if lg.n >= 20 then lg.sum = lg.sum * (lg.n - 1) / lg.n lg.n = lg.n - 1 end
                    lg.n, lg.sum = lg.n + 1, lg.sum + lagS
                    lagAdd(best.id, distS, lagS)
                    lagAdd("*", distS, lagS)
                    plog("LAG belajar", best.id, ("| %.1fm | %.3fs | %s"):format(distS, lagS, mine and "kita" or "survivor lain"))
                    saveP()
                end
            end
            if best and S.parry.learn and not (learned[best.id] or ATTACK_ANIMS[best.id]) then
                hits[best.id] = (hits[best.id] or 0) + 1
                if best.swing or hits[best.id] >= 2 then addLearn(best.id, mine and "hit kita" or "hit survivor lain") end
            end
        end))
    end
    local function watchAll()
        for _, pl in ipairs(Players:GetPlayers()) do
            local hum = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
            if hum and roleOf(pl) ~= "killer" then watchHum(hum, pl == lp) end
        end
    end
    local function parryTick()
        local P = S.parry
        if not (running and (P.on or P.aggr)) then render("Status: OFF") return end
        if not S.awake("dagger") then render("Status: tidur (bukan dagger / lagi killer)") return end
        local ks = getKillers()
        for _, k in ipairs(ks) do hookKiller(k) end
        watchAll()
        watchParryAttr()
        local ch, hum, hrp = ready()
        if not ch then render("Status: " .. hum) return end
        local ping = 0
        pcall(function() ping = lp:GetNetworkPing() end)
        local nd, nkk = math.huge, nil
        for _, k in ipairs(ks) do
            local off = hrp.Position - k.hrp.Position
            local d = off.Magnitude
            if d > 0 then
                if d < nd then nd, nkk = d, k end
                if P.aggr and d <= P.dist * 1.6 and k.char:GetAttribute("IsChasing") and k.char:GetAttribute("ChaseTargetUserId") == lp.UserId then
                    local u = off.Unit
                    local closing = (k.hrp.AssemblyLinearVelocity - hrp.AssemblyLinearVelocity):Dot(u)
                    if closing > 4 and d / closing <= 0.4 + ping / 2 and targetsUs(k, hrp) and not nearInteract(k, u) then tryFire("predict", k) end
                end
            end
        end
        if P.on then
            local nowC = os.clock()
            P.inClose = P.inClose or setmetatable({}, {__mode = "k"})
            for _, k in ipairs(ks) do
                local dC = (hrp.Position - k.hrp.Position).Magnitude
                if dC <= 4 then
                    if not P.inClose[k.char] then P.inClose[k.char] = nowC end
                elseif dC > 5 then
                    P.inClose[k.char] = nil
                end
            end
        end
        if P.close and P.on then
            local nowP = os.clock()
            if nowP - (P.closeT or 0) > 1.0 and nowP - (P.lastHitT or 0) > 3.0 and nowP - (P.lastAtkT or 0) > 3.0 then
                for _, k in ipairs(ks) do
                    local ck = k.char
                    if ck:GetAttribute("IsChasing") and ck:GetAttribute("ChaseTargetUserId") == lp.UserId
                        and not (ck:GetAttribute("IsCarrying") or ck:GetAttribute("Immobile") or ck:GetAttribute("IsStunned")) then
                        local off = hrp.Position - k.hrp.Position
                        local d = off.Magnitude
                        if d > 0 and d <= P.closeR then
                            local u = off.Unit
                            local closing = (k.hrp.AssemblyLinearVelocity - hrp.AssemblyLinearVelocity):Dot(u)
                            local adot = aimDot(aimOf(k), k.hrp.Position, hrp.Position)
                            if closing > -8 and not nearInteract(k, u) then
                                P.closeT = nowP
                                plog("CLOSE-FIRE", k.char.Name, (" | %.1fm | closing %.1f | dot %.2f | ping %.3f"):format(d, closing, adot, ping))
                                tryFire("dekat", k)
                                break
                            end
                        end
                    end
                end
            end
        end
        if P.pre and P.on then
            local nowP = os.clock()
            if nowP - (P.preT or 0) > 1.0 and nowP - (P.lastHitT or 0) > 1.0 then
                for _, k in ipairs(ks) do
                    local ck = k.char
                    if ck:GetAttribute("IsChasing") and ck:GetAttribute("ChaseTargetUserId") == lp.UserId
                        and not (ck:GetAttribute("IsCarrying") or ck:GetAttribute("Immobile") or ck:GetAttribute("IsStunned")) then
                        local off = hrp.Position - k.hrp.Position
                        local d = off.Magnitude
                        if d > 0 and d <= 12 then
                            local u = off.Unit
                            local closing = (k.hrp.AssemblyLinearVelocity - hrp.AssemblyLinearVelocity):Dot(u)
                            local adot = aimDot(aimOf(k), k.hrp.Position, hrp.Position)
                            if (d <= 5.5 or (closing > 3 and d / closing <= 0.35 + ping)) and adot >= 0.5 and not nearInteract(k, u) then
                                P.preT = nowP
                                plog("PRE-FIRE", k.char.Name, ("| %.1fm | closing %.1f | dot %.2f | ping %.3f"):format(d, closing, adot, ping))
                                tryFire("preemptive", k)
                                break
                            end
                        end
                    end
                end
            end
        end
        local lgS = ""
        if P.lunge and nkk then
            local lgL = lungeLen(nkk)
            lgS = lgL and (" | lunge %.1fm"):format(lgL) or " | lunge ? (pakai zona lama)"
        end
        if P.order and P.rank and os.clock() - (P.rankT or 0) < 3 then lgS = lgS .. (" | urutan #%d/%d"):format(P.rank.i, P.rank.n) end
        if P.circle and P.ringWhy then lgS = lgS .. " | zona mati: " .. P.ringWhy end
        render(nd < math.huge and ("Status: siap | killer terdekat %.0fm%s%s"):format(nd, (P.match and nkk) and (" (" .. killerKey(nkk) .. ")") or "", lgS) or "Status: siap | ga ada killer")
    end
    task.spawn(function()
        while running do
            local t0 = RS.prof.on and os.clock()
            pcall(parryTick)
            if t0 then RS.prof.add("parryTick", t0) end
            task.wait(0.05)
        end
    end)
    local RING_MAX, DASH_W, DASH_H = 64, 0.3, 0.12
    local ring = {folder = nil, pool = {}, act = {}, cfs = {}, n = 0, len = 0, a = 0, hot = 0,
        near = false, inZone = false, spin = 0, tr = -1, col = nil, err = 0}
    -- Bangun (atau bangun ulang) folder + pool. Dipanggil lagi otomatis kalau game ngehapus (Destroy) folder/part-nya
    -- (mis. pas ganti match / ganti kamera), karena part yang udah di-Destroy ga bisa dipakai lagi -> dulu zona ilang selamanya habis match pertama.
    local function ringBuild()
        local old = ring.folder
        ring.folder = Instance.new("Folder")
        ring.folder.Name = tostring(math.random(1000000, 9999999))
        S.parryCircle = ring.folder
        ring.pool, ring.act, ring.cfs = {}, {}, {}
        ring.n, ring.len, ring.tr, ring.col = 0, 0, -1, nil
        for i = 1, RING_MAX do
            local p = Instance.new("Part")
            p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
            p.Material = Enum.Material.Neon
            p.Transparency = 1
            p.Size = Vector3.new(1, DASH_H, DASH_W)
            ring.pool[i] = p
        end
        if old then pcall(function() old:Destroy() end) end
    end
    ringBuild()
    local function ringCount(n)
        ring.n, ring.len, ring.tr, ring.col = n, 0, -1, nil
        ring.act, ring.cfs = {}, {}
        for i = 1, RING_MAX do
            local p = ring.pool[i]
            if i <= n then
                ring.act[i] = p
                if not pcall(function() p.Parent = ring.folder end) then ringBuild() return false end
            else
                pcall(function() p.Parent = nil end)
            end
        end
        return true
    end
    local ringKs, ringT, ringSelfK = {}, 0, false
    -- circle is visual only: radius = zona nearest killer (dist + BonusDist), auto parry hitung sendiri lewat kZone()
    track(RS.RenderStepped:Connect(function(dt)
        local okR, errR = pcall(function()
            local P = S.parry
            local ch = lp.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local cam = workspace.CurrentCamera
            if not (hrp and hum and cam) then
                ring.a = 0
                if ring.folder.Parent then ring.folder.Parent = nil end
                return
            end
            local r = P.circR or P.dist
            local want = false
            local now0 = os.clock()
            if P.circle and now0 - ringT > 0.12 then
                ringT = now0
                ringSelfK = roleOf(lp) == "killer"
                ringKs = getKillers()
            end
            -- flag lobby cuma dipercaya kalau emang ga ada killer (flag-nya bisa nyangkut di awal match kedua)
            local lobbyHide = S.lobby and #ringKs == 0
            local gate = P.circle and not lobbyHide and hum.Health > 0 and S.awake("dagger")
            P.ringWhy = (P.circle and not gate) and (lobbyHide and "lobby" or (hum.Health <= 0 and "mati" or "item bukan dagger")) or nil
            if gate then
                if not ringSelfK then
                    local nd, p0, nk = math.huge, hrp.Position, nil
                    for _, k in ipairs(ringKs) do
                        if k.char ~= ch and k.hrp.Parent then
                            local d = (k.hrp.Position - p0).Magnitude
                            if d < nd then nd, nk = d, k end
                        end
                    end
                    if nk and not P.circR then r = kZone(nk) end
                    local show = P.circShow or 60
                    ring.near = nd <= r + (ring.near and show + 4 or show)
                    ring.inZone = nd <= r
                    want = ring.near or show >= 60
                end
            else
                ring.near, ring.inZone = false, false
            end
            local target = want and 1 or 0
            if ring.a ~= target then
                ring.a = ring.a + (target - ring.a) * math.min(1, dt * (want and 10 or 7))
                if math.abs(target - ring.a) < 0.01 then ring.a = target end
            end
            if ring.a <= 0 then
                if ring.folder.Parent then ring.folder.Parent = nil end
                return
            end
            if ring.folder.Parent ~= cam then
                if not pcall(function() ring.folder.Parent = cam end) then ringBuild() return end
            end
            local n = math.clamp(math.floor(r * 2.6 + 0.5), 20, RING_MAX)
            if n ~= ring.n or (ring.act[1] and ring.act[1].Parent ~= ring.folder) then
                if not ringCount(n) then return end
            end
            local act, cfs = ring.act, ring.cfs
            ring.hot = ring.hot + ((ring.inZone and want) and 1 - ring.hot or -ring.hot) * math.min(1, dt * 8)
            local e = ring.a * ring.a * (3 - 2 * ring.a)
            local tr = 1 - (1 - (0.3 - 0.22 * ring.hot)) * e
            if math.abs(tr - ring.tr) > 0.004 then
                ring.tr = tr
                for i = 1, n do act[i].Transparency = tr end
            end
            if P.color ~= ring.col then
                ring.col = P.color
                for i = 1, n do act[i].Color = P.color end
            end
            local step = 2 * math.pi / n
            local len = 2 * r * math.sin(step * 0.55 / 2)
            if math.abs(len - ring.len) > 0.005 then
                ring.len = len
                local sz = Vector3.new(len, DASH_H, DASH_W)
                for i = 1, n do act[i].Size = sz end
            end
            ring.spin = (ring.spin + dt * 0.3) % (2 * math.pi)
            local c = hrp.Position - Vector3.new(0, hrp.Size.Y / 2 + hum.HipHeight - 0.2, 0)
            for i = 1, n do
                local ang = ring.spin + (i - 1) * step
                local s, co = math.sin(ang), math.cos(ang)
                -- X axis = tangent, Y = up, so each dash lies flat along the ring
                cfs[i] = CFrame.fromMatrix(Vector3.new(c.X + co * r, c.Y, c.Z + s * r), Vector3.new(-s, 0, co), Vector3.yAxis)
            end
            if not pcall(workspace.BulkMoveTo, workspace, act, cfs, Enum.BulkMoveMode.FireCFrameChanged) then
                for i = 1, n do act[i].CFrame = cfs[i] end
            end
        end)
        if okR then
            ring.err = 0
        else
            ring.err = ring.err + 1
            if ring.err >= 3 then ring.err = 0 ringBuild() end -- error berulang: bangun ulang total
            if not ring.warned then
                ring.warned = true
                warn("[jin] garis zona parry error: " .. tostring(errR))
            end
        end
    end))
end parryInit() end
do
    -- Silent aim Twist of Fate: ganti aimDirection milik game (modul), tanpa hook remote
    S.sa = {on = false, radius = 150, maxDist = 150, maxAngle = 180, flat = false, predict = false, circle = true, calls = 0, angleMode = true, free = true, fovAngle = 120, part = "Auto", tracer = true, thick = 2, speed = 800, drop = 0, aimMode = "Pas aiming", lastCall = 0}
    local cSA = tSurv:Group("Silent aim (Twist of Fate)", 1)
    local saLbl = cSA:Label("Status: OFF")
    local pendingTxt
    local function saSay(t) pendingTxt = t end
    -- GUI cuma disentuh dari thread ini (thread game ga punya izin)
    track(RS.Heartbeat:Connect(function()
        if pendingTxt then saLbl.Text = pendingTxt pendingTxt = nil end
    end))

    local saGui = Instance.new("ScreenGui")
    saGui.Name = "JinSAFov"
    saGui.ResetOnSpawn = false
    saGui.IgnoreGuiInset = true
    saGui.DisplayOrder = 999
    attach(saGui)
    track({Disconnect = function() pcall(function() saGui:Destroy() end) end})
    local ring = Instance.new("Frame")
    ring.AnchorPoint = Vector2.new(0.5, 0.5)
    ring.Position = UDim2.new(0.5, 0, 0.5, 0)
    ring.BackgroundTransparency = 1
    ring.Active = false
    pcall(function() ring.Interactable = false end)
    ring.Visible = false
    ring.Parent = saGui
    Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
    local saStroke = Instance.new("UIStroke", ring)
    saStroke.Color = Color3.new(1, 1, 1)
    saStroke.Thickness = 1.5
    saStroke.Transparency = 0.25
    local function updRing()
        ring.Size = UDim2.fromOffset(S.sa.radius * 2, S.sa.radius * 2)
        ring.Visible = S.sa.on and S.sa.circle and not S.sa.angleMode
    end

    cSA:Toggle("SA_On", "Silent aim", false, function(v)
        S.sa.on = v
        if v and S.parry and S.parry.on and Reg.PAR_On then
            Reg.PAR_On.set(false)
            notify("Silent aim", "Auto parry dimatiin (item beda)")
        end
        saSay(v and "ON, nunggu tembakan" or "Status: OFF")
        updRing()
    end)
    cSA:Slider("SA_Radius", "Ukuran lingkaran (px)", 40, 400, 150, 10, function(v) S.sa.radius = v updRing() end)
    cSA:Toggle("SA_Circle", "Tampilkan lingkaran FOV", true, function(v) S.sa.circle = v updRing() end)
    cSA:Slider("SA_Dist", "Jarak max killer", 20, 300, 150, 10, function(v) S.sa.maxDist = v end, "m")
    cSA:Dropdown("SA_Area", "Area bidik", {"Semua arah", "Sudut kamera", "Lingkaran layar"}, "Semua arah", function(v) S.sa.free = v == "Semua arah" S.sa.angleMode = v ~= "Lingkaran layar" updRing() end)
    cSA:Slider("SA_Angle", "Sudut bidik (derajat)", 20, 360, 120, 10, function(v) S.sa.fovAngle = v end)
    cSA:Dropdown("SA_Part", "Bagian bidik", {"Auto", "Badan", "Kepala", "Lengan kanan (lama)"}, "Auto", function(v) S.sa.part = v end)
    cSA.trG = tSurv:Group("Silent aim: tracer", 1) -- field, bukan local baru (batas 200 local per chunk)
    cSA.trG:Toggle("SA_Tracer", "Garis tracer ke killer", true, function(v) S.sa.tracer = v end)
    cSA.trG:Slider("SA_TracerW", "Tebal garis tracer", 1, 6, 2, 1, function(v) S.sa.thick = v end)
    local aimLbl, startAimLearn -- grup "Pistol kalibrasi" dihapus (rekam tombol aim, speed, gravitasi): aimLbl tetap nil, startAimLearn tetap kepake internal
    cSA.trG:Dropdown("SA_TracerMode", "Tracer muncul", {"Pas aiming", "Selalu"}, "Pas aiming", function(v) S.sa.aimMode = v end)

    local function dot3(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
    local saRay = RaycastParams.new()
    saRay.FilterType = Enum.RaycastFilterType.Exclude
    -- true kalau ga ada tembok/objek (bukan karakter) di antara origin dan pos
    local function rayClear(origin, pos)
        local ex = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then ex[#ex + 1] = p.Character end
        end
        saRay.FilterDescendantsInstances = ex
        saRay.IgnoreWater = true
        -- meniru piercingBlockcast di TwistoffateEffects: blockcast 0.5, part tembus pandang (Transparency > 0.01, selain HRP) ga dianggap tembok
        local from, vec = origin, pos - origin
        for _ = 1, 10 do
            if vec.Magnitude <= 0.01 then return true end
            local dirU = vec.Unit
            local ok, r = pcall(function()
                return workspace:Blockcast(CFrame.new(from, from + dirU), Vector3.new(0.5, 0.5, 0.5), vec, saRay)
            end)
            if not ok then
                ok, r = pcall(function() return workspace:Raycast(from, vec, saRay) end)
                if not ok then return true end
            end
            if not r then return true end
            local inst = r.Instance
            if not (inst.Transparency > 0.01 and inst.Name ~= "HumanoidRootPart") then return false end
            ex[#ex + 1] = inst
            saRay.FilterDescendantsInstances = ex
            local left = vec.Magnitude - r.Distance
            if left <= 0 then return true end
            from = r.Position + dirU * 0.01
            vec = dirU * left
        end
        return true
    end
    local PART_SETS = {
        badan  = {"HumanoidRootPart", "UpperTorso", "Torso"},
        kepala = {"Head"},
        lengan = {"Right Arm", "RightUpperArm", "RightLowerArm", "RightHand"}, -- R6 / R15
        kiri   = {"Left Arm", "LeftUpperArm", "LeftLowerArm", "LeftHand"},
    }
    local function firstPart(char, names)
        for _, n in ipairs(names) do
            local a = char:FindFirstChild(n)
            if a and a:IsA("BasePart") then return a end
        end
    end
    -- Urutan bagian buat mode Auto menurut posisi penembak relatif ke killer (pakai arah hadap HRP killer):
    -- dari depan/belakang = badan lalu kepala, dari sisi kanan killer = lengan kanan dulu, dari sisi kiri = lengan kiri dulu.
    local function sideKeys(khrp, origin)
        if not (khrp and origin) then return {"badan", "kepala", "lengan"} end
        local rel = khrp.CFrame:PointToObjectSpace(origin)
        local ang = math.deg(math.atan2(rel.X, -rel.Z)) -- 0 = depan killer, +90 = kanan killer
        if ang > 45 and ang <= 135 then return {"lengan", "badan", "kepala"} end
        if ang < -45 and ang >= -135 then return {"kiri", "badan", "kepala"} end
        return {"badan", "kepala"}
    end
    -- return part, nama bagian. Auto = urutan dari sideKeys, ambil yang pertama ga ketutup dari asal peluru (kalau semua ketutup: badan)
    local function aimPart(char, hrp, origin)
        local mode = S.sa.part
        if mode == "Badan" then return firstPart(char, PART_SETS.badan) or hrp, "badan" end
        if mode == "Kepala" then return firstPart(char, PART_SETS.kepala) or hrp, "kepala" end
        if mode == "Lengan kanan (lama)" then return firstPart(char, PART_SETS.lengan) or hrp, "lengan" end
        for _, key in ipairs(sideKeys(hrp, origin)) do
            local pt = firstPart(char, PART_SETS[key])
            if pt and (not origin or rayClear(origin, pt.Position)) then return pt, key end
        end
        return firstPart(char, PART_SETS.badan) or hrp, "badan"
    end
    local function muzzleInst()
        local ch = lp.Character
        local tof = ch and ch:FindFirstChild("Twist of Fate")
        local arm = tof and tof:FindFirstChild("Right Arm")
        local gun
        if arm then
            for _, c in ipairs(arm:GetChildren()) do
                if c:IsA("Model") then gun = c break end
            end
        end
        gun = gun or (ch and ch:FindFirstChild("gun", true))
        if not gun then return nil end
        for _, n in ipairs({"SmokePart", "barrel"}) do
            local p = gun:FindFirstChild(n, true)
            if p and p:IsA("BasePart") then return p end
        end
        return gun
    end
    local function instPos(i)
        if not i then return nil end
        if i:IsA("BasePart") then return i.Position end
        local ok, pos = pcall(function() return i:GetPivot().Position end)
        return ok and pos or nil
    end
    local function muzzlePos() return instPos(muzzleInst()) end
    -- arah tembak buat kecepatan `speed` + gravitasi G (stud/dtk^2), sudut rendah. G = 0 -> lurus.
    -- return arah, waktu terbang, reach (false = kejauhan, dipakai sudut jangkauan maksimal)
    local function ballistic(origin, pos, speed, G)
        local d = pos - origin
        local dh = Vector3.new(d.X, 0, d.Z)
        local D = dh.Magnitude
        if G < 1e-3 or D < 0.01 then
            if d.Magnitude < 0.01 then return nil end
            return d.Unit, math.max(0.04, d.Magnitude / speed), true
        end
        local v2 = speed * speed
        local disc = v2 * v2 - G * (G * D * D + 2 * d.Y * v2)
        local th = math.atan((v2 - math.sqrt(math.max(disc, 0))) / (G * D))
        local dir = (dh / D) * math.cos(th) + Vector3.new(0, math.sin(th), 0)
        return dir, math.max(0.04, D / (speed * math.cos(th))), disc >= 0
    end
    S.ballistic = ballistic
    local function leadPoint(part, origin)
        local hrp = part.Parent and part.Parent:FindFirstChild("HumanoidRootPart")
        local v = hrp and hrp.AssemblyLinearVelocity or Vector3.zero
        local pos = part.Position
        if v.Magnitude < 1 then return pos end
        local t = (pos - origin).Magnitude / S.sa.speed
        local p = pos
        for _ = 1, 3 do
            p = pos + v * t
            t = (p - origin).Magnitude / S.sa.speed
        end
        return p
    end
    -- true kalau part masuk area bidik; angka kedua = jarak ke tengah (px atau derajat), dipakai buat milih yang paling dekat
    local function inAim(cam, part, c)
        if S.sa.free then
            -- semua arah: ga perlu ada di layar/pandangan, yang paling dekat dipilih
            return true, (part.Position - cam.CFrame.Position).Magnitude
        end
        if S.sa.angleMode then
            local dir = part.Position - cam.CFrame.Position
            if dir.Magnitude < 0.1 then return true, 0 end
            local a = math.deg(math.acos(math.clamp(dot3(cam.CFrame.LookVector, dir.Unit), -1, 1)))
            return a <= S.sa.fovAngle / 2, a
        end
        local v, on = cam:WorldToViewportPoint(part.Position)
        if not (on and v.Z > 0) then return false end
        local d = (Vector2.new(v.X, v.Y) - c).Magnitude
        return d <= S.sa.radius, d
    end
    -- killer asli: Team "Killer" / atribut IsKiller, Role (sama kayak yang dipakai game).
    -- getKillers() itu nebak longgar dari nama atribut apa aja, makanya survivor kadang ikut kebaca killer.
    -- Deteksi longgar cuma jadi cadangan kalau yang ketat ga nemu siapa-siapa.
    local function isKillerStrict(p)
        if p.Team then
            local t = p.Team.Name:lower()
            if t:find("survivor", 1, true) then return false end
            if t:find("killer", 1, true) or t:find("slasher", 1, true) then return true end
        end
        local ch = p.Character
        if ch and (ch:GetAttribute("IsKiller") == true or ch:GetAttribute("Role") == "Killer") then return true end
        return p:GetAttribute("IsKiller") == true or p:GetAttribute("Role") == "Killer"
    end
    local function strictKillers()
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            local kc = p.Character
            local kh = kc and kc:FindFirstChild("HumanoidRootPart")
            if kh and isKillerStrict(p) then list[#list + 1] = {char = kc, hrp = kh} end
        end
        if #list > 0 then return list end
        return getKillers()
    end
    S.strictKillers = strictKillers
    -- killer harus ada di area bidik (sudut kamera atau lingkaran layar); yang paling dekat tengah dipilih
    -- return part, {key, clear} atau nil, alasan
    local function pickTarget(origin)
        local cam = workspace.CurrentCamera
        local myCh = lp.Character
        local myHrp = myCh and myCh:FindFirstChild("HumanoidRootPart")
        if not (cam and myHrp) then return nil, "kamera/karakter ga ada" end
        origin = origin or myHrp.Position
        local c = cam.ViewportSize / 2
        local best, bestD, bestKey, any = nil, nil, nil, false
        for _, k in ipairs(strictKillers()) do
            if k.char ~= myCh then
                any = true
                local part, key = aimPart(k.char, k.hrp, origin)
                if (part.Position - myHrp.Position).Magnitude <= S.sa.maxDist then
                    local ok, d = inAim(cam, part, c)
                    if ok and (not bestD or d < bestD) then best, bestD, bestKey = part, d, key end
                end
            end
        end
        if not best then return nil, any and "killer di luar area bidik/jarak" or "killer ga kedeteksi" end
        return best, {key = bestKey, clear = rayClear(origin, best.Position)}
    end
    -- Asal peluru di game (TwistoffateEffects.own / aimDirection): BUKAN moncong pistol, tapi titik 0.7 kanan, 1.373 atas, 2.5 depan
    -- HumanoidRootPart, ditarik mundur kalau ada tembok (safeOrigin: blockcast 0.5). Arah silent aim dihitung dari titik ini.
    local function gameOrigin()
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if not hrp then return nil end
        local from = hrp.Position + Vector3.new(0, 1.373, 0)
        local to = (hrp.CFrame * CFrame.new(0.7, 1.373, -2.5)).Position
        local v = to - from
        if v.Magnitude <= 0 then return to end
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = {ch}
        rp.IgnoreWater = true
        local ok, hit = pcall(function()
            return workspace:Blockcast(CFrame.new(from, to), Vector3.new(0.5, 0.5, 0.5), v, rp)
        end)
        if ok and hit then return hit.Position - v.Unit * 0.5 end
        return to
    end
    local function computeDir()
        local origin = gameOrigin() or muzzlePos()
        if not origin then
            local h = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
            origin = h and h.Position
        end
        if not origin then return nil, nil, "asal arah ga ketemu" end
        local part, info = pickTarget(origin)
        if not part then return nil, nil, info end
        local d
        if S.sa.drop > 0 and not S.sa.flat then
            -- peluru melengkung: sudut dihitung dari kecepatan + gravitasi, target diprediksi di titik jatuh (gerak horizontal aja)
            local hrp = part.Parent and part.Parent:FindFirstChild("HumanoidRootPart")
            local v = (S.sa.predict and hrp) and hrp.AssemblyLinearVelocity or Vector3.zero
            v = Vector3.new(v.X, 0, v.Z)
            local speed, G = S.sa.speed, workspace.Gravity * S.sa.drop
            local t = (part.Position - origin).Magnitude / speed
            local dir
            for _ = 1, 4 do
                dir, t = ballistic(origin, part.Position + v * t, speed, G)
                if not dir then return nil, nil, "arah ga kehitung" end
            end
            d = dir
        else
            local tp = S.sa.predict and leadPoint(part, origin) or part.Position
            d = tp - origin
            if S.sa.flat then d = Vector3.new(d.X, 0, d.Z) end
        end
        if d.Magnitude < 0.01 then return nil, nil, "arah nol" end
        local nm = part.Parent and part.Parent.Name or "?"
        return d.Unit, nm .. " [" .. info.key .. (info.clear and ", ga ketutup" or ", ketutup") .. "]", nil
    end

    -- ===== deteksi lagi aiming (buat tracer): tombol aim direkam sekali, terus dilacak ditahan/lepas =====
    local AFILE = JH.dir("config") .. "pistolaim.txt"
    local aimLearn, aimLearning, aimDown = nil, false, {}
    if isfile and readfile then
        local okF, has = pcall(isfile, AFILE)
        if okF and has then
            local okR, t = pcall(readfile, AFILE)
            if okR and type(t) == "string" and t ~= "" then aimLearn = t end
        end
    end
    if aimLearn and aimLbl then aimLbl.Text = "Tombol aim: " .. aimLearn end
    local function aimPressed(id)
        if aimLearning then
            aimLearning = false
            aimLearn = id
            if writefile then pcall(writefile, AFILE, id) end
            notify("Silent aim", "Tombol aim direkam: " .. id)
            if aimLbl then aimLbl.Text = "Tombol aim: " .. id end
            return
        end
        aimDown[id] = true
    end
    S.onBtn = function(id, down)
        if down then aimPressed(id) else aimDown[id] = nil end
    end
    local function uisId(i)
        local t = i.UserInputType
        if t == Enum.UserInputType.Keyboard or t == Enum.UserInputType.Gamepad1 then return "uis:" .. i.KeyCode.Name end
        if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.MouseButton2 or t == Enum.UserInputType.MouseButton3 then return "uis:" .. t.Name end
        return nil
    end
    track(UIS.InputBegan:Connect(function(i) local id = uisId(i) if id then aimPressed(id) end end))
    track(UIS.InputEnded:Connect(function(i) local id = uisId(i) if id then aimDown[id] = nil end end))
    startAimLearn = function()
        aimLearning = true
        notify("Silent aim", "Sekarang tekan tombol aim pistol sekali")
        if aimLbl then aimLbl.Text = "Tombol aim: nunggu kamu nekan..." end
    end
    S.aimForget = function()
        aimLearn, aimLearning = nil, false
        if delfile then pcall(delfile, AFILE) end
        if aimLbl then aimLbl.Text = "Tombol aim: belum direkam (tracer pakai tebakan)" end
    end
    -- belum direkam: tebak dari atribut karakter yang namanya ada "aim" (true), atau aimDirection baru aja dipanggil game
    local aimAttrT, aimAttrV = 0, false
    local function isAiming()
        if S.sa.aimMode == "Selalu" then return true end
        local ah = S.aimHold
        if ah then
            local ch = lp.Character
            local has = ch ~= nil and ch:FindFirstChild("Twist of Fate") ~= nil
            -- AimHold(false) ga selalu kekirim (mati / pistol dilepas pas lagi aim), jadi status "on" bisa nyangkut
            if ah.on and not has then ah.on = false end
            return ah.on and has
        end
        if aimLearn then return aimDown[aimLearn] == true end
        local now = os.clock()
        if now - aimAttrT > 0.15 then
            aimAttrT, aimAttrV = now, false
            -- HP: tombol Survivor-mob.Controls.Gui-mob.cancelaim (hidden normal) muncul pas lagi aim. Dari scan tombol HP; belum dikonfirmasi pas megang TOF
            pcall(function()
                local g = pg:FindFirstChild("Survivor-mob")
                local gm = g and g:FindFirstChild("Controls")
                gm = gm and gm:FindFirstChild("Gui-mob")
                local ca = gm and gm:FindFirstChild("cancelaim")
                if g and g.Enabled and gm.Visible and ca and ca.Visible then aimAttrV = true end
            end)
            local ch = lp.Character
            if ch then
                for k, v in pairs(ch:GetAttributes()) do
                    if v == true and k:lower():find("aim", 1, true) then aimAttrV = true break end
                end
            end
        end
        if aimAttrV then return true end
        return now - (S.sa.lastCall or 0) < 0.35
    end

    -- Tracer: garis dari moncong pistol ke killer. Ijo = ga ketutup (siap tembak), merah = ketutup tembok/objek.
    -- Muncul cuma kalau killer ada di area bidik + jarak (aturan yang sama kayak silent aim).
    local tracer = Instance.new("Frame")
    tracer.AnchorPoint = Vector2.new(0.5, 0.5)
    tracer.BorderSizePixel = 0
    tracer.BackgroundTransparency = 0.15
    tracer.Active = false
    pcall(function() tracer.Interactable = false end)
    tracer.Visible = false
    tracer.Parent = saGui
    local COL_OK, COL_BLOCK = Color3.fromRGB(0, 255, 80), Color3.fromRGB(255, 50, 50)
    local trPart, trClear, trSrc, trT = nil, false, nil, 0
    track(RS.RenderStepped:Connect(function(dt)
        local cam = workspace.CurrentCamera
        if not (running and S.sa.on and S.sa.tracer and cam and S.awake("tof") and isAiming()) then
            if tracer.Visible then tracer.Visible = false end
            return
        end
        trT = trT + dt
        if trT >= 0.05 then -- pilih target + raycast 20x/dtk, gambar garis tiap frame
            trT = 0
            trSrc = muzzleInst()
            local origin = gameOrigin() or instPos(trSrc)
            if not origin then
                local h = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
                origin = h and h.Position
            end
            trPart = nil
            if origin then
                local ok, part, info = pcall(pickTarget, origin)
                if ok and part and info then trPart, trClear = part, info.clear end
            end
        end
        if not (trPart and trPart.Parent) then tracer.Visible = false return end
        local ev = cam:WorldToViewportPoint(trPart.Position)
        local a
        if trSrc and trSrc.Parent then
            local sp = instPos(trSrc)
            if sp then
                local sv = cam:WorldToViewportPoint(sp)
                if sv.Z > 0 then a = Vector2.new(sv.X, sv.Y) end
            end
        end
        a = a or Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
        local b
        if ev.Z <= 0 then
            -- target di belakang kamera: garis nunjuk ke arahnya sampai dekat tepi layar
            local rel = cam.CFrame:PointToObjectSpace(trPart.Position)
            local v2 = Vector2.new(rel.X, -rel.Y)
            if v2.Magnitude < 1e-3 then v2 = Vector2.new(0, 1) end
            local vs = cam.ViewportSize
            b = vs / 2 + v2.Unit * (math.min(vs.X, vs.Y) * 0.42)
        else
            b = Vector2.new(ev.X, ev.Y)
        end
        local d = b - a
        local len = d.Magnitude
        if len < 2 then tracer.Visible = false return end
        tracer.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
        tracer.Size = UDim2.fromOffset(len, S.sa.thick)
        tracer.Rotation = math.deg(math.atan2(d.Y, d.X))
        tracer.BackgroundColor3 = trClear and COL_OK or COL_BLOCK
        tracer.Visible = true
    end))

    -- pasang ke modul pistol; dicoba terus tiap 2 detik (modul baru ada setelah masuk match / ronde ganti)
    local patched = {}
    local function makeWrapper(orig)
        return function(...)
            S.sa.calls = S.sa.calls + 1
            S.sa.lastCall = os.clock()
            if not (running and S.sa.on and S.awake("tof")) then return orig(...) end
            local r = table.pack(orig(...))
            local okC, d, who, why = pcall(computeDir)
            local o = r[1]
            if okC and d and typeof(o) == "Vector3" and o.Magnitude > 0.01 then
                local ang = math.deg(math.acos(math.clamp(dot3(o, d) / o.Magnitude, -1, 1)))
                if ang <= S.sa.maxAngle then
                    saSay(("Diarahin ke %s (geser %d derajat) [dipanggil %dx]"):format(tostring(who), math.floor(ang), S.sa.calls))
                    return d, table.unpack(r, 2, r.n) -- nilai return lain dari fungsi asli ikut diteruskan
                end
                saSay("Lolos asli: geser " .. math.floor(ang) .. " derajat > batas [dipanggil " .. S.sa.calls .. "x]")
            else
                saSay("Lolos asli: " .. tostring(okC and (why or (typeof(o) == "Vector3" and "arah asli nol" or ("arah asli bukan Vector3: " .. typeof(o)))) or d) .. " [dipanggil " .. S.sa.calls .. "x]")
            end
            return table.unpack(r, 1, r.n)
        end
    end
    local function install()
        local m = game:GetService("ReplicatedStorage"):FindFirstChild("Modules")
        m = m and m:FindFirstChild("Items")
        m = m and m:FindFirstChild("TwistOfFate")
        m = m and m:FindFirstChild("TwistoffateEffects")
        if not m then return false, "modul pistol belum ada (masuk match dulu)" end
        local ok, mod = pcall(require, m)
        if not ok or type(mod) ~= "table" or type(mod.aimDirection) ~= "function" then return false, "aimDirection ga ada" end
        local rec = patched[mod]
        if rec and mod.aimDirection == rec.wrapper then return true end
        local orig = mod.aimDirection
        local w = makeWrapper(orig)
        patched[mod] = {orig = orig, wrapper = w}
        mod.aimDirection = w
        return true, "baru"
    end
    task.spawn(function()
        local was = false
        while running do
            local ok, a, b = pcall(install)
            if ok and a then
                if b == "baru" or not was then
                    saSay(S.sa.on and "ON, nunggu tembakan" or "Status: OFF (modul pistol kepasang)")
                end
                was = true
            else
                was = false
                saSay("Menunggu modul pistol: " .. tostring(ok and b or a))
            end
            task.wait(2)
        end
    end)
    S.saRestore = function()
        for mod, rec in pairs(patched) do
            pcall(function() if mod.aimDirection == rec.wrapper then mod.aimDirection = rec.orig end end)
        end
    end

    -- ===== Crosshair TOF instan: langsung tahap terkecil tanpa nunggu tahan aim =====
    -- Dasar (decompile TwistoffateClient + TwistoffateTuning): tahap = Tuning.stepFor(waktuTembak - waktuMulaiAim),
    -- jadwal crosshair dari STEPS[i].at, dan jam dicek di client: tofRoll < STEPS[tahap].jam (peluru ada) / .empty (kosong).
    -- STEPS[i].at dibuat -1 => crosshair langsung tahap 3 dan tahap yang dikirim ke server = 3.
    -- Ga diubah: tahan minimum sebelum tembak (STEPS[1].at yang disimpan game pas load) dan cooldown tembak.
    -- BELUM TERBUKTI: server nerima tahap 3 tanpa tahan 3 dtk. Label nunjukin hitungan balasan server buat dicek.
    local INS = {mod = nil, saved = nil, shoot = 0, jam = 0}
    local insTxt
    local function insSay(t) insTxt = t end
    cSA.insG = tSurv:Group("Silent aim: crosshair instan", 1)
    local insLbl = cSA.insG:Label("Crosshair instan: OFF")
    track(RS.Heartbeat:Connect(function()
        if insTxt then insLbl.Text = insTxt insTxt = nil end
    end))
    local function tuningMod()
        local m = game:GetService("ReplicatedStorage"):FindFirstChild("Modules")
        m = m and m:FindFirstChild("Items")
        m = m and m:FindFirstChild("TwistOfFate")
        m = m and m:FindFirstChild("TwistoffateTuning")
        if not m then return nil end
        local ok, mod = pcall(require, m)
        if ok and type(mod) == "table" and type(mod.STEPS) == "table" then return mod end
        return nil
    end
    local function insRestore()
        if INS.mod and INS.saved then
            for i, rec in pairs(INS.saved) do
                local st = INS.mod.STEPS[i]
                if st then st.at, st.casual, st.ranked = rec.at, rec.casual, rec.ranked end
            end
        end
        INS.saved = nil
    end
    local function insApply()
        local mod = tuningMod()
        if not mod then return false, "modul Tuning belum ada (masuk match dulu)" end
        if INS.saved and INS.mod == mod then return true end
        insRestore()
        INS.mod, INS.saved = mod, {}
        for i, st in ipairs(mod.STEPS) do
            INS.saved[i] = {at = st.at, casual = st.casual, ranked = st.ranked}
            st.at, st.casual = -1, -1
            if st.ranked ~= nil then st.ranked = -1 end
        end
        return true
    end
    local function insStatus()
        return ("Crosshair instan: ON | balasan server: tembak %d, jam %d"):format(INS.shoot, INS.jam)
    end
    cSA.insG:Toggle("SA_Instant", "Crosshair instan (tahap terkecil)", false, function(v)
        S.sa.instant = v
        if v then
            local ok, why = insApply()
            insSay(ok and insStatus() or ("Crosshair instan: nunggu - " .. tostring(why)))
        else
            insRestore()
            insSay("Crosshair instan: OFF")
        end
    end)
    task.spawn(function()
        while running do
            task.wait(2)
            if S.sa.instant then
                local ok, a, why = pcall(insApply)
                insSay((ok and a) and insStatus() or ("Crosshair instan: nunggu - " .. tostring(ok and why or a)))
            end
        end
    end)
    task.spawn(function()
        local ok, folder = pcall(function()
            return game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 15):WaitForChild("Items", 15):WaitForChild("Twist of Fate", 15)
        end)
        if not (ok and folder) then return end
        local f, j = folder:FindFirstChild("Fire"), folder:FindFirstChild("Jammed")
        if f and f:IsA("RemoteEvent") then
            track(f.OnClientEvent:Connect(function(kind)
                if S.sa.instant and kind == "Shoot" then INS.shoot = INS.shoot + 1 end
            end))
        end
        if j and j:IsA("RemoteEvent") then
            track(j.OnClientEvent:Connect(function(gun)
                local ch = lp.Character
                if S.sa.instant and typeof(gun) == "Instance" and ch and gun:IsDescendantOf(ch) then INS.jam = INS.jam + 1 end
            end))
        end
    end)
    local prevRestore = S.saRestore
    S.saRestore = function()
        pcall(prevRestore)
        pcall(insRestore)
    end
end
xpcall(function()
    -- ===== Fast Vault (diadaptasi dari HANX) =====
    -- Hook SurvivorAnimationsController: _onVaultAnimation (Fast Vault) dan _validateFastVault (Perfect Vault).
    -- Hasil decompile modul (2026-11-26): _onVaultAnimation manggil _validateFastVault(part, sprinting) -> kalau true, tier "fast" dan animasi
    -- RunningVaultAnimation/RunningVaultAnimation2 (lompat parkour) + fastvault:FireServer; kalau false, WalkingVaultAnimation. Keputusan dihitung di client
    -- dari kecepatan/arah/riwayat lari. _isFacingStraightEnough ga pernah dipanggil siapa pun di modul itu, jadi hook-nya dibuang.
    -- Remote Window.fastvault ada (scan 2026-11-25). Server punya jalur VaultReject, jadi server bisa nolak; Perfect Vault versi _validateFastVault belum dites di game.
    local FV = {on = false, perfect = false, hooked = false, mod = nil, remote = nil, wrapV = nil, origV = nil, wrapVal = nil, origVal = nil}
    S.fv = FV
    -- tSurv bisa nil di sebagian executor (limit local/upvalue), jadi cari ulang lewat tabList
    local svTab = tSurv
    if not svTab then
        for _, t in ipairs(tabList) do if t.name == "Survivor" then svTab = t break end end
    end
    if not svTab then error("tab Survivor ga ketemu") end
    local cFV = svTab:Group("Movement", 2)
    local fvLbl = cFV:Label("Status: nunggu modul vault...")
    cFV:Toggle("FV_On", "Fast Vault", false, function(v) FV.on = v end)
    -- Perfect Vault: paksa _validateFastVault = true ("ready") biar game sendiri milih tier fast + animasi lompat parkour, walau lagi diem/jalan
    cFV:Toggle("FV_Perfect", "Perfect Vault (lompat)", false, function(v) FV.perfect = v end)

    task.spawn(function()
        local rs = game:GetService("ReplicatedStorage")
        local ok, mod = pcall(function()
            return require(rs:WaitForChild("Modules", 10):WaitForChild("Survivors", 10):WaitForChild("SurvivorAnimationsController", 10))
        end)
        if not running then return end
        if not ok or type(mod) ~= "table" or type(mod._onVaultAnimation) ~= "function" then
            fvLbl.Text = "Status: modul vault ga ketemu"
            return
        end
        local rem
        pcall(function()
            rem = rs:WaitForChild("Remotes", 10):WaitForChild("Window", 5):WaitForChild("fastvault", 5)
        end)
        FV.mod, FV.remote = mod, rem
        FV.origV = mod._onVaultAnimation
        if type(mod._validateFastVault) == "function" then
            FV.origVal = mod._validateFastVault
            FV.wrapVal = function(self, ...)
                local ok, reason, extra = FV.origVal(self, ...)
                if FV.perfect and not ok then return true, "ready", extra end
                return ok, reason, extra
            end
        end

        FV.wrapV = function(self, part, flag, arg)
            if not (FV.on or FV.perfect) then return FV.origV(self, part, flag, arg) end
            if self.isVaulting then return end
            if self.isSlidingPallet ~= nil then self.isSlidingPallet = false end
            if self.character then
                pcall(function() self.character:SetAttribute("vaultspeed", FV.perfect and 1 or 2.0) end)
            end
            local res = table.pack(pcall(FV.origV, self, part, true, arg))
            if not res[1] then
                if self.character then
                    pcall(function() self.character:SetAttribute("vaultspeed", 1) end)
                end
                return
            end
            task.delay(0.15, function()
                if FV.perfect then return end -- perfect: biarin animasi lompat asli selesai, ga di-cut/teleport
                if not self.isVaulting then return end
                if self.activeVaultTrack then
                    pcall(function() self.activeVaultTrack:Stop() end)
                end
                if self.humanoidRootPart and typeof(part) == "Instance" and part:IsA("BasePart") then
                    pcall(function() self.humanoidRootPart.CFrame = part.CFrame * CFrame.new(0, 2, -1) end)
                end
                if self.VaultCompleteEvent then
                    pcall(function() self.VaultCompleteEvent:FireServer(part, false, arg, self.character) end) -- arg ke-2 asli = false (8/8 di log spy)
                end
                self.isVaulting = false
                if self.humanoid then
                    pcall(function() self.humanoid.AutoRotate = true end)
                end
                if type(self._finishVaultOrSlideSpeed) == "function" then
                    pcall(function() self:_finishVaultOrSlideSpeed(true) end)
                end
                if type(self._checkConditions) == "function" then
                    pcall(function() self:_checkConditions() end)
                end
            end)
            task.delay(1.0, function()
                if self.character then
                    pcall(function() self.character:SetAttribute("vaultspeed", 1) end)
                end
            end)
            return table.unpack(res, 2, res.n)
        end

        mod._onVaultAnimation = FV.wrapV
        if FV.wrapVal then mod._validateFastVault = FV.wrapVal end
        FV.hooked = true
        fvLbl.Text = rem and "Status: siap" or "Status: siap, tapi remote fastvault ga ketemu"
        if not FV.wrapVal then fvLbl.Text = "Status: siap, tapi _validateFastVault ga ketemu (Perfect Vault ga jalan)" end
        -- server punya jalur Commit/Reject buat vault (Remotes.Window.VaultReject). Hitung penolakan pas Fast Vault nyala biar user tau kalau server nolak
        pcall(function()
            local rej = rs.Remotes.Window:FindFirstChild("VaultReject")
            if not rej then return end
            FV.rej, FV.rejT = 0, 0
            track(rej.OnClientEvent:Connect(function()
                if not (FV.on or FV.perfect) then return end
                local now = os.clock()
                if now - FV.rejT > 10 then FV.rej = 0 end
                FV.rejT, FV.rej = now, FV.rej + 1
                if FV.rej == 3 then
                    notify("Fast Vault", "Server nolak vault 3x dalam 10 detik (kemungkinan kena validasi server)")
                    fvLbl.Text = "Status: siap, tapi server nolak vault"
                end
            end))
        end)

        -- dulu: fastvault dikirim tiap 0.5 dtk selama fitur nyala. Log spy: game aslinya cuma ngirim fastvault(player) 1x di tengah vault mode "fast",
        -- ga pernah pakai timer. Spam di luar alur itu dibuang; modul yang di-hook bikin game sendiri yang ngirim pas vault.
    end)

    S.fvRestore = function()
        FV.on, FV.perfect = false, false
        if FV.mod then
            if FV.wrapVal and FV.mod._validateFastVault == FV.wrapVal then FV.mod._validateFastVault = FV.origVal end
            if FV.mod._onVaultAnimation == FV.wrapV then FV.mod._onVaultAnimation = FV.origV end
        end
    end
end, function(e) warn("[jin] Fast Vault gagal dipasang: " .. tostring(e)) end)
end
do
local AL2 = {}
do
    local Terrain = workspace:FindFirstChildOfClass("Terrain")
    local flags = S.al
    local orig = setmetatable({}, {__mode = "k"})
    local held = {sky = {}, surf = {}}
    local charSet = setmetatable({}, {__mode = "k"})
    local gsave = {}
    local sweepId = 0
    local WHITE3 = Color3.new(1, 1, 1)
    local SMOOTH = Enum.Material.SmoothPlastic
    local VEG_GRASS = {"grass", "rumput", "weed", "fern", "flower", "bunga"}
    local VEG_TREE = {"tree", "leaf", "leaves", "foliage", "bush", "pohon", "daun", "palm", "branch", "canopy", "shrub", "hedge"}
    local MATS = {}
    if Terrain then
        for _, m in ipairs(Enum.Material:GetEnumItems()) do
            if m ~= Enum.Material.Air and m ~= Enum.Material.Water then
                local ok = pcall(function() return Terrain:GetMaterialColor(m) end)
                if ok then MATS[#MATS + 1] = m end
            end
        end
    end
    local function anyOn()
        return flags.sky or flags.tex or flags.white or flags.grass or flags.trees or flags.lights or flags.perf
    end
    local function skip(i)
        local p = i
        while p and p ~= workspace do
            if charSet[p] or p == espFolder or p == coneFolder then return true end
            p = p.Parent
        end
        local cam = workspace.CurrentCamera
        return cam ~= nil and i:IsDescendantOf(cam)
    end
    local function save(i, prop)
        local o = orig[i]
        if not o then o = {} orig[i] = o end
        if o[prop] == nil then o[prop] = i[prop] end
    end
    local function nameHas(n, list)
        n = string.lower(n)
        for _, w in ipairs(list) do
            if string.find(n, "%f[%a]" .. w) then return true end
        end
        return false
    end
    local function vegMatch(i, list)
        local p, depth = i, 0
        while p and p ~= workspace and depth < 4 do
            if nameHas(p.Name, list) then return true end
            p = p.Parent
            depth = depth + 1
        end
        return false
    end
    local function applyOne(i)
        if not anyOn() then return end
        local cn = i.ClassName
        if cn == "Sky" or cn == "Atmosphere" or cn == "Clouds" then
            if flags.sky and i.Name ~= "JinBlankSky" then
                held.sky[#held.sky + 1] = {inst = i, parent = i.Parent}
                i.Parent = nil
            end
            return
        end
        if i:IsA("BasePart") then
            if i == Terrain then return end
            if not (flags.white or flags.perf or flags.tex or flags.grass or flags.trees) then return end
            if skip(i) then return end
            if flags.white and (i.Color ~= WHITE3 or i.Material ~= SMOOTH or i.Reflectance ~= 0 or i.MaterialVariant ~= "") then
                save(i, "Color") save(i, "Material") save(i, "Reflectance") save(i, "MaterialVariant")
                i.MaterialVariant = ""
                i.Color = WHITE3
                i.Material = SMOOTH
                i.Reflectance = 0
            end
            local hide = (flags.grass and vegMatch(i, VEG_GRASS)) or (flags.trees and vegMatch(i, VEG_TREE))
            if hide then save(i, "Transparency") i.Transparency = 1 end
            if flags.perf or hide then save(i, "CastShadow") i.CastShadow = false end
            if flags.perf and i:IsA("MeshPart") then
                -- RenderFidelity ga bisa diubah saat jalan untuk mesh bertipe SolidModel (union): engine ngasih warning tiap percobaan (ratusan di console).
                -- Cek hasilnya, catat mesh yang gagal, dan berhenti total setelah 6 kegagalan biar console ga banjir.
                local rf = AL2.rf
                if not rf then rf = {bad = {}, fails = 0} AL2.rf = rf end
                if rf.fails < 6 and i.RenderFidelity ~= Enum.RenderFidelity.Performance then
                    local key = i.MeshId ~= "" and i.MeshId or "?"
                    if not rf.bad[key] then
                        save(i, "RenderFidelity")
                        i.RenderFidelity = Enum.RenderFidelity.Performance
                        if i.RenderFidelity ~= Enum.RenderFidelity.Performance then
                            orig[i].RenderFidelity = nil -- gagal: jangan dicatat buat di-restore (restore juga bakal warning)
                            rf.bad[key] = true
                            rf.fails = rf.fails + 1
                        end
                    end
                end
            end
            if (flags.tex or flags.white) and i:IsA("MeshPart") and i.TextureID ~= "" then
                save(i, "TextureID")
                i.TextureID = ""
            end
        elseif i:IsA("Decal") then
            if (flags.tex or flags.white) and not skip(i) then save(i, "Transparency") i.Transparency = 1 end
        elseif cn == "SurfaceAppearance" then
            if (flags.tex or flags.white) and not skip(i) then
                held.surf[#held.surf + 1] = {inst = i, parent = i.Parent}
                i.Parent = nil
            end
        elseif cn == "SpecialMesh" then
            if (flags.tex or flags.white) and not skip(i) then
                if i.TextureId ~= "" then save(i, "TextureId") i.TextureId = "" end
                if flags.white and i.VertexColor ~= Vector3.new(1, 1, 1) then save(i, "VertexColor") i.VertexColor = Vector3.new(1, 1, 1) end
            end
        elseif cn == "PointLight" or cn == "SpotLight" or cn == "SurfaceLight" then
            if flags.lights and i.Enabled and not skip(i) then save(i, "Enabled") i.Enabled = false end
        end
    end
    local function restoreProps(props, filter)
        local list = {}
        for inst in pairs(orig) do list[#list + 1] = inst end
        task.spawn(function()
            for idx, inst in ipairs(list) do
                local o = orig[inst]
                if o and inst.Parent and (not filter or filter(inst)) then
                    for _, pr in ipairs(props) do
                        if o[pr] ~= nil then
                            pcall(function() inst[pr] = o[pr] end)
                            o[pr] = nil
                        end
                    end
                end
                if idx % 400 == 0 then task.wait() end
            end
        end)
    end
    local function heldRestore(kind)
        local list = held[kind]
        held[kind] = {}
        for _, h in ipairs(list) do
            if h.parent and h.parent.Parent then pcall(function() h.inst.Parent = h.parent end) end
        end
    end
    local function restoreTex()
        restoreProps({"TextureID", "TextureId", "VertexColor"})
        restoreProps({"Transparency"}, function(i) return i:IsA("Decal") end)
        heldRestore("surf")
    end
    local WATER = {"WaterWaveSize", "WaterWaveSpeed", "WaterReflectance"}
    local function applyGlobal()
        if Terrain then
            if flags.grass then
                if gsave.decor == nil then pcall(function() gsave.decor = Terrain.Decoration end) end
                pcall(function() Terrain.Decoration = false end)
                pcall(function() if sethiddenproperty then sethiddenproperty(Terrain, "Decoration", false) end end)
            elseif gsave.decor ~= nil then
                local d = gsave.decor
                gsave.decor = nil
                pcall(function() Terrain.Decoration = d end)
            end
            if flags.white then
                if not gsave.tcol then
                    gsave.tcol = {}
                    for _, m in ipairs(MATS) do pcall(function() gsave.tcol[m] = Terrain:GetMaterialColor(m) end) end
                end
                for _, m in ipairs(MATS) do pcall(function() Terrain:SetMaterialColor(m, WHITE3) end) end
            elseif gsave.tcol then
                local t = gsave.tcol
                gsave.tcol = nil
                for m, c in pairs(t) do pcall(function() Terrain:SetMaterialColor(m, c) end) end
            end
            if flags.white then
                if gsave.wcol == nil then pcall(function() gsave.wcol = Terrain.WaterColor end) end
                pcall(function() Terrain.WaterColor = WHITE3 end)
            elseif gsave.wcol ~= nil then
                local w = gsave.wcol
                gsave.wcol = nil
                pcall(function() Terrain.WaterColor = w end)
            end
            if flags.perf then
                if not gsave.water then
                    gsave.water = {}
                    for _, pr in ipairs(WATER) do pcall(function() gsave.water[pr] = Terrain[pr] end) end
                end
                for _, pr in ipairs(WATER) do pcall(function() Terrain[pr] = 0 end) end
            elseif gsave.water then
                local w = gsave.water
                gsave.water = nil
                for pr, v in pairs(w) do pcall(function() Terrain[pr] = v end) end
            end
        end
        if flags.white then
            if not gsave.lt then
                gsave.lt = {top = Lighting.ColorShift_Top, bot = Lighting.ColorShift_Bottom}
            end
            pcall(function()
                Lighting.ColorShift_Top = Color3.new(0, 0, 0)
                Lighting.ColorShift_Bottom = Color3.new(0, 0, 0)
            end)
        elseif gsave.lt then
            local l = gsave.lt
            gsave.lt = nil
            pcall(function()
                Lighting.ColorShift_Top, Lighting.ColorShift_Bottom = l.top, l.bot
            end)
        end
        if flags.sky then
            if not (gsave.blank and gsave.blank.Parent) then
                pcall(function()
                    local sk = Instance.new("Sky")
                    sk.Name = "JinBlankSky"
                    sk.SkyboxBk, sk.SkyboxDn, sk.SkyboxFt, sk.SkyboxLf, sk.SkyboxRt, sk.SkyboxUp = "", "", "", "", "", ""
                    sk.StarCount = 0
                    sk.CelestialBodiesShown = false
                    sk.Parent = Lighting
                    gsave.blank = sk
                end)
            end
        elseif gsave.blank then
            pcall(function() gsave.blank:Destroy() end)
            gsave.blank = nil
        end
    end
    local function sweepAll()
        sweepId = sweepId + 1
        local my = sweepId
        task.spawn(function()
            for _, i in ipairs(Lighting:GetDescendants()) do pcall(applyOne, i) end
            local list = workspace:GetDescendants()
            for idx, i in ipairs(list) do
                if not running or sweepId ~= my then return end
                pcall(applyOne, i)
                if idx % 400 == 0 then task.wait() end
            end
        end)
    end
    function AL2.set(name, v)
        flags[name] = v and true or false
        if v then
            if name == "perf" then AL2.rf = nil end -- hitung ulang kegagalan RenderFidelity tiap kali dinyalakan
            applyGlobal()
            sweepAll()
            return
        end
        if name == "white" then
            restoreProps({"Color", "Material", "Reflectance", "MaterialVariant"}, function(i) return i:IsA("BasePart") end)
            if not flags.tex then restoreTex() end
        elseif name == "perf" then
            restoreProps({"RenderFidelity"})
            if not (flags.grass or flags.trees) then restoreProps({"CastShadow"}) end
        elseif name == "tex" then
            if not flags.white then restoreTex() end
        elseif name == "grass" or name == "trees" then
            restoreProps({"Transparency"}, function(i) return i:IsA("BasePart") end)
            if not flags.perf then restoreProps({"CastShadow"}) end
        elseif name == "lights" then
            restoreProps({"Enabled"}, function(i) return string.find(i.ClassName, "Light") ~= nil end)
        elseif name == "sky" then
            heldRestore("sky")
        end
        applyGlobal()
        if flags.grass or flags.trees or flags.perf or flags.white or flags.tex or flags.lights then task.delay(1.5, sweepAll) end
    end
    function AL2.restoreAll()
        for _, n in ipairs({"sky", "tex", "white", "grass", "trees", "lights", "perf"}) do
            if flags[n] then AL2.set(n, false) end
        end
        if AL2.fpsChanged and setfpscap then pcall(setfpscap, AL2.fpsOrig or 60) AL2.fpsChanged = false end
    end
    track(workspace.DescendantAdded:Connect(function(i)
        if anyOn() then
            local t0 = RS.prof.on and os.clock()
            pcall(applyOne, i)
            if t0 then RS.prof.add("AntiLag applyOne", t0) end
        end
    end))
    track(Lighting.DescendantAdded:Connect(function(i) if flags.sky then pcall(applyOne, i) end end))
    local function onChar(c)
        charSet[c] = true
        task.defer(function()
            for _, i in ipairs(c:GetDescendants()) do
                local o = orig[i]
                if o then
                    for pr, v in pairs(o) do pcall(function() i[pr] = v end) end
                    orig[i] = nil
                end
            end
        end)
    end
    for _, pl in ipairs(Players:GetPlayers()) do
        track(pl.CharacterAdded:Connect(onChar))
        if pl.Character then charSet[pl.Character] = true end
    end
    track(Players.PlayerAdded:Connect(function(pl) track(pl.CharacterAdded:Connect(onChar)) end))
    task.spawn(function()
        local n = 0
        while running do
            task.wait(2)
            n = n + 1
            if flags.sky then
                for _, c in ipairs(Lighting:GetChildren()) do pcall(applyOne, c) end
                pcall(applyGlobal)
            end
            if n % 4 == 0 and (flags.white or flags.lights) then sweepAll() end
        end
    end)
end
local cView = tMisc:Group("View", 1)
cView:Toggle("FOV_On", "Custom FOV", false, function(v)
    S.fov.on = v
    if not v and S.fov.orig then
        local o = S.fov.orig
        S.fov.orig = nil
        pcall(function() workspace.CurrentCamera.FieldOfView = o end)
    end
end)
cView:Slider("FOV_Val", "FOV", 30, 120, 70, 1, function(v) S.fov.val = v end)
cView:Toggle("AR_On", "Rasio layar custom", false, function(v) S.ar.on = v end)
cView:Slider("AR_Val", "Rasio layar", 0.3, 1.5, 0.75, 0.05, function(v) S.ar.ratio = v end)
cView:Dropdown("AR_Tpl", "Template rasio", {"Pilih template", "Normal (1.00)", "Stretch ringan (0.85)", "4:3 stretch (0.75)", "Stretch sedang (0.65)", "Stretch berat (0.55)", "Gepeng banget (0.45)", "Tinggi / renggang (1.25)"}, "Pilih template", function(v)
    local n = tonumber(string.match(tostring(v), "%(([%d%.]+)%)"))
    local r = Reg["AR_Val"]
    if n and r then r.set(n) end
end)
Reg["AR_Tpl"] = nil
local cLight = tMisc:Group("Fullbright", 1)
cLight:Toggle("FB_On", "Fullbright", false, function(v) S.fb.on = v if v then fbSave() else fbRestore() end end)
cLight:Slider("FB_Bright", "Brightness", 1, 5, 2, 1, function(v) S.fb.bright = v end)
local cAL = tMisc:Group("Anti lag: efek", 2)
local cAM = tMisc:Group("Anti lag: map", 2)
do
    -- Mode hemat lag: satu tap nyalain semua anti lag (efek + map) dan ngurangin beban ESP/cone. Dimatiin = balik ke setelan sebelumnya. Ga disimpan ke config.
    local LITE_IDS = {"AL_Particles", "AL_PostFX", "AL_Shadows", "AL_Quality", "AL_Sky", "AL_Tex", "AL_White", "AL_Grass", "AL_Trees", "AL_Lights", "AL_Perf",
        "ESP_Rate", "ESP_HLMax", "ESP_Outline", "ESP_ObjDist", "ESP_TextDist", "Cone_On"}
    local LITE_SET = {ESP_Rate = 600, ESP_HLMax = 3, ESP_Outline = false, ESP_ObjDist = false, ESP_TextDist = 100, Cone_On = false}
    local saved
    cAL:Toggle("LITE_On", "Mode hemat lag (satu tap)", false, function(v)
        if v then
            if saved then return end
            saved = {}
            for _, id in ipairs(LITE_IDS) do
                local r = Reg[id]
                if r then
                    local old = r.get()
                    saved[id] = old
                    local nv = LITE_SET[id]
                    if nv == nil then nv = true end
                    -- slider yang udah lebih ringan dari target dibiarin
                    if id == "ESP_Rate" and type(old) == "number" and old > nv then nv = old end
                    if id == "ESP_HLMax" and type(old) == "number" and old < nv then nv = old end
                    if id == "ESP_TextDist" and type(old) == "number" and old > 0 and old < nv then nv = old end
                    r.set(nv)
                end
            end
            notify("Mode hemat", "nyala: efek + map diringanin, ESP dikurangin")
        elseif saved then
            for id, val in pairs(saved) do
                local r = Reg[id]
                if r then r.set(val) end
            end
            saved = nil
            notify("Mode hemat", "mati, setelan balik ke sebelumnya")
        end
    end)
    Reg["LITE_On"] = nil
end
cAL:Toggle("AL_Particles", "Matiin partikel / api", false,
    function(v) S.al.particles = v if v then particlesScan() else particlesRestore() end end)
cAL:Toggle("AL_PostFX", "Matiin bloom / blur / DOF", false,
    function(v) S.al.post = v if v then postSweep() else postRestore() end end)
cAL:Toggle("AL_Shadows", "Matiin shadow", false,
    function(v) S.al.shadows = v if v then shadowsSave() else shadowsRestore() end end)
cAL:Toggle("AL_Quality", "Render quality terendah", false, function(v) S.al.quality = v setQuality(v) end)
cAM:Toggle("AL_Sky", "Hapus skybox & awan", false, function(v) AL2.set("sky", v) end)
cAM:Toggle("AL_Tex", "Hapus tekstur", false, function(v) AL2.set("tex", v) end)
cAM:Toggle("AL_White", "Semua putih (non-player)", false, function(v) AL2.set("white", v) end)
cAM:Toggle("AL_Grass", "Hapus rumput", false, function(v) AL2.set("grass", v) end)
cAM:Toggle("AL_Trees", "Hapus pohon & daun", false, function(v) AL2.set("trees", v) end)
cAM:Toggle("AL_Lights", "Matiin lampu", false, function(v) AL2.set("lights", v) end)
cAM:Toggle("AL_Perf", "Ringanin part & air", false, function(v) AL2.set("perf", v) end)
cAL:Slider("AL_FPS", "FPS cap (0 = jangan ubah)", 0, 240, 0, 10, function(v)
    if v > 0 and setfpscap then
        if not AL2.fpsChanged then
            AL2.fpsOrig = nil
            if getfpscap then
                local okc, cur = pcall(getfpscap)
                if okc and type(cur) == "number" and cur > 0 then AL2.fpsOrig = cur end
            end
        end
        AL2.fpsChanged = true
        pcall(setfpscap, v)
    elseif v == 0 and AL2.fpsChanged and setfpscap then
        AL2.fpsChanged = false
        pcall(setfpscap, AL2.fpsOrig or 60)
    end
end)
local AL_IDS = {"AL_Particles", "AL_PostFX", "AL_Shadows", "AL_Quality", "AL_Sky", "AL_Tex", "AL_White", "AL_Grass", "AL_Trees", "AL_Lights", "AL_Perf"}
cAM:Button("Nyalain semua anti lag", function()
    for _, id in ipairs(AL_IDS) do local r = Reg[id] if r then r.set(true) end end
    notify("Anti lag", "Semua nyala")
end)
cAM:Button("Matiin semua anti lag", function()
    for _, id in ipairs(AL_IDS) do local r = Reg[id] if r then r.set(false) end end
    notify("Anti lag", "Semua mati")
end)
do
    -- Silent Veil v5: pakai fisika ASLI tombak Veil (dibaca dari SpearMath hasil dump, bukan hasil ukur/tebakan):
    --   kecepatan = clamp(lama charge * 165, 1, 165) stud/dtk, gravitasi 98.1, tombak muncul di Origin + arah * 3, umur maks 4 dtk.
    -- Server yang menggerakkan tombak, jadi yang bisa diatur cuma arah awal (dan ViewDelay). Pilih survivor TERDEKAT di dalam POV
    -- yang kejangkau, hitung lengkungan (rendah, kalau ketutup tembok coba lob tinggi). Kalau EmpoweredSpear aktif (efek muncul) tembok diabaikan.
    -- TERVERIFIKASI di game 2026-11-26: server NERIMA Direction yang beda dari arah kamera asli (user sengaja melesetin arah,
    -- tetep KENA lewat Silent Veil, termasuk dari jarak ~278 stud). ViewDelay belum kekonfirmasi kepake atau nggak (server ga
    -- pernah nolak lemparan sejauh ini, jadi belum ketahuan apa ViewDelay yang nentuin atau bukan). Kalau ditolak, "Hasil lemparan" nulis DITOLAK.
    S.sv = {on = false, angle = 70, range = 600, cur = nil, shift = false}
    local SV = S.sv
    local SPEED_MAX, GRAV, SPAWN, MAXLIFE = 165, 98.1, 3, 4
    local chargeTs, lastSeq, lastTarget = nil, nil, nil
    local SHIFT_STEPS = {8, 16, 24, 32, 40} -- stud, maks 40
    local shiftBlocked, lastShifted = false, false

    local cSV = tKill:Group("Silent Veil (tombak)", 1)
    local svLbl = cSV:Label("Status: OFF")
    local svRes = cSV:Label("Hasil lemparan: belum ada")
    local pendingTxt, pendingRes
    local function svSay(t) pendingTxt = t end
    local function svResult(t) pendingRes = t end
    -- GUI cuma disentuh dari thread ini (hook jalan di thread game)
    track(RS.Heartbeat:Connect(function()
        if pendingTxt then svLbl.Text = pendingTxt pendingTxt = nil end
        if pendingRes and svRes then svRes.Text = pendingRes pendingRes = nil end
    end))
    cSV:Toggle("SV_On", "Silent Veil", false, function(v)
        SV.on = v
        svSay(v and "ON, nunggu lemparan tombak" or "Status: OFF")
    end)
    cSV:Slider("SV_Angle", "Ukuran lingkaran POV", 20, 170, 70, 5, function(v) SV.angle = v end)
    cSV:Toggle("SV_Shift", "Perpanjang jangkauan (risiko)", false, function(v)
        SV.shift = v
        if v then shiftBlocked = false end
    end)
    cSV:Label("Tahan tombol lempar: survivor terdekat di lingkaran di-lock (merah), tombak melengkung otomatis. Tahan ~2 dtk sampai efek muncul buat tembus tembok.")

    local function alive(ch)
        local h = ch and ch:FindFirstChildOfClass("Humanoid")
        return h and h.Health > 0
    end
    local function veilEquipped(ch)
        if not ch then return false end
        local pl = Players:GetPlayerFromCharacter(ch)
        for _, src in ipairs({ch, pl}) do
            for _, a in ipairs({"MorphedKiller", "SelectedKiller"}) do
                local v = src:GetAttribute(a)
                if type(v) == "string" and v:lower():find("veil", 1, true) then return true end
            end
        end
        if ch:GetAttribute("Veil") == true or ch:GetAttribute("spearmode") == true or ch:GetAttribute("VeilSpearEquipped") == true then return true end
        return ch:FindFirstChild("Spear") ~= nil
    end

    -- POV = lingkaran di layar (ukuran dari SV.angle); radius dihitung dari sudut kamera
    local function povRadius()
        local cam = workspace.CurrentCamera
        if not cam then return 150 end
        local vp = cam.ViewportSize
        local half = math.rad(math.clamp(SV.angle, 10, 170) / 2)
        local fv = math.rad(math.clamp(cam.FieldOfView, 20, 120) / 2)
        local r = (vp.Y / 2) * math.tan(half) / math.tan(fv)
        return math.clamp(r, 40, math.min(vp.X, vp.Y) / 2 * 0.95)
    end
    S.svPovR = povRadius

    -- riwayat posisi survivor (0,6 dtk terakhir). Kecepatan pemain lain dari posisi, bukan dari AssemblyLinearVelocity
    -- (yang sering 0 / telat buat karakter orang lain), jadi prediksi jarak jauh ga ngaco.
    local hist = setmetatable({}, {__mode = "k"})
    track(RS.Heartbeat:Connect(function()
        if not SV.on or not S.awake("veil") then return end
        local now = os.clock()
        for _, p in ipairs(Players:GetPlayers()) do
            local ch = p.Character
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            if p ~= lp and hrp then
                local h = hist[hrp]
                if not h then h = {} hist[hrp] = h end
                h[#h + 1] = {now, hrp.Position}
                while #h > 0 and now - h[1][1] > 0.35 do table.remove(h, 1) end
            end
        end
    end))
    -- kecepatan dipecah 2: "now" dari sampel pendek (~0.12 dtk, cepat tanggap kalau survivor belok),
    -- "avg" dari ~0.3 dtk (lebih stabil). Dipakai bareng: belokan ke-detect cepat, noise ga kebawa semua.
    local function velOf(hrp)
        local h = hist[hrp]
        local api = hrp.AssemblyLinearVelocity
        if not h or #h < 4 then return api, api end
        local now = os.clock()
        local last = h[#h]
        local function since(sec)
            for i = #h, 1, -1 do
                if now - h[i][1] >= sec then return h[i] end
            end
            return h[1]
        end
        local function calc(p)
            local dt = last[1] - p[1]
            if dt < 0.05 then return nil end
            local v = (last[2] - p[2]) / dt
            if v.Magnitude > 45 then v = v.Unit * 45 end -- buang lonjakan (teleport / animasi vault)
            return v
        end
        local vNow = calc(since(0.12)) or api
        local vAvg = calc(since(0.3)) or vNow
        return vNow, vAvg
    end

    -- aturan dinding sama kayak SpearWorld.ignore di game: karakter, tanaman, dan part transparan (>= 0.05) ga nyetop tombak
    local function ignoreWorld(p)
        if p == workspace.Terrain then return false end
        local a = p
        while a and a ~= workspace do
            if a:IsA("Model") and a:FindFirstChildOfClass("Humanoid") then return true end
            a = a.Parent
        end
        if p.Name == "Plant" then return true end
        if p.Transparency >= 0.05 then return not p:HasTag("TrueInvis") end
        return false
    end
    local rayP = RaycastParams.new()
    rayP.FilterType = Enum.RaycastFilterType.Exclude
    -- tinggi plafon di atas origin (nil kalau ga ketutup sampe 60 stud / di luar)
    local function ceilingAt(origin)
        local ex = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then ex[#ex + 1] = p.Character end
        end
        rayP.FilterDescendantsInstances = ex
        local r = workspace:Raycast(origin, Vector3.new(0, 60, 0), rayP)
        if r and not ignoreWorld(r.Instance) then return r.Position.Y - origin.Y end
        return nil
    end
    -- true kalau lintasan tombak (parabola) ga nabrak dinding sampai waktu tEnd
    -- `from` = posisi kamera: cast pertama game (ProjectileVisualsClient LastCastPosition = CameraOrigin) mulai dari kamera, bukan dari titik spawn (+3 stud)
    local function pathClear(spawn, v0, tEnd, from)
        local ex = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then ex[#ex + 1] = p.Character end
        end
        local prev = from or spawn
        local steps = math.max(math.ceil(tEnd / 0.1), 1)
        for i = 1, steps do
            local t = math.min(i * 0.1, tEnd)
            local pt = spawn + v0 * t + Vector3.new(0, -0.5 * GRAV * t * t, 0)
            local d = pt - prev
            if d.Magnitude > 1e-3 then
                for _ = 1, 8 do
                    rayP.FilterDescendantsInstances = ex
                    local r = workspace:Raycast(prev, d, rayP)
                    if not r then break end
                    if not ignoreWorld(r.Instance) then return false end
                    ex[#ex + 1] = r.Instance
                end
            end
            prev = pt
        end
        return true
    end

    -- dua sudut lempar (rendah dan tinggi) supaya tombak nyampe ke aim dari origin dengan kecepatan v
    local function arcs(origin, aim, v)
        local d = aim - origin
        local dh = Vector3.new(d.X, 0, d.Z)
        local D = dh.Magnitude
        if D < 0.5 then return nil end
        local hdir = dh / D
        local v2 = v * v
        local disc = v2 * v2 - GRAV * (GRAV * D * D + 2 * d.Y * v2)
        if disc < 0 then return nil end
        local s = math.sqrt(disc)
        local out = {}
        for i, sign in ipairs({-1, 1}) do
            local th = math.atan((v2 + sign * s) / (GRAV * D))
            local c = math.cos(th)
            out[i] = {dir = hdir * c + Vector3.new(0, math.sin(th), 0), t = D / (v * c)}
        end
        return out
    end
    -- rencana lempar ke satu survivor: prediksi gerak selama tombak terbang, coba lengkung rendah lalu tinggi
    local function selfLag()
        local okP, ping = pcall(function() return lp:GetNetworkPing() end)
        return okP and math.clamp(ping * 0.5, 0, 0.2) or 0.05
    end
    local function planFor(camO, hrp, speed, pierce)
        local lag = selfLag()
        local vN, vA = velOf(hrp)
        local v = vN
        -- lambat laun makin percaya kecepatan rata-rata buat lemparan yang terbang lama (lebih stabil dari getaran sesaat)
        local blend = math.clamp((hrp.Position - camO).Magnitude / 300, 0, 0.5)
        local vel = Vector3.new(v.X, 0, v.Z):Lerp(Vector3.new(vA.X, 0, vA.Z), blend)
        local hum = hrp.Parent and hrp.Parent:FindFirstChildOfClass("Humanoid")
        local air = hum and hum.FloorMaterial == Enum.Material.Air
        local flatDir = Vector3.new(hrp.Position.X - camO.X, 0, hrp.Position.Z - camO.Z)
        local right = flatDir.Magnitude > 0.01 and flatDir.Unit:Cross(Vector3.yAxis) or Vector3.xAxis
        local ceil = ceilingAt(camO)
        local why, maxR = "jauh", nil
        -- di ruangan sempit/rendah, lob tinggi kena plafon dan lengkung rendah kena tembok/kusen pintu.
        -- coba beberapa titik di badan survivor (turun ke pinggang/kaki, geser dikit ke kiri/kanan):
        -- sudut lemparnya jadi sedikit beda tiap titik, kadang itu yang muat lewat celah. Urut dari paling akurat (tengah badan).
        local spots = {{0, 0}, {-1.5, 0}, {0, 1}, {0, -1}, {-3, 0}, {-1.5, 1}, {-1.5, -1}}
        for _, off in ipairs(spots) do
            local yOff, xOff = off[1], off[2]
            -- plafon rendah (< 15 stud ke atas dari posisi lempar): lob tinggi hampir pasti nabrak, lewatin aja biar ga buang raycast
            local order = (ceil and ceil < 15) and {1} or {1, 2}
            for _, arcIdx in ipairs(order) do
                local dir = (hrp.Position - camO).Unit
                local t, sol = 0, nil
                for _ = 1, 6 do
                    local origin = camO + dir * SPAWN
                    local tt = t + lag -- posisi target yang kita lihat udah telat ~lag dtk dari waktu server
                    local aim = hrp.Position + vel * tt + Vector3.new(0, yOff, 0) + right * xOff
                    if air then
                        aim = aim + Vector3.new(0, math.clamp(v.Y * tt - 0.5 * workspace.Gravity * tt * tt, -12, 12), 0)
                    end
                    local a = arcs(origin, aim, speed)
                    if not a then
                        sol = nil
                        local h = aim.Y - origin.Y
                        maxR = (speed * speed / GRAV) * math.sqrt(math.max(1 - 2 * GRAV * h / (speed * speed), 0))
                        break
                    end
                    sol = a[arcIdx]
                    dir, t = sol.dir, sol.t
                end
                if sol then
                    if t > MAXLIFE - 0.05 then
                        if why ~= "tembok" then why = "lama" end
                    else
                        local origin = camO + sol.dir * SPAWN
                        if pierce or pathClear(origin, sol.dir * speed, t, camO) then
                            return sol.dir, t, arcIdx
                        end
                        why = "tembok"
                    end
                end
            end
        end
        return nil, why, maxR
    end

    -- survivor di dalam POV, urut dari yang terdekat
    local function candidates()
        local cam = workspace.CurrentCamera
        local myHrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        if not (cam and myHrp) then return {} end
        local isK = {}
        for _, k in ipairs(S.strictKillers and S.strictKillers() or getKillers()) do isK[k.char] = true end
        local center, rad = cam.ViewportSize / 2, povRadius()
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            local ch = p.Character
            if p ~= lp and ch and not isK[ch] and alive(ch)
                and not ch:GetAttribute("Immobile") and not ch:GetAttribute("IsHooked") and not ch:GetAttribute("Knocked") then
                local hrp = ch:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local d = (hrp.Position - myHrp.Position).Magnitude
                    if d <= SV.range then
                        local sp, onScr = cam:WorldToViewportPoint(hrp.Position)
                        if onScr and sp.Z > 0 and (Vector2.new(sp.X, sp.Y) - center).Magnitude <= rad then
                            list[#list + 1] = {hrp = hrp, d = d}
                        end
                    end
                end
            end
        end
        table.sort(list, function(a, b) return a.d < b.d end)
        return list
    end

    -- dipakai Veil lock (tampilan): survivor terdekat di POV; target lama dipertahankan kalau yang baru ga lebih dekat jauh (3 stud)
    S.svTarget = function()
        local list = candidates()
        local best = list[1]
        if best and SV.cur then
            for _, c in ipairs(list) do
                if c.hrp == SV.cur and c.d <= best.d + 3 then best = c break end
            end
        end
        SV.cur = best and best.hrp or nil
        if best then return best.hrp, best.d end
        return nil
    end
    S.svIsVeil = function() return veilEquipped(lp.Character) end

    local function handleThrow(args)
        local ch = lp.Character
        local a1 = args[1]
        if not (ch and type(a1) == "table" and typeof(a1.Direction) == "Vector3" and typeof(a1.Origin) == "Vector3") then
            svSay("Format remote ga dikenali, lemparan lolos asli")
            return
        end
        if not veilEquipped(ch) then svSay("Lolos asli: tombak Veil ga kedeteksi") return end
        local e = ch:GetAttribute("EmpoweredSpear")
        local pierce = e ~= nil and e ~= false and e ~= 0
        local chargeSec
        if chargeTs and type(a1.ReleasedAt) == "number" then chargeSec = a1.ReleasedAt - chargeTs end
        local speed = chargeSec and math.clamp(chargeSec * SPEED_MAX, 1, SPEED_MAX) or SPEED_MAX
        local list = candidates()
        if #list == 0 then svSay("Lolos asli: ga ada survivor di dalam POV / jarak") return end
        local chosen, cdir, ct, carc, usedO
        local failWhy, failC, failR
        for _, c in ipairs(list) do
            local org = a1.Origin
            local dir, t, arc = planFor(org, c.hrp, speed, pierce)
            -- kejauhan: geser titik lempar ke arah target (kecil dulu, maks 40 stud). BERISIKO: server bisa nolak / nandain.
            if not dir and t == "jauh" and SV.shift and not shiftBlocked then
                local flat = Vector3.new(c.hrp.Position.X - org.X, 0, c.hrp.Position.Z - org.Z)
                if flat.Magnitude > 1 then
                    local hd = flat.Unit
                    for _, sh in ipairs(SHIFT_STEPS) do
                        local o2 = a1.Origin + hd * sh
                        local d2, t2, a2 = planFor(o2, c.hrp, speed, pierce)
                        if d2 then dir, t, arc, org = d2, t2, a2, o2 break end
                    end
                end
            end
            if dir then
                chosen, cdir, ct, carc, usedO = c, dir, t, arc, org
                break
            elseif not failC then
                failWhy, failC, failR = t, c, arc
            end
        end
        if not chosen then
            local c = failC
            local pl = c and c.hrp.Parent and Players:GetPlayerFromCharacter(c.hrp.Parent)
            local nm = pl and pl.DisplayName or "?"
            local txt
            if failWhy == "jauh" then
                txt = ("kejauhan, %d stud (maks sekitar %d di ketinggian itu, kurang ~%d)"):format(math.floor(c.d), math.floor(failR or 0), math.max(math.ceil(c.d - (failR or 0)), 1))
            elseif failWhy == "lama" then
                txt = ("kelamaan terbang, %d stud (batas 4 dtk)"):format(math.floor(c.d))
            else
                txt = ("ketutup tembok, %d stud (lengkung rendah dan tinggi sama-sama nabrak)"):format(math.floor(c.d))
            end
            svSay(("Lolos asli: %s %s [kec %d]"):format(nm, txt, math.floor(speed)))
            return
        end
        a1.Direction = cdir
        local shiftTxt = ""
        lastShifted = false
        local sd = (usedO - a1.Origin).Magnitude
        if sd > 0.5 then
            a1.Origin = usedO
            lastShifted = true
            shiftTxt = (", titik lempar digeser %d stud"):format(math.floor(sd + 0.5))
        end
        -- kompensasi lag kayak game (viewDelay): seberapa lama posisi target di layar ketinggalan
        local vdTxt = ""
        local ra = chosen.hrp.Parent and chosen.hrp.Parent:GetAttribute("VeilRenderedAt")
        if type(ra) == "number" and ra == ra then
            local vd = workspace:GetServerTimeNow() - ra
            if vd > 0 and vd < 0.35 then
                a1.ViewDelay = vd
                vdTxt = (", lag %d ms"):format(math.floor(vd * 1000))
            end
        end
        vdTxt = vdTxt .. shiftTxt
        SV.cur = nil
        lastTarget = chosen.hrp
        lastSeq = a1.Sequence
        svSay(("Lock %s (%d stud, terbang %.1f dtk, kec %d%s%s%s)"):format(
            (function()
                local pl = chosen.hrp.Parent and Players:GetPlayerFromCharacter(chosen.hrp.Parent)
                return pl and pl.DisplayName or "?"
            end)(), math.floor(chosen.d), ct, math.floor(speed),
            pierce and ", tembus tembok" or "", carc == 2 and ", lob tinggi" or "", vdTxt))
    end

    local svOld
    local wrap = newcclosure or function(f) return f end
    -- setnamecallmethod ga ada di semua executor (terutama HP). Tanpa guard, 3 cabang di hook bakal error nil-call tiap AimHold/SpearState/SpearThrow
    -- dan ngerusak remote asli game. Disimpan di field SV (bukan local baru) biar ga nambah hitungan local per chunk.
    SV.nc = setnamecallmethod or function() end
    if hookmetamethod and getnamecallmethod then
        svOld = hookmetamethod(game, "__namecall", wrap(function(self, ...)
            local method = getnamecallmethod()
            if running and (method == "FireServer" or method == "fireServer")
                and typeof(self) == "Instance" and not (checkcaller and checkcaller()) then
                local nm = self.Name:lower()
                if nm == "spearstate" then
                    local a, _, c = ...
                    if a == "charge" and type(c) == "number" then chargeTs = c end
                    SV.nc(method)
                    return svOld(self, ...)
                elseif nm == "aimhold" then
                    local _, on = ...
                    S.aimHold = {on = on == true, t = os.clock()} -- Twist of Fate: AimHold(gun, true/false) pas mulai/selesai aim (dari log spy)
                    SV.nc(method)
                    return svOld(self, ...)
                elseif nm == "spearthrow" and SV.on then
                    local args = table.pack(...)
                    pcall(handleThrow, args)
                    SV.nc(method)
                    return svOld(self, table.unpack(args, 1, args.n))
                end
            end
            return svOld(self, ...)
        end))
    else
        svSay("hookmetamethod ga ada di executor ini")
    end

    -- hasil lemparan dari server (event stop / reject) buat ngecek presisi
    task.spawn(function()
        local ok, re = pcall(function()
            local rs = game:GetService("ReplicatedStorage")
            return rs:WaitForChild("Remotes", 15):WaitForChild("Killers", 15):WaitForChild("Veil", 15):WaitForChild("SpearState", 15)
        end)
        if not (ok and re) then return end
        -- Log spy 2026-11-26 sesi 2 (3 lemparan, KENA bukti nyata lewat Part=Right Arm/Torso): "Impact" SALAH DIBACA di versi
        -- sebelumnya. Di 3 lemparan yang KETERBUKTI kena (ada Part, tubuh survivor), "Impact" tetep false di ketiganya. Jadi
        -- Impact BUKAN penanda kena-survivor (artinya belum jelas -- mungkin "kena tembok/dunia", belum ada contoh wall buat mastiin).
        -- Penanda yang BENERAN jelas: Reason=="hit" muncul di ketiga lemparan itu, dibarengi field Part (BasePart tubuh survivor).
        -- Source juga ADA di payload "stop" sesi ini (beda sama sesi 1 yang ga nampilin Source -- mungkin cuma kepotong serializer lama).
        track(re.OnClientEvent:Connect(function(kind, data)
            if type(data) ~= "table" or not lastSeq or data.Sequence ~= lastSeq then return end
            if kind == "reject" then
                if lastShifted then
                    shiftBlocked = true
                    svResult("Hasil lemparan: DITOLAK server setelah titik lempar digeser. Geser dimatikan otomatis (nyalain lagi lewat toggle).")
                else
                    svResult("Hasil lemparan: DITOLAK server (arah beda dari kamera?)")
                end
            elseif kind == "stop" and (data.Source == nil or data.Source == lp.Character) then
                local hit = data.Reason == "hit"
                local txt
                if hit then
                    local partNm = typeof(data.Part) == "Instance" and data.Part.Name or nil
                    txt = partNm and ("KENA survivor (" .. partNm .. ")") or "KENA survivor"
                elseif data.Reason == "wall" then
                    txt = "kena TEMBOK"
                elseif data.Reason == "expired" then
                    txt = "kadaluarsa"
                elseif type(data.Reason) == "string" then
                    txt = data.Reason
                else
                    txt = "meleset (status ga dikenali)"
                end
                if not hit and typeof(data.Position) == "Vector3" and lastTarget and lastTarget.Parent then
                    txt = txt .. (", %d stud dari target"):format(math.floor((data.Position - lastTarget.Position).Magnitude))
                end
                svResult(("Hasil lemparan #%s: %s"):format(tostring(data.Sequence), txt))
            end
        end))
    end)
    -- sengaja ga re-hook: hook udah pass-through pas running == false (re-hook bisa numpuk layer / rekursi di beberapa executor)
    S.svRestore = function() end
end
do
    local cPred = tKill:Group("Prediksi killer berikutnya", 2)
    local mlbl = cPred:Label("Map: nunggu pengumuman server...")
    local lbl = cPred:Label("Nunggu data...")
    task.spawn(function()
        pcall(function()
            local r = game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 15):WaitForChild("Messages", 15):WaitForChild("Mapinfo", 15)
            if not running then return end
            track(r.OnClientEvent:Connect(function(name) S.mapName = tostring(name) end))
        end)
    end)
    local function attr(pl, k)
        local v = pl:GetAttribute(k)
        if v == nil and pl.Character then v = pl.Character:GetAttribute(k) end
        return v
    end
    S.predUpdate = function()
        if S.mapName then
            local inRound = game:GetService("ReplicatedStorage"):GetAttribute("RoundInProgress")
            mlbl.Text = (inRound and "Map sekarang: " or "Map berikutnya: ") .. S.mapName
        end
        local list = {}
        for _, pl in ipairs(Players:GetPlayers()) do
            local v = attr(pl, "KillerChance")
            if type(v) == "number" then list[#list + 1] = {pl = pl, v = v, off = attr(pl, "AllowKiller") == false} end
        end
        if #list == 0 then lbl.Text = "KillerChance ga kebaca di pemain manapun" return end
        table.sort(list, function(a, b)
            if a.off ~= b.off then return not a.off end
            return a.v > b.v
        end)
        local out = {}
        for i = 1, math.min(#list, 6) do
            local e = list[i]
            out[i] = ("%d. %s  %s%s"):format(i, e.pl.DisplayName, tostring(math.floor(e.v * 10 + 0.5) / 10), e.off and "  (AllowKiller off)" or "")
        end
        lbl.Text = table.concat(out, "\n")
    end
end

xpcall(function()
    -- ===== Killer Extras (diadaptasi dari HANX) =====
    local KE = {
        stalk = false, stalkRange = 150, stalkLast = 0, stalkHold = false, stalkWarnT = 0,
        nsd = false,
    }
    S.ke = KE
    local cKE = tKill:Group("Stalker", 1)

    -- Log spy 2026-11-26 (Stalker asli, 61 entri): client TIDAK PERNAH ngirim StartStalking/UpdateStalking. Yang asli:
    --   tahan M2 -> StalkHold(true) diulang tiap ~0.52 detik, SATU argumen boolean, TANPA target.
    --   lepas sebelum selesai -> StalkHold(false) lalu StopStalking() (no-arg), sekali.
    --   grab/consume -> BasicAttack(true) + ConsumeReady() (no-arg) bareng, dibales server GrabResult(true, char).
    -- Syarat server buat ConsumeReady belum ketahuan (stalk meter / EvolveStage?), jadi auto-consume BELUM diimplementasi -- berisiko nembak di waktu yang salah. Konsumsi tetap manual (tombol serang/ability2 di game).
    local function stalkerFolder()
        local r = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
        local k = r and r:FindFirstChild("Killers")
        return k and k:FindFirstChild("Stalker")
    end
    local function stalkRemote(name)
        local st = stalkerFolder()
        return st and st:FindFirstChild(name)
    end
    local function stalkRelease()
        if not KE.stalkHold then return end
        KE.stalkHold = false
        local hold, stop = stalkRemote("StalkHold"), stalkRemote("StopStalking")
        pcall(function() if hold then hold:FireServer(false) end end)
        pcall(function() if stop then stop:FireServer() end end)
    end

    local function nearestSurvivor(origin, range, minHp)
        local best, bestD = nil, math.huge
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= lp and pl.Character and not isSpectator(pl) and roleOf(pl) ~= "killer" then
                local hum = pl.Character:FindFirstChildOfClass("Humanoid")
                local hrp = pl.Character:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > minHp then
                    local d = (hrp.Position - origin).Magnitude
                    if d <= range and d < bestD then best, bestD = pl, d end
                end
            end
        end
        return best
    end

    -- Killer yang kepilih dibaca dari MorphedKiller/SelectedKiller (char atau player), sama kayak killerKey() di Parry.
    -- PENTING: remote Stalker.* ADA terus di ReplicatedStorage apapun killer-nya (folder statis per killer), jadi StartStalking
    -- tetep bisa "terkirim" walau yang kepilih killer lain -> server kemungkinan nolak diam-diam. Makanya Auto Stalk WAJIB cek ini dulu.
    local function isStalkerKiller()
        local ch = lp.Character
        if not ch then return false end
        for _, a in ipairs({"MorphedKiller", "SelectedKiller"}) do
            local v = ch:GetAttribute(a) or lp:GetAttribute(a)
            if type(v) == "string" and v:lower():find("stalk", 1, true) then return true end
        end
        return false
    end

    -- Auto Stalk: tahan StalkHold(true) selagi ada survivor (HP > 30) dalam jarak, role Killer, DAN killer yang kepilih = Stalker.
    -- Lepas (StalkHold(false)+StopStalking) begitu target ilang atau toggle dimatiin. Interval ~0.52d niru tempo asli di log.
    track(RS.Heartbeat:Connect(function()
        if not KE.stalk or roleOf(lp) ~= "killer" or not isStalkerKiller() then
            if KE.stalk and os.clock() - KE.stalkLast > 4 and roleOf(lp) == "killer" then
                KE.stalkLast = os.clock()
                notify("Auto Stalk", "killer yang kepilih bukan Stalker, remote ga dikirim")
            end
            stalkRelease()
            return
        end
        local now = os.clock()
        local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        local target = hrp and nearestSurvivor(hrp.Position, KE.stalkRange, 30)
        if not target then
            stalkRelease()
            return
        end
        if now - KE.stalkLast < 0.5 then return end
        local hold = stalkRemote("StalkHold")
        if not hold then
            if now - (KE.stalkWarnT or 0) > 5 then
                KE.stalkWarnT = now
                notify("Auto Stalk", "remote StalkHold ga ketemu di build ini")
            end
            return
        end
        KE.stalkLast, KE.stalkHold = now, true
        pcall(function() hold:FireServer(true) end)
    end))

    -- No Slowdown: naikkan WalkSpeed ke minimal 16 selagi role Killer.
    task.spawn(function()
        while running do
            task.wait(0.2)
            if KE.nsd and roleOf(lp) == "killer" and lp.Character then
                local hum = lp.Character:FindFirstChildOfClass("Humanoid")
                if hum and hum.WalkSpeed < 16 then hum.WalkSpeed = 16 end
            end
        end
    end)

    cKE:Toggle("KE_Stalk", "Auto Stalk", false, function(v)
        KE.stalk = v
        if v and not stalkRemote("StalkHold") then notify("Auto Stalk", "remote StalkHold ga ada di build ini") end
        if not v then stalkRelease() end
    end)
    cKE:Slider("KE_StalkRange", "Jarak stalk", 50, 400, 150, 10, function(v) KE.stalkRange = v end, "m")
    cKE:Label("Tahan M2 otomatis ke survivor terdekat di jarak stalk. Cuma aktif pas role lo Killer.")
    KE.gen = tKill:Group("Semua Killer", 1) -- field, bukan local baru (batas 200 local per chunk)
    KE.gen:Toggle("KE_NSD", "No Slowdown Killer", false, function(v) KE.nsd = v end)
    KE.gen:Label("Fitur ini cuma aktif pas role lo Killer.")

    -- ===== Hidden lock (skill 1 / dash) =====
    -- Dasar: log recon Hidden 2026-12-03 (hidden_recon.txt, 3x dash).
    --   skill 1 mulai dari animasi 98163597193511 (Action2, len 2.65); dash beneran jalan ~0.92-1.0 dtk sesudahnya
    --   (client kirim M2StartAC lalu M2, tanpa argumen). Arah dash = arah HORIZONTAL kamera (dirXZ == camXZ di ketiga sampel),
    --   awal ~160-190 stud/dtk, jarak ~35 stud, selesai ~0.35 dtk. Jadi cukup puter yaw kamera ke survivor selama jendela itu,
    --   tanpa hook remote. Pitch tetap ikut lo. Atribut char ChaseTargetUserId dipakai buat target yang lagi dikejar
    --   (BELUM pernah keisi di log, karena sampelnya tanpa survivor) -> fallback survivor terdekat di depan.
    local HL = {on = false, range = 100, cone = 140, hold = 1.5, untilT = 0, startT = 0, target = nil, bound = false, stopConn = nil, warnT = 0}
    KE.hl = HL
    local HL_ANIM = "98163597193511"
    local HL_BIND = "JinHiddenLock"
    local RSreal = game:GetService("RunService")

    local function isHiddenKiller()
        local ch = lp.Character
        if not ch then return false end
        for _, a in ipairs({"MorphedKiller", "SelectedKiller"}) do
            local v = ch:GetAttribute(a) or lp:GetAttribute(a)
            if type(v) == "string" and v:lower():find("hidden", 1, true) then return true end
        end
        return false
    end

    -- Survivor yang lagi di-hook / down (Knocked) / digendong / ga bisa gerak (Immobile) ga boleh jadi target aimlock manapun
    -- (Hidden lock + Aimlock basic attack). Atribut IsHooked / Knocked / Immobile sama kayak yang dipakai Silent Veil; sisanya
    -- dicek lewat survivorState (deteksi state yang sama dipakai ESP: atribut hook/downed/carried/crawl + anim hang/crawl).
    -- Hasil di-cache 0,2 dtk per pemain biar ga berat (dipanggil tiap frame pas lock jalan).
    HL.skipCache = setmetatable({}, {__mode = "k"})
    function HL.skip(pl, ch, hum, hrp)
        local now = os.clock()
        local c = HL.skipCache[pl]
        if c and c.ch == ch and now - c.t < 0.2 then return c.bad, c.why end
        local bad, why = false, nil
        if ch:GetAttribute("IsHooked") == true or pl:GetAttribute("IsHooked") == true then bad, why = true, "di-hook"
        elseif ch:GetAttribute("Knocked") == true or pl:GetAttribute("Knocked") == true then bad, why = true, "down"
        elseif ch:GetAttribute("Immobile") == true then bad, why = true, "ga bisa gerak (digendong / di-hook)"
        else
            local ok, key = pcall(survivorState, pl, ch, hum, hrp, {})
            if ok and key == "hooked" then bad, why = true, "di-hook"
            elseif ok and key == "knocked" then bad, why = true, "down / digendong" end
        end
        HL.skipCache[pl] = {t = now, ch = ch, bad = bad, why = why}
        return bad, why
    end
    local function hlSurvivorHrp(pl, origin, range)
        if not pl or pl == lp then return nil end
        local ch = pl.Character
        if not ch or isSpectator(pl) or roleOf(pl) == "killer" then return nil end
        local hum = ch:FindFirstChildOfClass("Humanoid")
        local hrp = ch:FindFirstChild("HumanoidRootPart")
        if not (hum and hrp) or hum.Health <= 0 then return nil end
        if HL.skip(pl, ch, hum, hrp) then return nil end
        if (hrp.Position - origin).Magnitude > range then return nil end
        return hrp
    end

    local function hlPick(origin, look)
        local ch = lp.Character
        local id = ch and ch:GetAttribute("ChaseTargetUserId")
        if type(id) == "number" and id > 0 then
            local pl = Players:GetPlayerByUserId(id)
            if hlSurvivorHrp(pl, origin, HL.range * 1.5) then return pl end
        end
        local flat = Vector3.new(look.X, 0, look.Z)
        if flat.Magnitude < 0.01 then return nil end
        flat = flat.Unit
        local half = math.rad(HL.cone / 2)
        local best, bestD
        for _, pl in ipairs(Players:GetPlayers()) do
            local hrp = hlSurvivorHrp(pl, origin, HL.range)
            if hrp then
                local d = hrp.Position - origin
                local f = Vector3.new(d.X, 0, d.Z)
                if f.Magnitude > 0.1 then
                    local ang = math.acos(math.clamp(flat:Dot(f.Unit), -1, 1))
                    if ang <= half and (not bestD or d.Magnitude < bestD) then best, bestD = pl, d.Magnitude end
                end
            end
        end
        return best
    end

    local function hlRelease()
        HL.untilT, HL.target = 0, nil
        if HL.bound then
            HL.bound = false
            pcall(function() RSreal:UnbindFromRenderStep(HL_BIND) end)
        end
        if HL.stopConn then
            pcall(function() HL.stopConn:Disconnect() end)
            HL.stopConn = nil
        end
    end

    -- jalan SESUDAH skrip kamera bawaan (Camera priority + 1), jadi yaw kita yang menang tiap frame
    local function hlStep()
        local cam = workspace.CurrentCamera
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if not (running and HL.on and cam and hrp) or os.clock() >= HL.untilT then
            hlRelease()
            return
        end
        local tch = HL.target and HL.target.Character
        local thrp = tch and tch:FindFirstChild("HumanoidRootPart")
        if thrp and not hlSurvivorHrp(HL.target, hrp.Position, math.huge) then thrp = nil end -- target kena hook/down pas lagi lock -> cari ulang
        if not thrp then
            HL.target = hlPick(hrp.Position, cam.CFrame.LookVector)
            return
        end
        local tpos = thrp.Position
        local vel = thrp.AssemblyLinearVelocity
        local dist = (tpos - hrp.Position).Magnitude
        tpos = tpos + Vector3.new(vel.X, 0, vel.Z) * math.min(0.3, dist / 120)
        local d = tpos - hrp.Position
        local flat = Vector3.new(d.X, 0, d.Z)
        if flat.Magnitude < 0.5 then return end
        flat = flat.Unit
        local look = cam.CFrame.LookVector
        local py = look.Y
        local h = math.sqrt(math.max(0, 1 - py * py))
        local pos = cam.CFrame.Position
        cam.CFrame = CFrame.new(pos, pos + Vector3.new(flat.X * h, py, flat.Z * h))
    end

    local function hlStart(tr)
        if not HL.on or roleOf(lp) ~= "killer" or not isHiddenKiller() then return end
        local cam = workspace.CurrentCamera
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if not (cam and hrp) then return end
        hlRelease()
        local pl = hlPick(hrp.Position, cam.CFrame.LookVector)
        local now = os.clock()
        if not pl then
            if now - HL.warnT > 3 then
                HL.warnT = now
                notify("Hidden lock", "ga ada survivor dalam jarak " .. tostring(HL.range) .. "m")
            end
            return
        end
        HL.target, HL.startT, HL.untilT = pl, now, now + HL.hold
        -- kalau skill dibatalin sebelum M2StartAC (~0.72 dtk), lepas kuncian
        if tr then
            HL.stopConn = tr.Stopped:Connect(function()
                if os.clock() - HL.startT < 0.6 then hlRelease() end
            end)
        end
        HL.bound = true
        RSreal:BindToRenderStep(HL_BIND, Enum.RenderPriority.Camera.Value + 1, hlStep)
    end

    local function hlHookChar(ch)
        task.spawn(function()
            local hum = ch:WaitForChild("Humanoid", 10)
            local animator = hum and (hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5))
            if not animator or not running then return end
            track(animator.AnimationPlayed:Connect(function(tr)
                local a = tr.Animation
                if a and tostring(a.AnimationId):find(HL_ANIM, 1, true) then hlStart(tr) end
            end))
        end)
    end
    track(lp.CharacterAdded:Connect(hlHookChar))
    if lp.Character then hlHookChar(lp.Character) end

    -- ===== Tombol combo Hidden: skill 2 (loncat) -> skill 1 (dash) =====
    -- Dasar: recon Hidden-mob 2026-12-03. PlayerGui["Hidden-mob"].Controls.move1 = skill 2 (loncat), .move2 = skill 1 (dash)
    -- (cocok sama koordinat tap di dua log). Masing-masing punya 1 koneksi MouseButton1Click dari script "Powers" di karakter,
    -- jadi cukup di-fire. BELUM diuji: apa server nerima skill 1 pas masih di udara, dan apa firesignal jalan di executor.
    local CB = {on = false, delay = 0.15, busy = false, gui = nil, btn = nil, pos = nil}
    KE.cb = CB
    local cbDrag = {}

    local function cbButton(name)
        local g = lp:FindFirstChild("PlayerGui")
        g = g and g:FindFirstChild("Hidden-mob")
        local c = g and g:FindFirstChild("Controls")
        return c and c:FindFirstChild(name)
    end
    local function cbClick(b)
        if not b then return false end
        if firesignal then
            if pcall(firesignal, b.MouseButton1Click) then return true end
        end
        if getconnections then
            local ok, cons = pcall(getconnections, b.MouseButton1Click)
            if ok and type(cons) == "table" and cons[1] and pcall(function() cons[1]:Fire() end) then return true end
        end
        return false
    end
    local function cbRun()
        if CB.busy or not running then return end
        if roleOf(lp) ~= "killer" or not isHiddenKiller() then
            notify("Combo Hidden", "cuma jalan pas lo killer Hidden")
            return
        end
        local m1, m2 = cbButton("move1"), cbButton("move2")
        if not (m1 and m2) then
            notify("Combo Hidden", "tombol skill Hidden-mob ga ketemu")
            return
        end
        CB.busy = true
        task.spawn(function()
            if cbClick(m1) then
                task.wait(CB.delay)
                cbClick(m2)
            else
                notify("Combo Hidden", "firesignal/getconnections ga didukung executor ini")
            end
            task.wait(0.3)
            CB.busy = false
        end)
    end
    local function cbClear()
        if CB.gui then pcall(function() CB.gui:Destroy() end) end
        CB.gui, CB.btn = nil, nil
        cbDrag.input = nil
    end
    local function cbBuild()
        cbClear()
        if not CB.on or not running then return end
        local g = Instance.new("ScreenGui")
        g.Name = "JinHiddenCombo"
        g.ResetOnSpawn = false
        g.IgnoreGuiInset = true
        g.DisplayOrder = 21
        attach(g)
        CB.gui = g
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
        local b = Instance.new("TextButton")
        b.Name = "Combo"
        b.Size = UDim2.fromOffset(56, 56)
        b.Position = CB.pos or UDim2.fromOffset(math.max(0, vp.X - 230), math.floor(vp.Y * 0.2))
        b.AutoButtonColor = false
        b.Active = true
        b.Text = "COMBO"
        b.TextSize = 11
        b.Font = Enum.Font.SourceSansBold
        b.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        b.TextColor3 = Color3.fromRGB(240, 240, 240)
        b.BorderSizePixel = 0
        local uc = Instance.new("UICorner")
        uc.CornerRadius = UDim.new(0.5, 0)
        uc.Parent = b
        local st = Instance.new("UIStroke")
        st.Color = Color3.fromRGB(90, 90, 90)
        st.Thickness = 1.5
        st.Parent = b
        b.Parent = g
        CB.btn = b
        b.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                cbDrag.input, cbDrag.moved = i, false
                cbDrag.from, cbDrag.startPos = i.Position, b.AbsolutePosition
            end
        end)
    end
    -- listener global dibuat sekali; pakai input object yang sama biar jempol joystick/kamera ga ikut narik tombol
    track(UIS.InputChanged:Connect(function(i)
        local d, b = cbDrag.input, CB.btn
        if not d or not b then return end
        local isMouse = d.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement
        if not (isMouse or i == d) then return end
        local delta = i.Position - cbDrag.from
        if delta.Magnitude > 8 then cbDrag.moved = true end
        if cbDrag.moved then
            local cam = workspace.CurrentCamera
            local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
            local x = math.clamp(cbDrag.startPos.X + delta.X, 0, math.max(0, vp.X - 56))
            local y = math.clamp(cbDrag.startPos.Y + delta.Y, 0, math.max(0, vp.Y - 56))
            b.Position = UDim2.fromOffset(x, y)
            CB.pos = b.Position
        end
    end))
    track(UIS.InputEnded:Connect(function(i)
        local d = cbDrag.input
        if d and i == d then
            local moved = cbDrag.moved
            cbDrag.input = nil
            if not moved then cbRun() end
        end
    end))

    local cHL = tKill:Group("Hidden lock (skill 1)", 2)
    cHL:Toggle("HL_On", "Auto lock dash ke survivor", false, function(v)
        HL.on = v
        if not v then hlRelease() end
    end)
    cHL:Slider("HL_Range", "Jarak cari target", 30, 200, 100, 5, function(v) HL.range = v end, "m")
    cHL:Slider("HL_Cone", "Sudut cari target", 40, 360, 140, 10, function(v) HL.cone = v end, "der")
    cHL:Slider("HL_Hold", "Durasi lock kamera", 0.8, 2.5, 1.5, 0.1, function(v) HL.hold = v end, "dtk")
    cHL:Label("Pencet skill 1: kamera (yaw) ngunci ke survivor yang dikejar / terdekat di depan.")
    HL.cg = tKill:Group("Hidden combo (loncat + dash)", 2)
    HL.cg:Toggle("HL_Combo", "Tombol combo (loncat+dash)", false, function(v)
        CB.on = v
        cbBuild()
    end)
    HL.cg:Slider("HL_ComboDelay", "Jeda loncat > dash", 0, 1.5, 0.15, 0.05, function(v) CB.delay = v end, "dtk")
    HL.cg:Label("Tombol COMBO bisa digeser: loncat, jeda, dash. Arahin kamera ke atas dulu.")
    -- toggle yang ngirim input ga ikut disimpan di config (selalu mati pas script dimuat)
    Reg["HL_Combo"] = nil

    -- ===== Aimlock basic attack (semua killer) =====
    -- Dasar: Hidden lock (log recon 2026-12-03) nunjukin arah dash ngikutin yaw KAMERA, jadi di sini kamera diputar ke survivor
    -- sebentar pas tombol serang ditekan. BELUM terbukti basic attack tiap killer juga baca yaw kamera (belum ada log basic attack);
    -- nyalain "Catat log aimlock" buat ngumpulin datanya (jin_hub/jin_log/killer_aimlock_log.txt).
    -- Deteksi serang: tombol serang dari keybind game (kb_basicattack / pad_basicattack) atau tombol "*-mob" bernama attack/atk (HP; layout HP game punya tombol "attack").
    -- Semua state di KE.ba (tanpa local baru).
    KE.ba = {on = false, range = 25, cone = 160, hold = 0.45, log = false, untilT = 0, startT = 0, target = nil, bound = false, src = nil, bind = "JinBasicLock", n = 0}

    function KE.ba.flatDeg(a, b) -- sudut horizontal antara dua vektor, derajat
        local fa, fb = Vector3.new(a.X, 0, a.Z), Vector3.new(b.X, 0, b.Z)
        if fa.Magnitude < 0.01 or fb.Magnitude < 0.01 then return -1 end
        return math.deg(math.acos(math.clamp(fa.Unit:Dot(fb.Unit), -1, 1)))
    end

    function KE.ba.logf(...)
        local BA = KE.ba
        if not (BA.log and appendfile) then return end
        local p = table.pack(...)
        for i = 1, p.n do p[i] = tostring(p[i]) end
        pcall(function()
            appendfile(JH.dir("log") .. "killer_aimlock_log.txt", os.date("%H:%M:%S") .. " | " .. table.concat(p, " | ", 1, p.n) .. "\n")
        end)
    end

    -- target = survivor hidup, bukan killer/spectator/knocked, dalam jarak + sudut; dipilih yang paling dekat arah crosshair
    function KE.ba.pick(origin, look)
        local BA = KE.ba
        local flat = Vector3.new(look.X, 0, look.Z)
        if flat.Magnitude < 0.01 then return nil end
        local half = BA.cone / 2
        local best, bestAng, bestD
        for _, pl in ipairs(Players:GetPlayers()) do
            local hrp = hlSurvivorHrp(pl, origin, BA.range)
            if hrp then
                local d = hrp.Position - origin
                local ang = KE.ba.flatDeg(look, d)
                if ang < 0 then ang = 0 end
                if ang <= half and (not bestAng or ang < bestAng - 3 or (math.abs(ang - bestAng) <= 3 and d.Magnitude < bestD)) then
                    best, bestAng, bestD = pl, ang, d.Magnitude
                end
            end
        end
        return best, bestAng, bestD
    end

    function KE.ba.release()
        local BA = KE.ba
        BA.untilT, BA.target = 0, nil
        if BA.bound then
            BA.bound = false
            pcall(function() RSreal:UnbindFromRenderStep(BA.bind) end)
        end
    end

    -- jalan SESUDAH skrip kamera bawaan (Camera priority + 1), jadi yaw kita yang menang tiap frame; pitch tetap ikut kamu
    function KE.ba.step()
        local BA = KE.ba
        local cam = workspace.CurrentCamera
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local tch = BA.target and BA.target.Character
        local thrp = tch and tch:FindFirstChild("HumanoidRootPart")
        if not (running and BA.on and cam and hrp and thrp) or HL.bound or os.clock() >= BA.untilT
            or not hlSurvivorHrp(BA.target, hrp.Position, math.huge) then -- target kena hook/down pas lagi lock -> lepas
            if BA.log and cam and hrp and thrp and BA.startT > 0 then
                KE.ba.logf("END", BA.src, "| sudut kamera->target", ("%.1f"):format(KE.ba.flatDeg(cam.CFrame.LookVector, thrp.Position - hrp.Position)),
                    "| sudut badan->target", ("%.1f"):format(KE.ba.flatDeg(hrp.CFrame.LookVector, thrp.Position - hrp.Position)))
            end
            KE.ba.release()
            return
        end
        local tpos = thrp.Position
        local vel = thrp.AssemblyLinearVelocity
        local dist = (tpos - hrp.Position).Magnitude
        tpos = tpos + Vector3.new(vel.X, 0, vel.Z) * math.min(0.12, dist / 150)
        local d = tpos - hrp.Position
        local flat = Vector3.new(d.X, 0, d.Z)
        if flat.Magnitude < 0.5 then return end
        flat = flat.Unit
        local look = cam.CFrame.LookVector
        local py = look.Y
        local h = math.sqrt(math.max(0, 1 - py * py))
        local pos = cam.CFrame.Position
        cam.CFrame = CFrame.new(pos, pos + Vector3.new(flat.X * h, py, flat.Z * h))
    end

    function KE.ba.start(src)
        local BA = KE.ba
        if not (BA.on and running) or HL.bound or S.lobby or roleOf(lp) ~= "killer" then return end
        local cam = workspace.CurrentCamera
        local ch = lp.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        if not (cam and hrp and hum and hum.Health > 0) then return end
        KE.ba.release()
        local pl, ang, dist = KE.ba.pick(hrp.Position, cam.CFrame.LookVector)
        if not pl then return end
        local now = os.clock()
        BA.target, BA.startT, BA.untilT, BA.src = pl, now, now + BA.hold, src
        BA.bound = true
        pcall(function() RSreal:BindToRenderStep(BA.bind, Enum.RenderPriority.Camera.Value + 1, KE.ba.step) end)
        if BA.log then
            local kn = ch:GetAttribute("MorphedKiller") or ch:GetAttribute("SelectedKiller") or lp:GetAttribute("SelectedKiller") or "?"
            KE.ba.logf("START", src, "| killer", kn, "| target", pl.Name, "| jarak", ("%.1f"):format(dist or -1), "| sudut dari crosshair", ("%.1f"):format(ang or -1),
                "| badan->target", ("%.1f"):format(KE.ba.flatDeg(hrp.CFrame.LookVector, (pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") and pl.Character.HumanoidRootPart.Position or hrp.Position) - hrp.Position)))
        end
    end

    -- PC: klik kiri (diabaikan kalau klik kena UI / lagi ngetik)
    -- tombol serang dibaca dari keybind game: atribut Player kb_basicattack (default MouseButton1) / pad_basicattack (gamepad), terbukti ada di dump 2026-12-05
    track(game:GetService("UserInputService").InputBegan:Connect(function(i, gp)
        if gp then return end
        local t = i.UserInputType
        local kb, pad = lp:GetAttribute("kb_basicattack"), lp:GetAttribute("pad_basicattack")
        local hit
        if t == Enum.UserInputType.Keyboard then
            hit = type(kb) == "string" and i.KeyCode.Name == kb
        elseif t.Name:find("Gamepad", 1, true) then
            hit = type(pad) == "string" and i.KeyCode.Name == pad
        else
            hit = (type(kb) == "string" and t.Name == kb) or (type(kb) ~= "string" and t == Enum.UserInputType.MouseButton1)
        end
        if hit then KE.ba.start("input:" .. (t == Enum.UserInputType.Keyboard and i.KeyCode.Name or t.Name)) end
    end))
    -- HP: tombol serang di GUI "*-mob" (nama mengandung attack / atk)
    task.spawn(function()
        local pg = lp:WaitForChild("PlayerGui", 15)
        if not pg then return end
        local hooked = setmetatable({}, {__mode = "k"})
        local function hook(b)
            if hooked[b] or not b:IsA("GuiButton") then return end
            local g = b:FindFirstAncestorOfClass("ScreenGui")
            if not (g and g.Name:lower():find("mob", 1, true)) then return end
            local n = b.Name:lower()
            if not (n:find("attack", 1, true) or n:find("atk", 1, true)) then return end
            hooked[b] = true
            track(b.InputBegan:Connect(function(i)
                local t = i.UserInputType
                if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then KE.ba.start("btn:" .. b.Name) end
            end))
        end
        for _, d in ipairs(pg:GetDescendants()) do hook(d) end
        track(pg.DescendantAdded:Connect(function(d) task.defer(hook, d) end))
    end)

    KE.ba.g = tKill:Group("Aimlock basic attack", 2)
    KE.ba.g:Toggle("BA_On", "Aimlock basic attack (semua killer)", false, function(v)
        KE.ba.on = v
        if not v then KE.ba.release() end
    end)
    KE.ba.g:Slider("BA_Range", "Jarak cari target", 8, 60, 25, 1, function(v) KE.ba.range = v end, "m")
    KE.ba.g:Slider("BA_Cone", "Sudut cari target", 40, 360, 160, 10, function(v) KE.ba.cone = v end, "der")
    KE.ba.g:Slider("BA_Hold", "Durasi lock kamera", 0.15, 1.2, 0.45, 0.05, function(v) KE.ba.hold = v end, "dtk")
    KE.ba.g:Toggle("BA_Log", "Catat log aimlock (debug)", false, function(v) KE.ba.log = v end)
    KE.ba.g:Label("Pencet serang (klik kiri / tombol serang HP): kamera ngunci sebentar ke survivor paling dekat crosshair. Cuma aktif pas role kamu Killer.")

    S.keRestore = function()
        KE.stalk, KE.nsd = false, false
        stalkRelease()
        HL.on = false
        hlRelease()
        CB.on = false
        cbClear()
        KE.ba.on = false
        KE.ba.release()
    end
end, function(e) warn("[jin] Killer Extras gagal dipasang: " .. tostring(e)) end)

xpcall(function()
    -- ===== Jin Extras: Auto Play, Moonwalk, Speed Boost, Crosshair =====
    -- Ditulis ulang dari nol (bukan salinan script lain). Tidak ada nama remote yang dipakai:
    -- interaksi lewat ProximityPrompt yang dicari saat runtime. BELUM diuji di game.
    -- Semua toggle input-producing sengaja TIDAK disimpan di config (selalu mati saat script dimuat).
    local PathfindingService = game:GetService("PathfindingService")
    local X = {
        sb = {on = false, pct = 15},
        mw = {latch = false, held = false, rot = false, btn = true, pos = nil, move = false, yaw = nil, t = 0, swing = 28, freq = 8, smooth = 14},
        ap = {on = false, active = false, sprint = true, sprT = 0, sprN = 0, walkAt = 0, dest = nil, computing = false, wpsGoal = nil, btn = nil, btnWho = nil, mode = "work", btnT = 0, btnProg = 0, faced = nil, gateT = nil, fleeUntil = 0, fleePt = nil, fleeAt = 0, fleeVec = nil, goalInst = nil, goalKind = nil, flee = 45, goal = nil, wps = nil, wi = 2, pathAt = 0, held = nil, thread = nil, lastPos = nil, lastCheck = 0, heal = false},
        ch = {on = false, style = "Plus", size = 12, thick = 2, gap = 4, ox = 0, oy = 0, color = "Putih"},
    }
    S.x = X

    -- helper milik modul ESP/generator ada di dalam blok yang sudah tertutup, jadi diekspor lewat S
    -- (2 baris patch kecil di script: S.tabList dan S.partOf/genProgress/palletDown)
    local partOf, genProgress, palletDown = S.partOf, S.genProgress, S.palletDown
    if not (partOf and genProgress and palletDown and S.tabList) then
        error("helper script belum diekspor (S.partOf / S.genProgress / S.palletDown / S.tabList)")
    end

    -- tab dicari lewat tabList (sama seperti modul Fast Vault) biar aman dari batas local/upvalue
    local function findTab(name)
        for _, t in ipairs(S.tabList) do
            if t.name == name then return t end
        end
        return nil
    end
    local tSv, tKl, tMs = findTab("Survivor"), findTab("Killer"), findTab("Misc")
    if not (tSv and tKl and tMs) then error("tab Survivor/Killer/Misc ga ketemu") end

    local function setLbl(l, t)
        if l and l.Text ~= t then l.Text = t end
    end

    local function myChar()
        local ch = lp.Character
        local hum = ch and ch:FindFirstChildOfClass("Humanoid")
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        if hum and hrp and hum.Health > 0 then return ch, hum, hrp end
        return nil
    end

    -- role dicache 0.5 detik supaya Heartbeat ga scan atribut tiap frame
    local roleVal, roleAt = nil, 0
    local function myRole()
        local now = os.clock()
        if now - roleAt > 0.5 then roleVal, roleAt = roleOf(lp), now end
        return roleVal
    end

    local kCache, kAt = {}, 0
    local function killers()
        local now = os.clock()
        if now - kAt > 0.2 then kCache, kAt = getKillers(), now end
        return kCache
    end

    local function nearestKiller(pos)
        local best, bestD = nil, math.huge
        for _, k in ipairs(killers()) do
            if k.hrp and k.hrp.Parent then
                local d = (k.hrp.Position - pos).Magnitude
                if d < bestD then best, bestD = k, d end
            end
        end
        return best, bestD
    end

    local function posOf(inst)
        if not inst then return nil end
        if inst:IsA("Attachment") then return inst.WorldPosition end
        if inst:IsA("BasePart") then return inst.Position end
        local p = partOf(inst)
        if p then return p.Position end
        local ok, v = pcall(function() return inst:GetPivot().Position end)
        if ok then return v end
        return nil
    end

    -- titik berdiri buat repair = part "GeneratorPoint*" di model generator; gate = ExitLever (dari Dump info)
    local wpCache = setmetatable({}, {__mode = "k"})
    local function workPoint(inst, kind, from)
        if kind == "gen" then
            local c = wpCache[inst]
            if not c then
                c = {}
                local seen = {}
                for _, d in ipairs(inst:GetDescendants()) do
                    local part
                    if d:IsA("BasePart") and d.Name:find("GeneratorPoint", 1, true) then part = d
                    elseif d:IsA("StringValue") and d.Name == "GeneratorPoint" and d.Parent and d.Parent:IsA("BasePart") then part = d.Parent end
                    if part and not seen[part] then seen[part] = true c[#c + 1] = part end
                end
                wpCache[inst] = c
            end
            local best, bd
            for _, pt in ipairs(c) do
                if pt.Parent then
                    local d = Vector3.new(pt.Position.X - from.X, 0, pt.Position.Z - from.Z).Magnitude
                    if not bd or d < bd then best, bd = pt, d end
                end
            end
            if best then return best.Position, 4 end
        elseif kind == "gate" then
            local lever = inst:FindFirstChild("ExitLever")
            if lever then
                local ok, pv = pcall(function() return lever:GetPivot().Position end)
                if ok then return pv, 5 end
            end
        end
        return posOf(inst), 6
    end

    local function pickPrompt(inst, words)
        local list = {}
        for _, d in ipairs(inst:GetDescendants()) do
            if d:IsA("ProximityPrompt") and d.Enabled then list[#list + 1] = d end
        end
        for _, p in ipairs(list) do
            local txt = (p.ActionText .. " " .. p.ObjectText):lower()
            for _, w in ipairs(words) do
                if txt:find(w, 1, true) then return p end
            end
        end
        return list[1]
    end

    local function pressPrompt(p)
        if fireproximityprompt then
            if pcall(fireproximityprompt, p) then return true end
        end
        return pcall(function()
            p:InputHoldBegin()
            task.wait(math.max(p.HoldDuration, 0) + 0.05)
            p:InputHoldEnd()
        end)
    end

    -- ===== Tombol HP (PlayerGui.*-mob.Controls.*) =====
    -- Game ini jalan lewat tombol mobile (skill check & parry juga lewat sini), jadi interaksi/serang
    -- dipicu dengan manggil handler tombolnya, sama teknik kayak skill check. Handler Skillcheck_* sengaja di-skip.
    local ONLY_SURV = {SurvivorController = true} -- handler 'action' yang bener2 interaksi (gen/gate/pallet)
    local function findMobBtn(words)
        local gui = lp:FindFirstChild("PlayerGui")
        if not gui then return nil end
        local fallback
        for _, g in ipairs(gui:GetChildren()) do
            if g:IsA("ScreenGui") and g.Name:lower():find("mob", 1, true) then
                local ctl = g:FindFirstChild("Controls") or g
                for _, b in ipairs(ctl:GetDescendants()) do
                    if b:IsA("GuiButton") then
                        local n = b.Name:lower()
                        for _, w in ipairs(words) do
                            if n:find(w, 1, true) then
                                if g.Enabled and b.Visible then return b end
                                fallback = fallback or b
                            end
                        end
                    end
                end
            end
        end
        return fallback
    end
    local function btnFire(b, which, only)
        local pos = b.AbsolutePosition + b.AbsoluteSize / 2
        local sigs = {Down = {"MouseButton1Down"}, Up = {"MouseButton1Up"},
            Tap = {"MouseButton1Down", "MouseButton1Up", "Activated", "MouseButton1Click"}}
        local n, total, names = 0, 0, {}
        for _, sn in ipairs(sigs[which] or sigs.Tap) do
            local sig = b[sn]
            if getconnections then
                local ok, cs = pcall(getconnections, sig)
                if ok then
                    for _, c in ipairs(cs) do
                        total = total + 1
                        local f = c.Function
                        local okS, sc = pcall(function() return getfenv(f).script end)
                        local nm = (okS and sc and sc.Name) or "?"
                        if f and not nm:lower():find("skillcheck", 1, true) and (not only or only[nm]) and pcall(f, pos.X, pos.Y) then
                            n = n + 1
                            names[#names + 1] = nm
                        end
                    end
                end
            end
            -- firesignal cuma kalo tombolnya bener-bener ga punya koneksi (biar ga nyenggol Skillcheck)
            if total == 0 and firesignal and pcall(firesignal, sig, pos.X, pos.Y) then
                n = n + 1
                names[#names + 1] = "firesignal"
            end
        end
        return n, table.concat(names, ",")
    end

    -- ===== Speed Boost + Moonwalk =====
    -- Moonwalk (tahan tombol): badan muter HALUS (bukan snap) ke arah kebalik jalan, ditambah ayun kanan-kiri cepat
    -- di atas heading itu -> animasi jalan maju tapi gerak mundur, kerasa kayak trik moonwalk beneran.
    local fbGui, fbBtn, mwReg, mwBtnClear, mwBtnBuild, mwSync
    local drag = {input = nil, moved = false, from = nil, startPos = nil}
    local function wrapPi(a)
        return (a + math.pi) % (2 * math.pi) - math.pi
    end
    track(RS.Heartbeat:Connect(function(dt)
        local sb, mw = X.sb, X.mw
        -- failsafe: kalo event Ended telat/ilang, state input sendiri yang jadi patokan
        if mw.held and drag and drag.input and drag.input.UserInputState == Enum.UserInputState.End then
            mw.held, drag.input = false, nil
            if mwSync then mwSync() end
        end
        local active = mw.latch or mw.held
        if not (sb.on or active or mw.rot) then return end
        local ch, hum, hrp = myChar()
        if not ch then mw.yaw = nil return end
        local md = hum.MoveDirection
        local moving = md.Magnitude > 0.1 and not hum.Sit
        if active then
            if hum.AutoRotate then hum.AutoRotate = false end
            mw.rot = true
            local lv = hrp.CFrame.LookVector
            if not mw.yaw then mw.yaw = math.atan2(-lv.X, -lv.Z) end
            if moving then
                mw.t = mw.t + dt
                local target = math.atan2(md.X, md.Z) -- yaw arah KEBALIK gerak (look = -md)
                mw.yaw = mw.yaw + wrapPi(target - mw.yaw) * (1 - math.exp(-dt * mw.smooth))
                local wob = math.sin(mw.t * mw.freq * 2 * math.pi) * math.rad(mw.swing)
                hrp.CFrame = CFrame.new(hrp.Position) * CFrame.Angles(0, mw.yaw + wob, 0)
            end
        else
            mw.yaw = nil
            if mw.rot then
                mw.rot = false
                hum.AutoRotate = true
            end
        end
        if sb.on and moving then
            hrp.CFrame = hrp.CFrame + md * (hum.WalkSpeed * sb.pct / 100 * dt)
        end
    end))

    -- ===== Gate Auto Play: cuma jalan kalo lu Survivor yang BENERAN lagi main =====
    -- roleOf() default-nya "survivor" kalo ga nemu team/atribut, jadi spectator & lobby ikut kebaca survivor.
    -- Syarat: ada generator hidup di workspace, bukan spectator, ga lagi nonton orang lain, role survivor.
    local mAt, mVal, mWhy = 0, false, "belum ada match"
    local function inMatch()
        local now = os.clock()
        if now - mAt < 0.4 then return mVal, mWhy end
        mAt = now
        local live = false
        for g in pairs(found.generator) do
            if g.Parent and g:IsDescendantOf(workspace) then live = true break end
        end
        local okS, spec = pcall(isSpectator, lp)
        local cam = workspace.CurrentCamera
        local cs = cam and cam.CameraSubject
        local ch = lp.Character
        local watching = false
        if cs and ch and not cs:IsDescendantOf(ch) then
            local mdl = cs:FindFirstAncestorOfClass("Model")
            local owner = mdl and Players:GetPlayerFromCharacter(mdl)
            watching = owner ~= nil and owner ~= lp
        end
        if not live then mVal, mWhy = false, "belum ada match"
        elseif okS and spec then mVal, mWhy = false, "lagi spectator"
        elseif watching then mVal, mWhy = false, "lagi nonton orang lain"
        elseif lp:GetAttribute("RoundSurvivor") == false then mVal, mWhy = false, "bukan survivor ronde ini"
        elseif myRole() ~= "survivor" then mVal, mWhy = false, "bukan Survivor"
        else mVal, mWhy = true, "" end
        return mVal, mWhy
    end

    -- arah kabur: coba 8 arah, pilih yang paling lowong + paling jauh dari Killer (bukan lurus nabrak tembok)
    local fleeRP = RaycastParams.new()
    fleeRP.FilterType = Enum.RaycastFilterType.Exclude
    fleeRP.RespectCanCollide = true
    local function fleeDir(ch, hrp, away, prev)
        local ex = {ch}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then ex[#ex + 1] = p.Character end
        end
        fleeRP.FilterDescendantsInstances = ex
        local best, bestScore = away, -math.huge
        for i = 0, 7 do
            local dir = CFrame.Angles(0, math.rad(i * 45), 0):VectorToWorldSpace(away)
            local r = workspace:Raycast(hrp.Position, dir * 30, fleeRP)
            local score = (r and r.Distance or 30) + dir:Dot(away) * 20 + (prev and dir:Dot(prev) * 10 or 0)
            if score > bestScore then best, bestScore = dir, score end
        end
        return best
    end

    -- ===== Tombol melayang ↑↓ (toggle moonwalk, bisa digeser) =====
    mwSync = function()
        if not fbBtn then return end
        local on = X.mw.latch or X.mw.held
        if X.mw.move then
            fbBtn.BackgroundColor3 = Color3.fromRGB(60, 90, 160)
            fbBtn.TextColor3 = Color3.fromRGB(240, 240, 240)
        else
            fbBtn.BackgroundColor3 = on and Color3.fromRGB(245, 245, 245) or Color3.fromRGB(28, 28, 28)
            fbBtn.TextColor3 = on and Color3.fromRGB(12, 12, 12) or Color3.fromRGB(240, 240, 240)
        end
    end
    mwBtnClear = function()
        drag.input = nil
        X.mw.held = false
        if fbGui then pcall(function() fbGui:Destroy() end) end
        fbGui, fbBtn = nil, nil
    end
    mwBtnBuild = function()
        mwBtnClear()
        if not X.mw.btn or not running then return end
        local g = Instance.new("ScreenGui")
        g.Name = "JinFun"
        g.ResetOnSpawn = false
        g.IgnoreGuiInset = true
        g.DisplayOrder = 21
        attach(g)
        fbGui = g
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
        local b = Instance.new("TextButton")
        b.Name = "MW"
        b.Size = UDim2.fromOffset(52, 52)
        b.Position = X.mw.pos or UDim2.fromOffset(math.max(0, vp.X - 96), math.floor(vp.Y * 0.5))
        b.AutoButtonColor = false
        b.Active = true
        b.Text = "\u{2191}\u{2193}"
        b.TextSize = 24
        b.Font = Enum.Font.SourceSansBold
        b.BorderSizePixel = 0
        local uc = Instance.new("UICorner")
        uc.CornerRadius = UDim.new(0.5, 0)
        uc.Parent = b
        local st = Instance.new("UIStroke")
        st.Color = Color3.fromRGB(90, 90, 90)
        st.Thickness = 1.5
        st.Parent = b
        b.Parent = g
        fbBtn = b
        mwSync()
        b.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                drag.input, drag.moved = i, false
                drag.from, drag.startPos = i.Position, b.AbsolutePosition
                if not X.mw.move then
                    X.mw.held = true
                    mwSync()
                end
            end
        end)
    end
    -- listener global dibuat sekali; pakai input object yang sama biar jempol joystick ga ikut narik tombol
    track(UIS.InputChanged:Connect(function(i)
        local d = drag.input
        if not d or not fbBtn or not X.mw.move then return end
        local isMouse = d.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement
        if not (isMouse or i == d) then return end
        local delta = i.Position - drag.from
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
        local x = math.clamp(drag.startPos.X + delta.X, 0, math.max(0, vp.X - 52))
        local y = math.clamp(drag.startPos.Y + delta.Y, 0, math.max(0, vp.Y - 52))
        fbBtn.Position = UDim2.fromOffset(x, y)
        X.mw.pos = fbBtn.Position
    end))
    track(UIS.InputEnded:Connect(function(i)
        local d = drag.input
        if not d then return end
        if i == d or (d.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseButton1) then
            drag.input = nil
            if X.mw.held then
                X.mw.held = false
                mwSync()
            end
        end
    end))

    -- ===== Auto Play (Survivor): generator terdekat -> repair -> exit gate, menghindar kalau Killer dekat =====
    local ap = X.ap
    local apLbl

    local function apBtnUp()
        local b = ap.btn
        ap.btn = nil
        if b and b.Parent then pcall(btnFire, b, "Up") end
    end
    local function apRelease()
        local p = ap.held
        ap.held = nil
        if p then pcall(function() p:InputHoldEnd() end) end
        apBtnUp()
    end

    -- Jalur dihitung di thread terpisah (ComputeAsync yield -> dulu karakter berhenti tiap re-path = "sendat"),
    -- gerak sebenernya diurus apSteer di Heartbeat: selalu ngarah ke titik look-ahead ~9 stud di depan.
    local function apRepath(hrp, pos)
        if ap.computing then return end
        ap.computing = true
        local from = hrp.Position
        task.spawn(function()
            local path = PathfindingService:CreatePath({AgentRadius = 2, AgentHeight = 5, AgentCanJump = true})
            local ok = pcall(function() path:ComputeAsync(from, pos) end)
            if ok and path.Status == Enum.PathStatus.Success then
                ap.wps, ap.wi = path:GetWaypoints(), 2
            else
                ap.wps = nil
            end
            ap.wpsGoal, ap.pathAt, ap.computing = pos, os.clock(), false
        end)
    end
    local function apGoTo(hum, hrp, pos)
        local now = os.clock()
        if now - ap.walkAt > 1 then ap.sprN = 0 end -- segmen jalan baru
        ap.dest, ap.walkAt = pos, now
        local goalMoved = (not ap.wpsGoal) or (ap.wpsGoal - pos).Magnitude > 6
        local pathEnded = ap.wps and ap.wi > #ap.wps
        if goalMoved or ((not ap.wps or pathEnded) and now - ap.pathAt > 1.5) then
            apRepath(hrp, pos)
        end
        -- deteksi nyangkut: 2 detik hampir ga gerak -> lompat + hitung ulang jalur
        if now - ap.lastCheck > 2 then
            if ap.lastPos and (hrp.Position - ap.lastPos).Magnitude < 1.5 then
                hum.Jump = true
                ap.wps = nil
                ap.pathAt = 0
            end
            ap.lastPos, ap.lastCheck = hrp.Position, now
        end
    end
    local steerAt = 0
    track(RS.Heartbeat:Connect(function()
        if not ap.on or not ap.dest then return end
        local now = os.clock()
        if now - ap.walkAt > 0.4 or now - steerAt < 0.03 then return end
        steerAt = now
        local ch, hum, hrp = myChar()
        if not ch then return end
        local pos = hrp.Position
        local function hd(v) return Vector3.new(v.X - pos.X, 0, v.Z - pos.Z).Magnitude end
        local wps, target = ap.wps, ap.dest
        if wps and #wps > 0 then
            local n = #wps
            local wi = math.clamp(ap.wi, 1, n)
            while wi < n and (hd(wps[wi].Position) < 3 or hd(wps[wi + 1].Position) < hd(wps[wi].Position)) do wi = wi + 1 end
            ap.wi = wi
            local j = wi
            while j < n and hd(wps[j + 1].Position) < 9
                and wps[j + 1].Action ~= Enum.PathWaypointAction.Jump and wps[j].Action ~= Enum.PathWaypointAction.Jump do
                j = j + 1
            end
            target = wps[j].Position
            if wps[wi].Action == Enum.PathWaypointAction.Jump and hd(wps[wi].Position) < 5 then hum.Jump = true end
        end
        hum:MoveTo(target)
    end))
    -- lari: pencet tombol sprint game cuma kalo lagi jalan tapi atribut Sprinting belum true (maks 3x per segmen)
    local function apSprint(ch, hrp)
        if not ap.sprint or ch:GetAttribute("Sprinting") == true or ap.sprN >= 3 then return end
        local now = os.clock()
        if now - ap.sprT < 1.2 then return end
        local v = hrp.AssemblyLinearVelocity
        if Vector3.new(v.X, 0, v.Z).Magnitude < 3 then return end
        ap.sprT, ap.sprN = now, ap.sprN + 1
        local b = findMobBtn({"sprint"})
        if b then pcall(btnFire, b, "Tap") end
    end

    local function apStep()
        local ch, hum, hrp = myChar()
        if not ch then setLbl(apLbl, "Status: karakter belum hidup") return end
        local playing, why = inMatch()
        if not playing then
            apRelease()
            ap.wps, ap.goal, ap.mode, ap.goalInst, ap.fleePt = nil, nil, "work", nil, nil
            if ap.active then
                ap.active = false
                pcall(function() hum:MoveTo(hrp.Position) end)
            end
            setLbl(apLbl, "Status: nunggu match (" .. why .. ")")
            return
        end
        ap.active = true
        local ks = killers()
        local okS, key = pcall(survivorState, lp, ch, hum, hrp, ks)
        if okS and (key == "hooked" or key == "knocked") then
            apRelease()
            setLbl(apLbl, key == "hooked" and "Status: lagi digantung" or "Status: lagi jatuh")
            return
        end
        local now = os.clock()
        local k, kd = nearestKiller(hrp.Position)
        local outR = ap.flee * 1.5
        -- STATE: work <-> flee dengan histeresis. Masuk flee di jarak `flee`, baru balik kerja kalo Killer udah
        -- > flee*1.5 DAN minimal 2.5 detik. Sebelumnya batasnya 1 angka, jadi bolak-balik di garis itu.
        if k and kd <= ap.flee and ap.mode ~= "flee" then
            apRelease()
            ap.mode, ap.fleeUntil, ap.fleePt, ap.goalInst = "flee", now + 2.5, nil, nil
            ap.gateT, ap.faced = nil, nil
        end
        if ap.mode == "flee" and not k then ap.mode, ap.fleePt = "work", nil end
        if ap.mode == "flee" then
            if kd <= outR then ap.fleeUntil = math.max(ap.fleeUntil, now + 1) end
            if now >= ap.fleeUntil then
                ap.mode, ap.fleePt = "work", nil
            else
                apRelease()
                ap.wps = nil
                -- titik kabur di-commit ~1.2 detik, bukan dihitung ulang tiap langkah
                if not ap.fleePt or now - ap.fleeAt > 1.2 or (hrp.Position - ap.fleePt).Magnitude < 4 then
                    local away = hrp.Position - k.hrp.Position
                    away = Vector3.new(away.X, 0, away.Z)
                    if away.Magnitude < 0.1 then away = Vector3.new(1, 0, 0) end
                    local dir = fleeDir(ch, hrp, away.Unit, ap.fleeVec)
                    ap.fleeVec, ap.fleePt, ap.fleeAt = dir, hrp.Position + dir * 40, now
                end
                ap.walkAt = 0
                hum:MoveTo(ap.fleePt)
                if now - ap.fleeAt < 0.5 then ap.sprN = 0 end
                apSprint(ch, hrp)
                setLbl(apLbl, "Status: menghindar dari Killer (" .. math.floor(kd) .. "m)")
                return
            end
        end
        -- pilih target: generator yang AMAN (jauh dari Killer), dan tetep di target yang sama sampai selesai
        local function safe(p)
            return not k or (p - k.hrp.Position).Magnitude > ap.flee * 1.1
        end
        -- survivor lain yang kena hit (bukan jatuh/digantung -> itu butuh pickup, bukan heal), dipilih kalau lebih deket dari generator
        local function nearestInjured(pos)
            local best, bestD
            for _, pl in ipairs(Players:GetPlayers()) do
                if pl ~= lp then
                    local c = pl.Character
                    local h = c and c:FindFirstChildOfClass("Humanoid")
                    local hp = c and c:FindFirstChild("HumanoidRootPart")
                    if c and h and hp and h.Health > 0 then
                        local okS, key = pcall(survivorState, pl, c, h, hp, ks)
                        if okS and key == "injured" and safe(hp.Position) then
                            local d = (hp.Position - pos).Magnitude
                            if not bestD or d < bestD then best, bestD = hp, d end
                        end
                    end
                end
            end
            return best, bestD
        end
        local goalInst, goalKind, goalD
        local sticky = ap.goalInst
        if ap.heal and sticky and sticky.Parent and ap.goalKind == "heal" then
            local okS, key = pcall(survivorState, nil, sticky.Parent, sticky.Parent:FindFirstChildOfClass("Humanoid"), sticky, ks)
            if okS and key == "injured" and safe(sticky.Position) then
                goalInst, goalKind, goalD = sticky, "heal", (sticky.Position - hrp.Position).Magnitude
            end
        end
        if not goalInst and ap.heal then
            local hp, d = nearestInjured(hrp.Position)
            if hp then goalInst, goalKind, goalD = hp, "heal", d end
        end
        if not goalInst and sticky and sticky.Parent and ap.goalKind == "gen" then
            local okG, _, done = pcall(genProgress, sticky)
            local sp = posOf(sticky)
            if okG and not done and sp and safe(sp) then
                goalInst, goalKind, goalD = sticky, "gen", (sp - hrp.Position).Magnitude
            end
        end
        local anyGen = false
        if not goalInst then
            goalD = math.huge
            for inst in pairs(found.generator) do
                if inst.Parent then
                    local okG, _, done = pcall(genProgress, inst)
                    if okG and not done then
                        anyGen = true
                        local pos = posOf(inst)
                        if pos and safe(pos) then
                            local d = (pos - hrp.Position).Magnitude
                            if d < goalD then goalInst, goalKind, goalD = inst, "gen", d end
                        end
                    end
                end
            end
        else
            anyGen = true
        end
        if not goalInst and anyGen then
            apRelease()
            ap.wps = nil
            hum:MoveTo(hrp.Position)
            setLbl(apLbl, "Status: semua generator deket Killer, nunggu")
            return
        end
        if not goalInst then
            for inst in pairs(found.gate) do
                if inst.Parent then
                    local pos = posOf(inst)
                    if pos then
                        local d = (pos - hrp.Position).Magnitude
                        if d < goalD then goalInst, goalKind, goalD = inst, "gate", d end
                    end
                end
            end
        end
        ap.goalInst, ap.goalKind = goalInst, goalKind
        if not goalInst then
            apRelease()
            setLbl(apLbl, "Status: generator/gate belum ketemu")
            return
        end
        local pos, reach = workPoint(goalInst, goalKind, hrp.Position)
        pos = pos or posOf(goalInst)
        local dW = Vector3.new(pos.X - hrp.Position.X, 0, pos.Z - hrp.Position.Z).Magnitude
        if dW > reach then
            apRelease()
            ap.faced = nil
            apGoTo(hum, hrp, pos)
            apSprint(ch, hrp)
            setLbl(apLbl, goalKind == "gen" and "Status: menuju generator"
                or goalKind == "heal" and ("Status: menuju " .. (goalInst.Parent and goalInst.Parent.Name or "teman"))
                or "Status: menuju exit gate")
            return
        end
        ap.lastPos = nil
        ap.walkAt = 0 -- udah nyampe: steering berhenti
        -- hadap generator sekali tiap nyampe
        if goalKind == "gen" and ap.faced ~= goalInst then
            ap.faced = goalInst
            local c = posOf(goalInst)
            if c then pcall(function() hrp.CFrame = CFrame.lookAt(hrp.Position, Vector3.new(c.X, hrp.Position.Y, c.Z)) end) end
        end
        -- gate: tuas ditekan, 6 detik kemudian jalan keluar
        if goalKind == "gate" and not ap.gateT then ap.gateT = now end
        if goalKind == "gate" and now - ap.gateT > 6 then
            apRelease()
            hum:MoveTo(posOf(goalInst) or pos)
            setLbl(apLbl, "Status: jalan lewat exit gate")
            return
        end
        -- ProximityPrompt kalo ada (di build ini ga ada: interaksi lewat tombol action)
        local p = ap.held
        if not (p and p.Parent and p.Enabled) then
            if p then
                ap.held = nil
                pcall(function() p:InputHoldEnd() end)
            end
            local pwords = goalKind == "gen" and {"repair", "fix", "perbaik"}
                or goalKind == "heal" and {"heal", "bandage", "rawat"}
                or {"open", "exit", "buka"}
            p = pickPrompt(goalInst, pwords)
            if p then
                ap.held = p
                if not pcall(function() p:InputHoldBegin() end) then
                    ap.held = nil
                    pressPrompt(p)
                end
            end
        end
        if not ap.held then
            -- tombol action HP -> handler SurvivorController. Ditekan sekali; ditekan lagi HANYA kalo gen ga lagi diperbaiki
            -- (PlayersRepairingCount = 0, atau progress mandek 3 detik), biar ga ke-toggle bolak-balik.
            -- heal: BELUM ADA atribut progress yang terverifikasi di scan, jadi cuma ditekan 1x lalu dibiarkan
            -- sampai target sembuh/ganti/keluar jangkauan. Kalau ternyata harus ditekan ulang, kasih tau buat disesuaikan.
            local b = findMobBtn({"action"})
            if b then
                local need = ap.btn ~= b
                if not need and goalKind == "gen" and now - ap.btnT > 1.5 then
                    local cnt = tonumber(goalInst:GetAttribute("PlayersRepairingCount")) or 0
                    local pr = select(1, genProgress(goalInst)) or 0
                    if cnt == 0 or (now - ap.btnT > 3 and pr <= ap.btnProg + 0.0005) then need = true end
                end
                if need then
                    local n, who = btnFire(b, "Down", ONLY_SURV)
                    if n > 0 then
                        ap.btn, ap.btnWho, ap.btnT = b, who, now
                        ap.btnProg = goalKind == "gen" and (select(1, genProgress(goalInst)) or 0) or 0 -- progress cuma ada di generator (gate/heal bukan model generator)
                    end
                end
            end
        elseif ap.btn then
            apBtnUp()
        end
        if ap.held or ap.btn then
            local via = ap.btn and (" via tombol " .. ap.btn.Name .. " [" .. tostring(ap.btnWho) .. "]") or ""
            local base = goalKind == "gen" and "Status: memperbaiki generator"
                or goalKind == "heal" and ("Status: menyembuhkan " .. (goalInst.Parent and goalInst.Parent.Name or "teman"))
                or "Status: membuka exit gate"
            setLbl(apLbl, base .. via)
        else
            hum:MoveTo(hrp.Position)
            local nm = goalKind == "heal" and (goalInst.Parent and goalInst.Parent.Name or "teman") or goalInst.Name
            setLbl(apLbl, "Status: tombol action ga kepencet di " .. nm .. "")
        end
    end

    local function apLoop()
        while running and ap.on do
            local ok, err = pcall(apStep)
            if not ok then setLbl(apLbl, "Status: error " .. tostring(err):sub(1, 40)) end
            task.wait(0.1)
        end
        ap.thread = nil
        apRelease()
    end

    local function apSet(v)
        ap.on = v and true or false
        if ap.on then
            if not ap.thread then ap.thread = task.spawn(apLoop) end
        else
            apRelease()
            ap.wps, ap.goal, ap.mode, ap.goalInst, ap.fleePt = nil, nil, "work", nil, nil
            local ch, hum, hrp = myChar()
            if hum then pcall(function() hum:MoveTo(hrp.Position) end) end
            setLbl(apLbl, "Status: mati")
        end
    end

    -- ===== Crosshair custom (dibangun dari Frame, tanpa asset ID) =====
    local CH_COL = {
        Putih = Color3.fromRGB(255, 255, 255), Merah = Color3.fromRGB(255, 60, 60),
        Hijau = Color3.fromRGB(60, 255, 120), Biru = Color3.fromRGB(70, 150, 255),
        Kuning = Color3.fromRGB(255, 235, 0), Cyan = Color3.fromRGB(0, 230, 255),
        Pink = Color3.fromRGB(255, 105, 180),
    }
    local chGui = nil
    local function chClear()
        if chGui then
            pcall(function() chGui:Destroy() end)
            chGui = nil
        end
    end
    local function chBuild()
        chClear()
        local c = X.ch
        if not c.on or not running then return end
        local col = CH_COL[c.color] or CH_COL.Putih
        local g = Instance.new("ScreenGui")
        g.Name = "JinCrosshair"
        g.ResetOnSpawn = false
        g.IgnoreGuiInset = true
        g.DisplayOrder = 20
        attach(g)
        chGui = g
        local root = Instance.new("Frame")
        root.Name = "Root"
        root.BackgroundTransparency = 1
        root.AnchorPoint = Vector2.new(0.5, 0.5)
        root.Position = UDim2.new(0.5, c.ox, 0.5, c.oy)
        root.Size = UDim2.fromOffset(0, 0)
        root.Parent = g
        local function piece(w, h, x, y, rot, round, plain)
            local f = Instance.new("Frame")
            f.BackgroundColor3 = col
            f.BorderSizePixel = 0
            f.AnchorPoint = Vector2.new(0.5, 0.5)
            f.Size = UDim2.fromOffset(w, h)
            f.Position = UDim2.fromOffset(x, y)
            f.Rotation = rot or 0
            if not plain then
                local st = Instance.new("UIStroke")
                st.Color = Color3.fromRGB(0, 0, 0)
                st.Thickness = 1
                st.Transparency = 0.4
                st.Parent = f
            end
            if round then
                local uc = Instance.new("UICorner")
                uc.CornerRadius = UDim.new(0.5, 0)
                uc.Parent = f
            end
            f.Parent = root
            return f
        end
        local L, T, G = c.size, c.thick, c.gap
        local style = c.style
        if style == "Plus" or style == "Plus + titik" then
            piece(T, L, 0, -(G + L / 2))
            piece(T, L, 0, G + L / 2)
            piece(L, T, -(G + L / 2), 0)
            piece(L, T, G + L / 2, 0)
            if style == "Plus + titik" then piece(T + 1, T + 1, 0, 0, 0, true) end
        elseif style == "Titik" then
            piece(T * 2, T * 2, 0, 0, 0, true)
        elseif style == "Silang (X)" then
            piece(T, L * 2, 0, 0, 45)
            piece(T, L * 2, 0, 0, -45)
        elseif style == "Lingkaran" then
            local ring = piece(L * 2, L * 2, 0, 0, 0, true, true)
            ring.BackgroundTransparency = 1
            local rs = Instance.new("UIStroke")
            rs.Color = col
            rs.Thickness = T
            rs.Parent = ring
        end
    end

    -- ===== Riot Shield: belok enteng pas rush + auto nyeruduk Killer =====
    -- TERBUKTI dari dump RiotShieldClient utuh + scan3 (2026-12-06):
    --  * Rush 100% di client: BindToRenderStep("Rush", Character+1). Arah = variabel lokal "heading" (Vector3 datar, awalnya LookVector HRP).
    --    Tiap frame: heading diputar ke arah JOYSTICK (MoveDirection) dgn laju 3.5 -> 2.0 rad/dtk (linear sepanjang ramp 4 dtk; 2.0 pas dash),
    --    lalu HRP.CFrame = lookAt(heading) dan LinearVelocity = heading * kecepatan (10 -> 17 stud/dtk, dash 22). Kamera ga ngaruh.
    --  * Scan3 cocok: laju belok badan ~120 derajat/dtk, arah kecepatan = arah badan (selisih rata-rata 2 derajat), kamera rata-rata 27 derajat meleset.
    --  * Karena HRP.CFrame ditimpa game tiap frame, muter HRP dari luar percuma. Yang bisa diubah: upvalue heading (debug.setupvalue) atau input joystick.
    --  * Tombol item HP = "Gui-mob" (Survivor-mob.Controls). Tekan lagi pas rush >= 3 dtk = dash 22 stud/dtk selama 3 dtk. Cooldown 50 dtk.
    -- Mode steering: "upvalue" (cari closure Rush lewat getgc, tulis heading langsung) atau "joystick" (cadangan: Humanoid:Move, kena batas belok game).
    -- BELUM DIUJI di game: pencarian closure lewat getgc/debug.info/debug.getupvalues di executor lo.
    local rsLbl, apReg, rsSet, rsGui, rsBtn, rsSync, rsBtnBuild, rsBtnClear
    local rsh = {turn = false, ram = false, smooth = 24, turnDeg = 400, mode = nil, rushAt = 0, dashAt = 0, range = 150, stand = 45, dest = nil, wps = nil, wi = 2, wpsGoal = nil,
        pathAt = 0, computing = false, walkAt = 0, lastPos = nil, lastCheck = 0, thread = nil, stun = false, scanning = false,
        dumping = false, aim = false, tgt = nil, tgtAt = 0, tipAt = 0, wasCharge = false, cdUntil = 0, autoPress = true, pressAt = 0, pressN = 0, once = true, btn = true, move = false, pos = nil, armAt = 0}
    X.rs = rsh
    local rsRP = RaycastParams.new()
    rsRP.FilterType = Enum.RaycastFilterType.Exclude
    local function rsHas()
        local it = S.ctx and S.ctx.item or ""
        return it:find("riot", 1, true) ~= nil
    end
    -- lagi charge = gerak dikunci game + badan beneran bergerak (biar ga ke-trigger pas lagi repair generator)
    local function rsCharging(ch, hrp)
        if ch:GetAttribute("MovementLocked") ~= true then return false end
        local v = hrp.AssemblyLinearVelocity
        return Vector3.new(v.X, 0, v.Z).Magnitude > 3
    end
    local function rsRepath(hrp, pos)
        if rsh.computing then return end
        rsh.computing = true
        local from = hrp.Position
        task.spawn(function()
            pcall(function()
                local path = PathfindingService:CreatePath({AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = true})
                path:ComputeAsync(from, pos)
                if path.Status == Enum.PathStatus.Success then
                    rsh.wps, rsh.wi = path:GetWaypoints(), 2
                else
                    rsh.wps = nil
                end
            end)
            rsh.wpsGoal, rsh.pathAt, rsh.computing = pos, os.clock(), false
        end)
    end
    -- sebelum rush: badan muter halus ngadep killer (heading awal rush = LookVector HRP). Pas rush game nimpa CFrame tiap frame, jadi skip.
    track(RS.Heartbeat:Connect(function(dt)
        if not (running and rsh.ram and rsh.aim and rsh.tgt and os.clock() - rsh.tgtAt < 0.4 and rsHas()) then return end
        local ch, _, hrp = myChar()
        if not ch or hrp:FindFirstChild("RushVelocity") or ch:GetAttribute("MovementLocked") == true then return end
        local d = rsh.tgt - hrp.Position
        if Vector3.new(d.X, 0, d.Z).Magnitude < 0.5 then return end
        local lv = hrp.CFrame.LookVector
        local cur = math.atan2(-lv.X, -lv.Z)
        local nw = cur + wrapPi(math.atan2(-d.X, -d.Z) - cur) * (1 - math.exp(-dt * rsh.smooth))
        hrp.CFrame = CFrame.new(hrp.Position) * CFrame.Angles(0, nw, 0)
    end))
    -- cari closure render-step "Rush" punya RiotShieldClient: upvalue-nya memuat LinearVelocity "RushVelocity" yang lagi aktif + satu Vector3 (heading)
    local gupv = (debug and debug.getupvalues) or getupvalues
    local supv = (debug and debug.setupvalue) or setupvalue
    local rsCl = {f = nil, idx = nil, lv = nil, busy = false}
    local function rsFindRush(rv)
        if rsCl.lv == rv then return rsCl.f and rsCl or nil end -- tiap RushVelocity baru cuma dicari sekali
        if rsCl.busy or not (getgc and gupv and supv and debug and debug.info) then return nil end
        rsCl.lv, rsCl.f, rsCl.idx, rsCl.busy = rv, nil, nil, true
        task.spawn(function()
            pcall(function()
                local fns = getgc()
                for i = 1, #fns do
                    local f = fns[i]
                    if type(f) == "function" then
                        local okS, src = pcall(debug.info, f, "s")
                        if okS and type(src) == "string" and src:find("RiotShieldClient", 1, true) then
                            local okU, ups = pcall(gupv, f)
                            if okU and type(ups) == "table" then
                                local hit, vidx
                                for k, v in pairs(ups) do
                                    if v == rv then hit = true elseif typeof(v) == "Vector3" and not vidx then vidx = k end
                                end
                                if hit and vidx then
                                    rsCl.f, rsCl.idx = f, vidx
                                    break
                                end
                            end
                        end
                    end
                    if i % 4000 == 0 then task.wait() end
                end
            end)
            rsCl.busy = false
        end)
        return nil
    end
    -- steering pas rush, dijalankan SEBELUM render-step Rush game (Character) biar heading kita yang dipakai frame itu.
    -- ram: arahin heading ke killer. turn: bantu heading muter ke arah joystick lebih cepat dari batas game.
    pcall(function() RS:UnbindFromRenderStep("JinRsSteer") end)
    RS:BindToRenderStep("JinRsSteer", Enum.RenderPriority.Character.Value, function(dt)
        if not (running and (rsh.turn or rsh.ram) and rsHas()) then rsh.mode = nil return end
        local ch, hum, hrp = myChar()
        local rv = ch and hrp:FindFirstChild("RushVelocity")
        if not rv then rsh.mode = nil return end
        local want
        if rsh.ram and rsh.aim and rsh.tgt and os.clock() - rsh.tgtAt < 0.4 then
            local d = rsh.tgt - hrp.Position
            local f = Vector3.new(d.X, 0, d.Z)
            if f.Magnitude > 0.5 then want = f.Unit end
        elseif rsh.turn then
            local md = hum.MoveDirection
            local f = Vector3.new(md.X, 0, md.Z)
            if f.Magnitude > 0.2 then want = f.Unit end
        end
        local cl = rsFindRush(rv)
        if not cl then
            rsh.mode = "joystick"
            if want and rsh.ram then hum:Move(want, false) end
            return
        end
        rsh.mode = "upvalue"
        if not want then return end
        local okU, ups = pcall(gupv, cl.f)
        local h = okU and type(ups) == "table" and ups[cl.idx]
        if typeof(h) ~= "Vector3" then return end
        local a = math.atan2(h.X * want.Z - h.Z * want.X, h.X * want.X + h.Z * want.Z)
        local cap = math.rad(rsh.turnDeg) * dt
        local step = math.clamp(a, -cap, cap)
        if math.abs(step) > 1e-4 then
            local nh = (CFrame.Angles(0, -step, 0) * CFrame.new(h)).Position -- konvensi putar sama kayak script game
            nh = Vector3.new(nh.X, 0, nh.Z)
            if nh.Magnitude > 0.01 then pcall(supv, cl.f, cl.idx, nh.Unit) end
        end
    end)
    -- steering jalan biasa ke titik look-ahead di jalur (konsep sama kayak Auto Play), cuma dipakai pas NGEDEKETIN killer
    local rsSteerAt = 0
    track(RS.Heartbeat:Connect(function()
        if not rsh.ram or not rsh.dest then return end
        local now = os.clock()
        if now - rsh.walkAt > 0.4 or now - rsSteerAt < 0.03 then return end
        rsSteerAt = now
        local ch, hum, hrp = myChar()
        if not ch then return end
        local pos = hrp.Position
        local function hd(v) return Vector3.new(v.X - pos.X, 0, v.Z - pos.Z).Magnitude end
        local wps, target = rsh.wps, rsh.dest
        if wps and #wps > 0 then
            local n = #wps
            local wi = math.clamp(rsh.wi, 1, n)
            while wi < n and (hd(wps[wi].Position) < 3 or hd(wps[wi + 1].Position) < hd(wps[wi].Position)) do wi = wi + 1 end
            rsh.wi = wi
            local j = wi
            while j < n and hd(wps[j + 1].Position) < 9
                and wps[j + 1].Action ~= Enum.PathWaypointAction.Jump and wps[j].Action ~= Enum.PathWaypointAction.Jump do
                j = j + 1
            end
            target = wps[j].Position
            if wps[wi].Action == Enum.PathWaypointAction.Jump and hd(wps[wi].Position) < 5 then hum.Jump = true end
        end
        hum:MoveTo(target)
    end))
    -- berhenti: mode sekali jalan (default) -> RAM mati + notif; mode terus -> cuma ganti status
    local function rsHalt(msg)
        rsh.dest = nil
        if rsh.once then
            rsSet(false)
            notify("Riot Shield", msg)
        else
            setLbl(rsLbl, "Status: " .. msg)
        end
    end
    local function rsStep()
        rsh.aim = false
        if ap.on then rsh.dest = nil setLbl(rsLbl, "Status: Auto Play lagi nyala, matiin dulu") return end
        local ch, hum, hrp = myChar()
        if not ch then rsHalt("karakter belum hidup") return end
        local playing, why = inMatch()
        if not playing then rsHalt("belum di match (" .. why .. ")") return end
        if not rsHas() then rsHalt("Riot Shield belum dipegang") return end
        local okS, key = pcall(survivorState, lp, ch, hum, hrp, killers())
        if okS and (key == "hooked" or key == "knocked") then
            rsHalt(key == "hooked" and "lagi digantung" or "lagi jatuh")
            return
        end
        local now = os.clock()
        local charging = rsCharging(ch, hrp)
        if charging and not rsh.wasCharge then rsh.rushAt, rsh.dashAt = now, 0 end
        if rsh.wasCharge and not charging then
            -- rush kelar (nabrak tembok / killer / habis dash)
            rsh.wasCharge = false
            if rsh.once then
                rsHalt("Nyeruduk selesai")
                return
            end
        end
        rsh.wasCharge = charging
        local k, kd = nearestKiller(hrp.Position)
        if not k or kd > rsh.range then rsHalt("killer ga ada dalam jarak") return end
        local kc = k.char
        if (kc:GetAttribute("IsStunned") or kc:GetAttribute("Stunned")) then
            local fresh = not rsh.stun
            rsh.stun = true
            rsh.dest = nil
            if not charging then pcall(function() hum:MoveTo(hrp.Position) end) end
            if fresh and rsh.once then
                rsHalt("Killer ke-STUN")
                return
            end
            if fresh then notify("Riot Shield", "Killer ke-STUN") end
            setLbl(rsLbl, "Status: killer lagi stun")
            return
        end
        rsh.stun = false
        if not charging and not rsh.aim and now - rsh.armAt > 25 and rsh.once then rsHalt("kelamaan ngejar, dibatalin") return end
        local kv = k.hrp.AssemblyLinearVelocity
        local lead = math.min(kd / math.max(hum.WalkSpeed, 10), 0.5)
        local tgt = k.hrp.Position + Vector3.new(kv.X, 0, kv.Z) * lead
        rsh.tgt, rsh.tgtAt = tgt, now
        if charging then
            rsh.dest = nil
            rsh.aim = true
            rsh.pressN = 0
            -- dash (22 stud/dtk) baru bisa setelah rush >= 3 dtk; game nolak sendiri kalau belum waktunya, jadi aman ditekan
            if rsh.autoPress and now - rsh.rushAt > 3.2 and kd > 10 and now - rsh.dashAt > 1.5 then
                local b = findMobBtn({"gui-mob"})
                if b then
                    rsh.dashAt = now
                    btnFire(b, "Down")
                end
            end
            setLbl(rsLbl, ("Status: CHARGE, mode %s (%dm)"):format(tostring(rsh.mode or "-"), math.floor(kd)))
            return
        end
        if kd <= rsh.stand then
            rsh.dest = nil
            rsh.aim = true
            pcall(function() hum:MoveTo(hrp.Position) end)
            -- tunggu badan ngadep killer (heading awal rush = LookVector HRP), baru tap item
            local d = tgt - hrp.Position
            local want = math.atan2(-d.X, -d.Z)
            local lv = hrp.CFrame.LookVector
            local bodyErr = math.abs(wrapPi(want - math.atan2(-lv.X, -lv.Z)))
            if bodyErr > 0.2 then
                setLbl(rsLbl, ("Status: ngarahin ke killer (%dm)"):format(math.floor(kd)))
                return
            end
            if not rsh.autoPress then
                if now - rsh.tipAt > 10 then
                    rsh.tipAt = now
                    notify("Riot Shield", "Posisi pas: TEKAN item sekarang buat mulai charge")
                end
                setLbl(rsLbl, ("Status: siap, TEKAN item buat charge (%dm)"):format(math.floor(kd)))
                return
            end
            if now - rsh.pressAt > 2 then
                local b = findMobBtn({"gui-mob"})
                if not b then
                    rsHalt("tombol item (Gui-mob) ga ketemu, TEKAN item manual")
                    return
                end
                rsh.pressAt = now
                rsh.pressN = rsh.pressN + 1
                btnFire(b, "Down")
                if rsh.pressN >= 3 then
                    rsh.pressN = 0
                    rsHalt("item ga nyala setelah 3x tap (cooldown / lagi sibuk)")
                    return
                end
            end
            setLbl(rsLbl, ("Status: tap item (%dm)"):format(math.floor(kd)))
            return
        end
        if now - rsh.walkAt > 1 then ap.sprN = 0 end -- segmen baru buat apSprint
        rsh.walkAt, rsh.dest = now, tgt
        rsRP.FilterDescendantsInstances = {ch, kc}
        local blocked = workspace:Raycast(hrp.Position, tgt - hrp.Position, rsRP) ~= nil
        if not blocked and kd < 60 then
            rsh.wps, rsh.wpsGoal = nil, nil -- jalan lurus, ga ada objek di antara
        else
            local goalMoved = (not rsh.wpsGoal) or (rsh.wpsGoal - tgt).Magnitude > 8
            local pathEnded = rsh.wps and rsh.wi > #rsh.wps
            if (goalMoved and now - rsh.pathAt > 0.6) or ((not rsh.wps or pathEnded) and now - rsh.pathAt > 1.5) then
                rsRepath(hrp, tgt)
            end
        end
        if now - rsh.lastCheck > 2 then
            if rsh.lastPos and (hrp.Position - rsh.lastPos).Magnitude < 1.5 and kd > 6 then
                hum.Jump = true
                rsh.wps = nil
                rsh.pathAt = 0
            end
            rsh.lastPos, rsh.lastCheck = hrp.Position, now
        end
        apSprint(ch, hrp)
        setLbl(rsLbl, ("Status: ngedeketin killer (%dm)"):format(math.floor(kd)))
    end
    local function rsLoop()
        while running and rsh.ram do
            local ok, err = pcall(rsStep)
            if not ok then setLbl(rsLbl, "Status: error " .. tostring(err):sub(1, 40)) end
            task.wait(0.1)
        end
        rsh.aim = false
        rsh.thread = nil
    end
    rsSet = function(v)
        rsh.ram = v and true or false
        if rsh.ram then
            rsh.armAt, rsh.pressN, rsh.wasCharge, rsh.stun = os.clock(), 0, false, false
            if ap.on then
                if apReg then apReg.set(false) else apSet(false) end
            end
            if not rsh.thread then rsh.thread = task.spawn(rsLoop) end
        else
            rsh.dest, rsh.wps, rsh.stun, rsh.aim = nil, nil, false, false
            local _, hum, hrp = myChar()
            if hum then pcall(function() hum:MoveTo(hrp.Position) end) end
            setLbl(rsLbl, "Status: mati")
        end
        if rsSync then rsSync() end
    end
    -- ===== Tombol RAM melayang (tekan = jalan / batalin, bisa digeser) =====
    local rsDrag = {input = nil, from = nil, startPos = nil}
    rsSync = function()
        if not rsBtn then return end
        if rsh.move then
            rsBtn.BackgroundColor3 = Color3.fromRGB(60, 90, 160)
            rsBtn.TextColor3 = Color3.fromRGB(240, 240, 240)
        else
            rsBtn.BackgroundColor3 = rsh.ram and Color3.fromRGB(245, 245, 245) or Color3.fromRGB(28, 28, 28)
            rsBtn.TextColor3 = rsh.ram and Color3.fromRGB(12, 12, 12) or Color3.fromRGB(240, 240, 240)
        end
    end
    rsBtnClear = function()
        rsDrag.input = nil
        if rsGui then pcall(function() rsGui:Destroy() end) end
        rsGui, rsBtn = nil, nil
    end
    rsBtnBuild = function()
        rsBtnClear()
        if not rsh.btn or not running then return end
        local g = Instance.new("ScreenGui")
        g.Name = "JinRam"
        g.ResetOnSpawn = false
        g.IgnoreGuiInset = true
        g.DisplayOrder = 21
        attach(g)
        rsGui = g
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
        local b = Instance.new("TextButton")
        b.Name = "RAM"
        b.Size = UDim2.fromOffset(52, 52)
        b.Position = rsh.pos or UDim2.fromOffset(math.max(0, vp.X - 96), math.floor(vp.Y * 0.35))
        b.AutoButtonColor = false
        b.Active = true
        b.Text = "RAM"
        b.TextSize = 16
        b.Font = Enum.Font.SourceSansBold
        b.BorderSizePixel = 0
        local uc = Instance.new("UICorner")
        uc.CornerRadius = UDim.new(0.5, 0)
        uc.Parent = b
        local st = Instance.new("UIStroke")
        st.Color = Color3.fromRGB(90, 90, 90)
        st.Thickness = 1.5
        st.Parent = b
        b.Parent = g
        rsBtn = b
        rsSync()
        b.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                rsDrag.input, rsDrag.from, rsDrag.startPos = i, i.Position, b.AbsolutePosition
                if not rsh.move then rsSet(not rsh.ram) end
            end
        end)
    end
    track(UIS.InputChanged:Connect(function(i)
        local d = rsDrag.input
        if not d or not rsBtn or not rsh.move then return end
        local isMouse = d.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement
        if not (isMouse or i == d) then return end
        local delta = i.Position - rsDrag.from
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
        local x = math.clamp(rsDrag.startPos.X + delta.X, 0, math.max(0, vp.X - 52))
        local y = math.clamp(rsDrag.startPos.Y + delta.Y, 0, math.max(0, vp.Y - 52))
        rsBtn.Position = UDim2.fromOffset(x, y)
        rsh.pos = rsBtn.Position
    end))
    track(UIS.InputEnded:Connect(function(i)
        local d = rsDrag.input
        if d and (i == d or (d.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseButton1)) then
            rsDrag.input = nil
        end
    end))
    local function rsStop()
        rsh.turn, rsh.ram, rsh.aim = false, false, false
        rsh.dest, rsh.wps = nil, nil
        pcall(function() RS:UnbindFromRenderStep("JinRsSteer") end)
        if rsBtnClear then rsBtnClear() end
    end
    local function rsWrite(name, txt)
        local path = JH.dir("log") .. name
        local okW = writefile and pcall(writefile, path, txt)
        local okC = setclipboard and pcall(setclipboard, txt)
        notify("Riot Shield", (okW and ("Log: " .. path) or "Log ga bisa ditulis") .. (okC and " | disalin ke clipboard" or ""))
    end
    -- Scan: sampel 12 dtk. PAKAI item (charge) selama sampel. Kolom yaw kecepatan vs badan vs kamera = ketahuan arah rush ngikut yang mana
    local function rsScan()
        if rsh.scanning then return end
        rsh.scanning = true
        task.spawn(function()
            local okAll, errAll = pcall(function()
                local out = {}
                local function add(t) out[#out + 1] = t end
                add("== Riot Shield scan v3 | exec " .. tostring(EXEC) .. " | " .. os.date("%Y-%m-%d %H:%M:%S"))
                add("EquippedItem=" .. tostring(lp:GetAttribute("EquippedItem")) .. " | ctx.item=" .. tostring(S.ctx and S.ctx.item))
                local b = findMobBtn({"gui-mob"})
                add("Tombol item Gui-mob: " .. (b and (b:GetFullName() .. " visible=" .. tostring(b.Visible)) or "ga ketemu"))
                notify("Riot Shield", "Scan 12 dtk: PAKAI item (charge), belok pakai joystick/kamera")
                add("-- sampel tiap 0.1 dtk: t | MovementLocked | WalkSpeed | kec datar | yaw kecepatan | yaw badan | yaw kamera | yaw CamLook | |MoveDir|")
                local t0 = os.clock()
                while os.clock() - t0 < 12 and running do
                    local c2, h2, r2 = myChar()
                    if c2 then
                        local lv, v = r2.CFrame.LookVector, r2.AssemblyLinearVelocity
                        local sp = Vector3.new(v.X, 0, v.Z).Magnitude
                        local cam = workspace.CurrentCamera
                        local cv = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
                        local cl = c2:GetAttribute("CamLook")
                        local function dg(x, z) return math.floor(math.deg(math.atan2(-x, -z))) end
                        add(("%.1f | %s | %.1f | %.1f | %d | %d | %d | %d | %.2f"):format(os.clock() - t0,
                            tostring(c2:GetAttribute("MovementLocked")), h2.WalkSpeed, sp, sp > 1 and dg(v.X, v.Z) or 0,
                            dg(lv.X, lv.Z), dg(cv.X, cv.Z), typeof(cl) == "Vector3" and dg(cl.X, cl.Z) or 0, h2.MoveDirection.Magnitude))
                    end
                    task.wait(0.1)
                end
                rsWrite("jin_riot_scan3.txt", table.concat(out, "\n"))
            end)
            rsh.scanning = false
            if not okAll then notify("Riot Shield", "Scan error: " .. tostring(errAll):sub(1, 60)) end
        end)
    end
    -- Dump kode: RiotShieldClient UTUH (versi lama kepotong 40.000 karakter) + ItemRechargeClock (cooldown item)
    local function rsDump()
        if rsh.dumping then return end
        if not decompile then notify("Riot Shield", "Executor ini ga punya decompile") return end
        rsh.dumping = true
        task.spawn(function()
            local okAll, errAll = pcall(function()
                local rss = game:GetService("ReplicatedStorage")
                local out = {}
                for _, pth in ipairs({"Modules/Items/RiotShield/RiotShieldClient", "Modules/ItemRechargeClock"}) do
                    local sc = rss
                    for seg in pth:gmatch("[^/]+") do sc = sc and sc:FindFirstChild(seg) end
                    if sc then
                        local ok, code = pcall(decompile, sc)
                        out[#out + 1] = ("-- ===== %s (%d karakter) =====\n%s"):format(sc:GetFullName(), ok and #code or 0, ok and code or "decompile gagal")
                    else
                        out[#out + 1] = "-- ga ketemu: " .. pth
                    end
                end
                rsWrite("jin_riot_client.txt", table.concat(out, "\n\n"))
            end)
            rsh.dumping = false
            if not okAll then notify("Riot Shield", "Dump error: " .. tostring(errAll):sub(1, 60)) end
        end)
    end

    -- ===== UI =====
    local cAP = tSv:Group("Auto Play (survivor)", 1)
    apLbl = cAP:Label("Status: mati")
    cAP:Toggle("AP_On", "Auto Play", false, function(v) apSet(v) end)
    cAP:Toggle("AP_Sprint", "Lari otomatis (sprint)", true, function(v) ap.sprint = v end)
    cAP:Toggle("AP_Heal", "Heal teman (beta)", false, function(v) ap.heal = v end)
    cAP:Slider("AP_Flee", "Jarak menghindar Killer", 15, 90, 45, 5, function(v) ap.flee = v end, "m")
    cAP:Label("Skill check (F6) biarin ON biar repair jalan. Heal belum dikonfirmasi.")
    local cRS = tSv:Group("Riot Shield", 1)
    rsLbl = cRS:Label("Status: mati")
    cRS:Toggle("RS_Turn", "Belok enteng pas rush (ikut joystick)", false, function(v) rsh.turn = v end)
    cRS:Slider("RS_TurnRate", "Laju belok maks (derajat/dtk, game: 115-200)", 120, 720, 400, 20, function(v) rsh.turnDeg = v end)
    cRS:Toggle("RS_Btn", "Tombol RAM di layar", true, function(v) rsh.btn = v rsBtnBuild() end)
    cRS:Toggle("RS_Move", "Mode geser tombol RAM", false, function(v) rsh.move = v rsSync() end)
    cRS:Toggle("RS_Once", "RAM mati sendiri habis nyeruduk", true, function(v) rsh.once = v end)
    cRS:Slider("RS_Range", "Jarak cari Killer", 30, 300, 150, 10, function(v) rsh.range = v end, "m")
    cRS:Slider("RS_Stand", "Jarak mulai charge", 25, 80, 45, 5, function(v) rsh.stand = v end, "m")
    cRS:Toggle("RS_Press", "Tap tombol item otomatis (HP)", true, function(v) rsh.autoPress = v end)
    cRS:Label("Tombol RAM (melayang): tekan 1x = ngejar killer, ngadep, tap item, nyeruduk, dash setelah 3 dtk, lalu mati sendiri. Tekan lagi = batal. Belum diuji di game.")
    cRS:Button("Scan Riot Shield (kirim log)", rsScan)
    cRS:Button("Dump kode Riot Shield (kirim log)", rsDump)
    apReg = Reg["AP_On"]
    rsh.btn = true
    rsBtnBuild()

    local cMW = tMs:Group("Fun menu", 1)
    cMW:Toggle("MW_On", "Moonwalk (nyala terus)", false, function(v) X.mw.latch = v mwSync() end)
    cMW:Toggle("MW_Btn", "Tombol ↑↓ di layar", true, function(v) X.mw.btn = v mwBtnBuild() end)
    cMW:Toggle("MW_Move", "Mode geser tombol", false, function(v) X.mw.move = v mwSync() end)
    cMW:Slider("MW_Swing", "Ayun kanan-kiri", 0, 60, 28, 2, function(v) X.mw.swing = v end, "°")
    cMW:Slider("MW_Freq", "Kecepatan ayun", 3, 16, 8, 1, function(v) X.mw.freq = v end, "Hz")
    cMW:Slider("MW_Smooth", "Kehalusan putar", 6, 30, 14, 1, function(v) X.mw.smooth = v end)
    cMW:Label("Tahan tombol ↑↓ buat moonwalk. Mode geser buat mindahin tombol.")
    X.mw.btn = true
    mwBtnBuild()

    local cSB = tMs:Group("Speed boost", 1)
    cSB:Toggle("SB_On", "Speed Boost", false, function(v) X.sb.on = v end)
    cSB:Slider("SB_Pct", "Tambahan kecepatan", 5, 100, 15, 5, function(v) X.sb.pct = v end, "%")
    cSB:Label("Geser lewat CFrame. Pakai kecil, server bisa deteksi.")

    local cCH = tMs:Group("Crosshair custom", 2)
    cCH:Toggle("CH_On", "Crosshair", false, function(v) X.ch.on = v chBuild() end)
    cCH:Dropdown("CH_Style", "Bentuk", {"Plus", "Plus + titik", "Titik", "Silang (X)", "Lingkaran"}, "Plus", function(v) X.ch.style = v chBuild() end)
    cCH:Dropdown("CH_Color", "Warna", {"Putih", "Merah", "Hijau", "Biru", "Kuning", "Cyan", "Pink"}, "Putih", function(v) X.ch.color = v chBuild() end)
    cCH:Slider("CH_Size", "Ukuran", 4, 40, 12, 1, function(v) X.ch.size = v chBuild() end, "px")
    cCH:Slider("CH_Thick", "Ketebalan", 1, 6, 2, 1, function(v) X.ch.thick = v chBuild() end, "px")
    cCH:Slider("CH_Gap", "Celah tengah", 0, 20, 4, 1, function(v) X.ch.gap = v chBuild() end, "px")
    cCH:Slider("CH_X", "Geser horizontal", -150, 150, 0, 1, function(v) X.ch.ox = v chBuild() end, "px")
    cCH:Slider("CH_Y", "Geser vertikal", -150, 150, 0, 1, function(v) X.ch.oy = v chBuild() end, "px")

    mwReg = Reg["MW_On"]
    -- toggle yang menghasilkan input / gerak tidak ikut disimpan di config
    for _, id in ipairs({"AP_On", "MW_On", "MW_Move", "SB_On", "RS_Turn", "RS_Move"}) do
        Reg[id] = nil
    end

    S.xRestore = function()
        X.sb.on, X.mw.latch, X.mw.held = false, false, false
        apSet(false)
        pcall(rsStop)
        chClear()
        mwBtnClear()
        local _, mhum = myChar()
        if mhum and X.mw.rot then mhum.AutoRotate = true end
        X.mw.rot = false
    end
end, function(e) warn("[jin] Extras gagal dipasang: " .. tostring(e)) end)

-- ===== Veil lock: ESP target ke-LOCK setelah tombol lempar tombak ditahan >= batas =====
-- Target = survivor yang bakal dipilih Silent Veil. Lingkaran = sudut bidik Silent Veil. Visual aja (ESP + lingkaran).
xpcall(function()
    local RSv = RS
    local UISv = game:GetService("UserInputService")

    -- ---------- pelacak tahan tombol lempar ----------
    local H = {t0 = nil, t1 = nil, name = nil, learn = nil, learning = false}
    S.hold = H
    local LFILE = JH.dir("config") .. "spearbtn.txt"
    if isfile and readfile then
        local okF, has = pcall(isfile, LFILE)
        if okF and has then
            local okR, t = pcall(readfile, LFILE)
            if okR and type(t) == "string" and t ~= "" then H.learn = t end
        end
    end
    -- tombol HP yang jelas bukan lempar tombak
    local EXCL = {"survivor", "attack", "atk", "action", "vault", "drop", "crouch", "sprint", "emote", "chat", "interact", "carry", "hook", "jump", "menu", "pause"}
    local function candidate(id)
        if H.learn then return id == H.learn end
        if id:sub(1, 4) == "key:" then return true end
        -- HP: tombol ability killer = Controls.move1 / move2 (dari scan tombol HP pas jadi Slasher; Veil belum discan)
        local leaf = (id:match("[^%.]+$") or id):lower()
        if leaf:find("^move%d") or leaf:find("abil", 1, true) then return true end
        local n = id:lower()
        for _, w in ipairs(EXCL) do
            if n:find(w, 1, true) then return false end
        end
        return true
    end
    local function pressed(id)
        if S.onBtn then pcall(S.onBtn, id, true) end
        if H.learning then
            H.learning = false
            H.learn = id
            if writefile then pcall(writefile, LFILE, id) end
            notify("Veil lock", "Tombol lempar direkam: " .. id)
            return
        end
        if candidate(id) then H.t0, H.t1, H.name = os.clock(), nil, id end
    end
    local function released(id)
        if S.onBtn then pcall(S.onBtn, id, false) end
        if H.name == id and H.t0 and not H.t1 then H.t1 = os.clock() end
    end
    local hooked = setmetatable({}, {__mode = "k"})
    local function hookBtn(b)
        if hooked[b] or not b:IsA("GuiButton") then return end
        local g = b:FindFirstAncestorOfClass("ScreenGui")
        if not (g and g.Name:lower():find("mob", 1, true)) then return end
        hooked[b] = true
        local id = "btn:" .. (b:GetFullName():gsub("^.*PlayerGui%.", ""))
        b.InputBegan:Connect(function(i)
            local t = i.UserInputType
            if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then pressed(id) end
        end)
        b.InputEnded:Connect(function(i)
            local t = i.UserInputType
            if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then released(id) end
        end)
    end
    local function scanMob()
        for _, g in ipairs(pg:GetChildren()) do
            if g:IsA("ScreenGui") and g.Name:lower():find("mob", 1, true) then
                for _, d in ipairs(g:GetDescendants()) do hookBtn(d) end
            end
        end
    end
    scanMob()
    track(pg.DescendantAdded:Connect(function(d) if d:IsA("GuiButton") then task.defer(hookBtn, d) end end))
    task.spawn(function()
        while running do task.wait(6) pcall(scanMob) end
    end)
    -- keyboard / gamepad: tombol ability dari atribut player (kb_ability1/2, pad_ability1/2)
    local function keyId(i)
        for _, a in ipairs({"kb_ability1", "kb_ability2", "pad_ability1", "pad_ability2"}) do
            local v = lp:GetAttribute(a)
            if type(v) == "string" and v ~= "" and (i.UserInputType.Name == v or i.KeyCode.Name == v) then return "key:" .. v end
        end
        return nil
    end
    track(UISv.InputBegan:Connect(function(i) local k = keyId(i) if k then pressed(k) end end))
    track(UISv.InputEnded:Connect(function(i) local k = keyId(i) if k then released(k) end end))
    -- durasi tahan (detik), nil kalo ga ada tahan yang relevan. held = masih ditahan
    function H.dur()
        if not H.t0 then return nil end
        local now = os.clock()
        if not H.t1 then
            local d = now - H.t0
            if d > 15 then return nil end -- event lepas ilang -> anggap basi
            return d, true
        end
        if now - H.t1 < 0.7 then return H.t1 - H.t0, false end
        return nil
    end
    S.holdDur = function() return (H.dur()) end

    -- ---------- visual ----------
    local VL = {
        on = true, show = true, veilOnly = false,
        colLock = Color3.fromRGB(255, 45, 45), colFov = Color3.fromRGB(255, 255, 255),
        set = {}, tgt = nil,
    }
    S.vlock = VL
    local gui, circ, stroke
    local function circClear()
        if gui then pcall(function() gui:Destroy() end) end
        gui, circ, stroke = nil, nil, nil
    end
    local function circBuild()
        circClear()
        if not VL.show then return end
        local g = Instance.new("ScreenGui")
        g.Name = "JinVeil"
        g.ResetOnSpawn = false
        g.IgnoreGuiInset = true
        g.DisplayOrder = 20
        attach(g)
        local f = Instance.new("Frame")
        f.AnchorPoint = Vector2.new(0.5, 0.5)
        f.Position = UDim2.fromScale(0.5, 0.5)
        f.Size = UDim2.fromOffset(200, 200)
        f.BackgroundTransparency = 1
        f.BorderSizePixel = 0
        f.Visible = false
        pcall(function() f.Interactable = false end)
        local uc = Instance.new("UICorner")
        uc.CornerRadius = UDim.new(0.5, 0)
        uc.Parent = f
        local st = Instance.new("UIStroke")
        st.Thickness = 2
        st.Transparency = 0.25
        st.Color = VL.colFov
        st.Parent = f
        f.Parent = g
        gui, circ, stroke = g, f, st
    end
    -- radius px dari sudut bidik Silent Veil (sudut kamera -> piksel)
    local function circR()
        if S.svPovR then return S.svPovR() end
        return 150
    end
    local function paint(plr, st)
        local v = pvis[plr]
        if not (v and v.hl and v.hl.Parent) then return end
        local c = (st == "lock") and VL.colLock or v.baseCol
        if c then v.hl.FillColor, v.hl.OutlineColor = c, c end
    end

    local actAt, actV = 0, false
    local function active()
        local now = os.clock()
        if now - actAt < 0.5 then return actV end
        actAt = now
        actV = VL.on and not S.lobby and roleOf(lp) == "killer" and S.awake("veil")
            and (not VL.veilOnly or (S.svIsVeil and S.svIsVeil()))
        return actV
    end

    local vlLbl, infoLbl
    local lastTxt, lastInfo, lastT, pickT = "", "", 0, 0
    track(RSv.RenderStepped:Connect(function()
        local now = os.clock()
        if now - lastT < 0.033 then return end
        lastT = now
        if not active() then
            if circ then circ.Visible = false end
            if next(VL.set) then
                local old = VL.set
                VL.set = {}
                for plr in pairs(old) do paint(plr, nil) end
            end
            return
        end
        local ch = lp.Character
        local charging = ch and ch:GetAttribute("VeilSpearCharging") and true or false
        local ev = ch and ch:GetAttribute("EmpoweredSpear")
        local empowered = ev ~= nil and ev ~= false and ev ~= 0
        local newSet = {}
        if charging then
            if now - pickT > 0.12 then
                pickT = now
                local hrp = S.svTarget and S.svTarget()
                VL.tgt = hrp and hrp.Parent and Players:GetPlayerFromCharacter(hrp.Parent) or nil
            end
            if VL.tgt and pvis[VL.tgt] then newSet[VL.tgt] = "lock" end
        else
            VL.tgt = nil
            S.sv.cur = nil
        end
        local old = VL.set
        VL.set = newSet
        for plr, st in pairs(newSet) do if old[plr] ~= st then paint(plr, st) end end
        for plr in pairs(old) do if not newSet[plr] then paint(plr, nil) end end
        if circ then
            circ.Visible = true
            local r = circR()
            if math.abs(circ.AbsoluteSize.X / 2 - r) > 2 then circ.Size = UDim2.fromOffset(r * 2, r * 2) end
            local c = VL.colFov
            if charging then c = empowered and VL.colLock or VL.colFov:Lerp(VL.colLock, 0.5) end
            if stroke.Color ~= c then stroke.Color = c end
        end
        if vlLbl then
            local t
            if charging and VL.tgt then
                t = (empowered and "LOCK (tembus tembok): " or "LOCK: ") .. tostring(VL.tgt.DisplayName)
            elseif charging then
                t = empowered and "Siap, tapi ga ada target di POV" or "Nahan... ga ada target di POV"
            else
                t = "Siap: tahan tombol lempar"
            end
            if t ~= lastTxt then lastTxt = t vlLbl.Text = t end
        end
    end))

    -- ---------- UI ----------
    local cVL = tKill:Group("Veil lock", 2)
    vlLbl = cVL:Label("Siap: tahan tombol lempar")
    cVL:Label("Lingkaran = POV Silent Veil. Survivor terdekat di dalamnya di-lock (merah) pas lempar.")
    circBuild()

    local prevRestore = S.xRestore
    S.xRestore = function()
        if prevRestore then pcall(prevRestore) end
        VL.on = false
        VL.set = {}
        circClear()
    end
end, function(e) warn("[jin] Veil lock gagal dipasang: " .. tostring(e)) end)

-- ===== Spectator counter =====
-- Penanda (dari sampel 2026-11-29): kamera spectator disetel dari arah kamera target, bocor lewat atribut CamLook di karakter spectator.
-- CamLook spectator = arah kamera kita dengan telat ~0.5-1 dtk. Dihitung nonton kita kalau CamLook-nya cocok (dot >= 0.985)
-- dengan salah satu arah kamera kita dalam 2.5 dtk terakhir, di >= 60% dari 8 pengecekan terakhir (0.25 dtk/cek).
-- Cuma diuji dengan 1 spectator. Kalau kita sendiri lagi spectator, hitungan dimatiin (spectator lain bisa nonton target yang sama).
xpcall(function()
    local SP = {on = true, count = 0, prev = 0, st = {}, hist = {}}
    S.sp = SP
    local tabM
    for _, t in ipairs(S.tabList) do
        if t.name == "Misc" then tabM = t break end
    end
    if not tabM then error("tab Misc ga ketemu") end

    -- ---------- overlay: mata kecil + angka (bisa digeser) ----------
    local gui = Instance.new("ScreenGui")
    gui.Name = "JinSpec"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 21
    attach(gui)
    local box = Instance.new("Frame")
    box.Size = UDim2.fromOffset(58, 26)
    box.Position = UDim2.new(0.5, 60, 0, 54)
    box.BackgroundColor3 = Color3.fromRGB(14, 14, 16)
    box.BackgroundTransparency = 0.35
    box.BorderSizePixel = 0
    box.Active = true
    box.Parent = gui
    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(0, 13)
    bc.Parent = box
    local eye = Instance.new("Frame")
    eye.Size = UDim2.fromOffset(18, 11)
    eye.Position = UDim2.fromOffset(9, 7)
    eye.BackgroundTransparency = 1
    eye.Parent = box
    local ec = Instance.new("UICorner")
    ec.CornerRadius = UDim.new(0.5, 0)
    ec.Parent = eye
    local es = Instance.new("UIStroke")
    es.Thickness = 1.5
    es.Color = Color3.fromRGB(235, 235, 235)
    es.Parent = eye
    local pupil = Instance.new("Frame")
    pupil.Size = UDim2.fromOffset(5, 5)
    pupil.AnchorPoint = Vector2.new(0.5, 0.5)
    pupil.Position = UDim2.fromScale(0.5, 0.5)
    pupil.BackgroundColor3 = Color3.fromRGB(235, 235, 235)
    pupil.BorderSizePixel = 0
    pupil.Parent = eye
    local pc = Instance.new("UICorner")
    pc.CornerRadius = UDim.new(0.5, 0)
    pc.Parent = pupil
    local num = Instance.new("TextLabel")
    num.Size = UDim2.fromOffset(24, 26)
    num.Position = UDim2.fromOffset(30, 0)
    num.BackgroundTransparency = 1
    num.Font = Enum.Font.GothamBold
    num.TextSize = 15
    num.TextColor3 = Color3.fromRGB(235, 235, 235)
    num.Text = "0"
    num.Parent = box
    local function paint(n)
        local c = n > 0 and Color3.fromRGB(255, 60, 60) or Color3.fromRGB(235, 235, 235)
        es.Color, pupil.BackgroundColor3, num.TextColor3 = c, c, c
        num.Text = tostring(n)
    end

    local drag = {input = nil, from = nil, start = nil}
    track(box.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag.input, drag.from, drag.start = i, i.Position, box.AbsolutePosition
        end
    end))
    track(UIS.InputChanged:Connect(function(i)
        local d = drag.input
        if not d then return end
        local isMouse = d.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement
        if not (isMouse or i == d) then return end
        local delta = i.Position - drag.from
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
        box.Position = UDim2.fromOffset(math.clamp(drag.start.X + delta.X, 0, math.max(0, vp.X - 58)), math.clamp(drag.start.Y + delta.Y, 0, math.max(0, vp.Y - 26)))
    end))
    track(UIS.InputEnded:Connect(function(i)
        local d = drag.input
        if d and (i == d or (d.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseButton1)) then
            drag.input = nil
        end
    end))

    -- ---------- riwayat arah kamera kita (tiap 0.1 dtk, simpan 2.5 dtk) ----------
    task.spawn(function()
        while running do
            local now = os.clock()
            local cam = workspace.CurrentCamera
            if cam then SP.hist[#SP.hist + 1] = {t = now, v = cam.CFrame.LookVector} end
            local mine = lp.Character and lp.Character:GetAttribute("CamLook")
            if typeof(mine) == "Vector3" and mine.Magnitude > 0.5 then SP.hist[#SP.hist + 1] = {t = now, v = mine.Unit} end
            while #SP.hist > 0 and now - SP.hist[1].t > 2.5 do table.remove(SP.hist, 1) end
            task.wait(0.1)
        end
    end)

    -- ---------- deteksi ----------
    local function evaluate()
        local okMe, meSpec = pcall(isSpectator, lp)
        if okMe and meSpec then return 0, {} end
        local n, names, alive = 0, {}, {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp then
                local okS, spec = pcall(isSpectator, p)
                local cl = okS and spec and p.Character and p.Character:GetAttribute("CamLook")
                if typeof(cl) == "Vector3" and cl.Magnitude > 0.5 then
                    alive[p] = true
                    local u = cl.Unit
                    local best = -1
                    for _, h in ipairs(SP.hist) do
                        local d = u:Dot(h.v)
                        if d > best then best = d end
                    end
                    local st = SP.st[p]
                    if not st then st = {} SP.st[p] = st end
                    st[#st + 1] = best >= 0.985 and 1 or 0
                    if #st > 8 then table.remove(st, 1) end
                    local sum = 0
                    for _, x in ipairs(st) do sum = sum + x end
                    if #st >= 4 and sum >= #st * 0.6 then
                        n = n + 1
                        names[#names + 1] = p.DisplayName
                    end
                end
            end
        end
        for p in pairs(SP.st) do
            if not alive[p] then SP.st[p] = nil end
        end
        return n, names
    end
    task.spawn(function()
        while running do
            task.wait(0.25)
            if SP.on then
                local ok, n, names = pcall(evaluate)
                if ok then
                    SP.count = n
                    paint(n)
                    if n > SP.prev then notify("Spectator", table.concat(names, ", ") .. " nonton lu") end
                    SP.prev = n
                end
            end
        end
    end)

    -- ---------- UI ----------
    local cSP = tabM:Group("Spectator", 1)
    cSP:Toggle("SPC_On", "Hitung spectator", true, function(v)
        SP.on = v
        box.Visible = v
        if not v then SP.count, SP.prev, SP.st = 0, 0, {} end
    end)
    cSP:Label("Ikon mata bisa digeser. Angka merah = spectator yang nonton lu.")

    S.spRestore = function()
        SP.on = false
        pcall(function() gui:Destroy() end)
    end
end, function(e) warn("[jin] Spectator counter gagal dipasang: " .. tostring(e)) end)

local cleanup
local cUI = tSet:Group("Tampilan", 1)
cUI:Dropdown("UI_Size", "Ukuran", {"Kecil", "Sedang", "Besar", "Jumbo"}, "Sedang", function(v) curSize = v applyLayout() end)
cUI:Dropdown("UI_Ratio", "Rasio", {"4:3", "16:10", "16:9", "21:9"}, "16:9", function(v) curRatio = v applyLayout() end)
cUI:Dropdown("UI_Theme", "Tema", {"Gelap", "Terang"}, "Gelap", function(v) applyTheme(v == "Terang" and "light" or "dark") end)
cUI:Toggle("UI_AccentOn", "Warna aksen custom", false,
    function(v)
        S.ui.accentOn = v
        if selectTab and S.selTab then selectTab(S.selTab) end
    end,
    {id = "UI_Accent", default = ACCENT_DEFAULT, cb = function(c)
        S.ui.accent = c
        if selectTab and S.selTab then selectTab(S.selTab) end
    end})
local cMenu = tSet:Group("Menu", 2)
cMenu:Toggle("UI_AutoSleep", "Hemat: fitur tidur otomatis", true, function(v) CTX.on = v end)
cMenu:Button("Reset config", function()
    local p = findFile(CFG_FILE)
    if p and delfile then pcall(delfile, p) end
    notify("Config", "Dihapus, berlaku pas execute ulang")
end)
cMenu:Button("Unload Jìn Script", function() cleanup() end)
cMenu:Label("RightShift = buka/tutup menu. Di HP: tap logo. Setelan kesimpen otomatis.")
-- ===== Online (JinNet): catat pengguna Jin, pengumuman, info versi baru =====
-- Server: jinnet-server/server.js. Yang dikirim tiap ~60 dtk: UserId, username, versi script, placeId, jobId. IP ga disimpen server.
-- Dibalikin server: pengguna Jin lain di server Roblox yang sama, pengumuman (kalau ada), versi terbaru.
local cNet = tSet:Group("Online", 1)
do
    local NET_URL = "https://hihukurkurbangetniyee.kiospanel.my.id" -- subdomain panel (HTTPS otomatis dari KiosPanel, diteruskan ke port 10316)
    local NET_VER = "v3-ui"                        -- ganti tiap rilis; server nampilin notif "versi baru" kalau config.json -> latest beda
    local NET_FILE = "jin_net.json"
    local HB = 60
    S.net = {on = true, ok = false, why = "belum jalan", peers = {}, ack = 0, kick = false}
    local N = S.net
    local httpReq = (syn and syn.request) or request or http_request or (http and http.request)
    local lblNet, paint
    local function loadAck()
        local p = findFile(NET_FILE)
        if p and readfile then
            local ok, d = pcall(function() return HttpService:JSONDecode(readfile(p)) end)
            if ok and type(d) == "table" and tonumber(d.ack) then N.ack = tonumber(d.ack) end
        end
    end
    local function saveAck()
        if writefile then pcall(writefile, JH.dir("config") .. NET_FILE, HttpService:JSONEncode({ack = N.ack})) end
    end
    local function fail(why) N.ok, N.why = false, why return false end
    local function beat()
        if not httpReq then return fail("executor ga punya fungsi HTTP") end
        local body = HttpService:JSONEncode({uid = lp.UserId, name = lp.Name, ver = NET_VER, place = game.PlaceId, job = game.JobId, ack = N.ack})
        local okR, res = pcall(httpReq, {Url = NET_URL .. "/hb", Method = "POST", Headers = {["Content-Type"] = "application/json"}, Body = body})
        if not okR or type(res) ~= "table" then return fail("request gagal") end
        local code = res.StatusCode or res.status_code
        if code == 429 then return fail("kena rate limit server") end
        if code ~= 200 or type(res.Body) ~= "string" then return fail("HTTP " .. tostring(code)) end
        local okJ, d = pcall(function() return HttpService:JSONDecode(res.Body) end)
        if not okJ or type(d) ~= "table" or d.ok ~= true then return fail("balasan server ga valid") end
        if d.banned == true then -- akun ini di-ban admin: tampilkan alasan lalu tutup script
            N.ok, N.why, N.on = false, "akun di-ban", false
            notify("Banned", tostring(d.reason or "Akses dicabut"):sub(1, 120))
            task.delay(3, function() cleanup() end)
            return false
        end
        N.ok, N.why = true, nil
        N.peers = type(d.peers) == "table" and d.peers or {}
        local nt = d.notice
        if type(nt) == "table" and tonumber(nt.id) and tonumber(nt.id) > N.ack then
            N.ack = tonumber(nt.id)
            saveAck()
            notify(tostring(nt.title or "Jin"):sub(1, 60), tostring(nt.text or ""):sub(1, 200))
        end
        if type(d.latest) == "string" and d.latest ~= "" and d.latest ~= NET_VER and N.lastLatest ~= d.latest then
            N.lastLatest = d.latest
            notify("Update", "Versi baru: " .. d.latest .. " (kamu pakai " .. NET_VER .. ")")
        end
        return true
    end
    paint = function()
        if not lblNet then return end
        if not N.on then lblNet.Text = "Online: mati" return end
        if not N.ok then lblNet.Text = "Online: belum nyambung (" .. tostring(N.why) .. ")" return end
        local names = {}
        for i, p in ipairs(N.peers) do
            if i > 3 then break end
            names[#names + 1] = tostring(p.name)
        end
        lblNet.Text = ("Online: nyambung | pengguna Jin lain di server ini: %d%s"):format(#N.peers, #names > 0 and (" (" .. table.concat(names, ", ") .. (#N.peers > 3 and ", ..." or "") .. ")") or "")
    end
    cNet:Toggle("NET_On", "Online: kirim ID ke server Jin", true, function(v)
        N.on = v
        if v then N.kick = true end
        paint()
    end)
    lblNet = cNet:Label("Online: nunggu")
    cNet:Label("Yang dikirim: UserId, username, versi script, placeId, jobId. IP kamu ga disimpen; server cuma nyimpen sidik IP (hash) dari akun yang di-ban admin. Matiin toggle ini buat berhenti kirim.")
    task.spawn(function()
        loadAck()
        task.wait(5) -- biar menu kelar dibangun dulu
        local wait = HB
        while running do
            if N.on then
                wait = beat() and HB or math.min(wait * 2, 300) -- gagal: jeda dobel sampai 5 menit, ga nge-spam
            else
                wait = HB
            end
            paint()
            local t = 0
            N.kick = false
            while running and t < wait and not N.kick do task.wait(1) t = t + 1 end
        end
    end)
end
do
    -- Profil setelan: 3 slot, nyimpen semua setelan (Reg) ke jin_profiles.json. Ukuran/rasio/tema menu ga ikut biar ganti profil ga ngubah tampilan.
    local PF_FILE = "jin_profiles.json"
    local SKIP = {UI_AccentOn = true, UI_Accent = true, UI_Ratio = true, UI_Size = true, UI_Theme = true, PF_Slot = true, LITE_On = true, AR_Tpl = true}
    local profiles, slot = {}, "Profil 1"
    local pp = findFile(PF_FILE)
    if pp and readfile then
        local okP, d = pcall(function() return HttpService:JSONDecode(readfile(pp)) end)
        if okP and type(d) == "table" then profiles = d end
    end
    local function persist()
        if writefile then pcall(writefile, JH.dir("config") .. PF_FILE, HttpService:JSONEncode(profiles)) end
    end
    local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
    local cPf = tSet:Group("Profil setelan", 2)
    local lbl
    local function status()
        local pr = profiles[slot]
        lbl.Text = pr and (slot .. ": terisi (" .. count(pr) .. " setelan)") or (slot .. ": kosong")
    end
    cPf:Dropdown("PF_Slot", "Slot", {"Profil 1", "Profil 2", "Profil 3"}, "Profil 1", function(v) slot = v if lbl then status() end end)
    Reg["PF_Slot"] = nil
    cPf:Button("Simpan setelan ke slot", function()
        local data = {}
        for id, r in pairs(Reg) do
            if not SKIP[id] then
                local okG, v = pcall(r.get)
                if okG and v ~= nil then data[id] = v end
            end
        end
        profiles[slot] = data
        persist()
        status()
        notify("Profil", slot .. " disimpan")
    end)
    cPf:Button("Muat slot", function()
        local data = profiles[slot]
        if not data then notify("Profil", slot .. " masih kosong") return end
        for id, v in pairs(data) do
            local r = Reg[id]
            if r and not SKIP[id] then pcall(r.set, v) end
        end
        notify("Profil", slot .. " dimuat")
    end)
    cPf:Button("Kosongin slot", function()
        profiles[slot] = nil
        persist()
        status()
        notify("Profil", slot .. " dikosongin")
    end)
    lbl = cPf:Label("")
    status()
end
selectTab(tHome)
task.spawn(function()
    local d = workspace:GetDescendants()
    for idx, i in ipairs(d) do
        if not running then return end
        pcall(classify, i)
        if idx % 400 == 0 then task.wait() end
    end
end)
do
    local q, qh, qt = {}, 1, 0
    track(workspace.DescendantAdded:Connect(function(i)
        qt = qt + 1
        q[qt] = i
        if FX[i.ClassName] and S.al.particles then task.defer(pcall, fxKill, i) end
    end))
    track(RS.Heartbeat:Connect(function()
        if qh > qt then return end
        local t0 = os.clock()
        while qh <= qt and os.clock() - t0 < 0.002 do -- jatah 2 ms per frame
            local i = q[qh]
            q[qh] = nil
            qh = qh + 1
            if i.Parent then pcall(classify, i) end
        end
        if qh > qt then q, qh, qt = {}, 1, 0 end
    end))
end
track(Players.PlayerRemoving:Connect(destroyPlayerVis))
do
    -- vignette overlay: hidden by default, no menu entry (matches any GuiObject/ScreenGui named *vignet*)
    local vigSaved = {}
    local function killVig(i)
        local isScreen = i:IsA("ScreenGui")
        if vigSaved[i] or not (isScreen or i:IsA("GuiObject")) then return end
        if not i.Name:lower():find("vignet", 1, true) then return end
        local prop = isScreen and "Enabled" or "Visible"
        vigSaved[i] = {prop = prop, v = i[prop]}
        i[prop] = false
        track(i:GetPropertyChangedSignal(prop):Connect(function()
            if running and i[prop] then i[prop] = false end
        end))
    end
    for _, i in ipairs(pg:GetDescendants()) do pcall(killVig, i) end
    track(pg.DescendantAdded:Connect(function(i) task.defer(pcall, killVig, i) end))
    S.vigRestore = function()
        for i, st in pairs(vigSaved) do pcall(function() i[st.prop] = st.v end) end
    end
end
local fpsAcc, fpsN = 0, 0
task.spawn(function()
    local warned = false
    while running do
        local t0 = RS.prof.on and os.clock()
        local ok, err = pcall(update)
        if t0 then RS.prof.add("ESP update", t0) end
        if not ok and not warned then warned = true warn("[jin] esp error: " .. tostring(err)) end
        task.wait((S.espMs or 250) / 1000)
    end
end)
task.spawn(function() while running do pcall(scBind) task.wait(1) end end)
task.spawn(function()
    while running do
        if S.al.post then pcall(postSweep) end
        if S.al.particles then
            for i in pairs(fxOff) do if i.Parent and i.Enabled then pcall(function() i.Enabled = false end) end end
        end
        curFps = math.floor(fpsN / math.max(fpsAcc, 0.001) + 0.5)
        fpsAcc, fpsN = 0, 0
        if isOpen then pcall(refreshDash) end
        if isOpen and S.predUpdate then pcall(S.predUpdate) end
        if RS.prof.on and RS.prof.report then pcall(RS.prof.report) end
        task.wait(1)
    end
end)
local arLast, arBase, arRatio
pcall(function() RS:UnbindFromRenderStep("JinBoxESP") end)
RS:BindToRenderStep("JinBoxESP", Enum.RenderPriority.Last.Value, function(dt) local t0 = RS.prof.on and os.clock() pcall(S.box.render, dt) if t0 then RS.prof.add("box.render", t0) end end) -- setelah kamera + semua RenderStepped, biar proyeksi ga telat 1 frame (sumber geter)
track(RS.RenderStepped:Connect(function(dt)
    local pt0 = RS.prof.on and os.clock()
    pcall(updateCone)
    if pt0 then RS.prof.add("updateCone", pt0) end
    fpsAcc, fpsN = fpsAcc + dt, fpsN + 1
    local c = workspace.CurrentCamera
    if c and S.fov.on then
        if not S.fov.orig then S.fov.orig = c.FieldOfView end
        if c.FieldOfView ~= S.fov.val then c.FieldOfView = S.fov.val end
    end
    if c and S.ar.on then
        local cf = c.CFrame
        if cf ~= arLast then arBase = cf end
        if arBase and (cf ~= arLast or arRatio ~= S.ar.ratio) then
            arRatio = S.ar.ratio
            arLast = arBase * CFrame.new(0, 0, 0, 1, 0, 0, 0, S.ar.ratio, 0, 0, 0, 1)
            c.CFrame = arLast
        end
    end
    if S.fb.on then fbApply() end
    if (S.al.shadows or S.fb.on) and Lighting.GlobalShadows then Lighting.GlobalShadows = false end
end))
track(UIS.InputBegan:Connect(function(i, gp)
    if gp then return end
    if i.KeyCode == Enum.KeyCode.RightShift then
        setOpen(not isOpen)
    elseif i.KeyCode == Enum.KeyCode.F6 then
        local r = Reg["SC_Enabled"]
        if r then r.set(not S.sc.enabled) end
        notify("Skill check", S.sc.enabled and "ON" or "OFF")
    end
end))
function cleanup()
    if not running then return end
    running = false
    pcall(function() RS:UnbindFromRenderStep("JinBoxESP") end)
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    scUnbind()
    pcall(function() if S.saRestore then S.saRestore() end end)
    pcall(function() if S.svRestore then S.svRestore() end end)
    pcall(function() if S.fvRestore then S.fvRestore() end end)
    pcall(function() if S.keRestore then S.keRestore() end end)
    pcall(function() if S.parryFlush then S.parryFlush() end end)
    pcall(function() if S.xRestore then S.xRestore() end end)
    pcall(function() if S.spRestore then S.spRestore() end end)
    for plr in pairs(pvis) do destroyPlayerVis(plr) end
    for inst in pairs(ovis) do destroyObj(inst) end
    pcall(function() espFolder:Destroy() end)
    pcall(function() if S.box.gui then S.box.gui:Destroy() end end)
    pcall(function() coneFolder:Destroy() end)
    pcall(function() if S.ratFolder then S.ratFolder:Destroy() end end)
    pcall(function() if S.parryCircle then S.parryCircle:Destroy() end end)
    S.fb.on, S.al.shadows = false, false
    pcall(fbRestore) pcall(shadowsRestore) pcall(particlesRestore) pcall(postRestore)
    pcall(setQuality, false)
    pcall(AL2.restoreAll)
    if S.fov.orig then
        local o = S.fov.orig
        S.fov.orig = nil
        pcall(function() workspace.CurrentCamera.FieldOfView = o end)
    end
    pcall(S.vigRestore)
    pcall(function() gui:Destroy() end)
    getgenv().JinHub = nil
end
getgenv().JinHub = {Unload = cleanup, Refresh = refreshDash, Prof = RS.prof} -- Prof: dibaca jin_perf_test.lua (ukur waktu fitur)
end
loadConfig()
loading = false
pcall(refreshDash)
setOpen(true)
notify("Jìn Script", "Loaded v1 Beta")
warn("[jin] v1 Beta loaded")
