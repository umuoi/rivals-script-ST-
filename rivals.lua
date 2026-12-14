--[[
    ST RivalsAIO v17 — Auto-Reload + User Binds, PC Real Executor, single-file
    Menu key is user-configured in Binds tab (default RightShift).
    Work binds (user-configured): Aimbot Hold, Aimbot Toggle, Kill Switch, Reload UI, Welcome Close.
    Visuals have NO binds — only menu switches.
]]

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local Workspace    = game:GetService("Workspace")
local HttpService  = game:GetService("HttpService")
local SoundService = game:GetService("SoundService")
local Lighting     = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local LP = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local HAS_DRAWING = (typeof(Drawing) == "table" and Drawing.new ~= nil)
local HAS_HL      = pcall(function() return Instance.new("Highlight") end)
local HAS_FS      = (isfile ~= nil and writefile ~= nil and readfile ~= nil)
local HAS_PE      = pcall(function() return Instance.new("ParticleEmitter") end)

local CoreGui = LP:WaitForChild("PlayerGui")
pcall(function()
    local cg = game:GetService("CoreGui")
    if cg then CoreGui = cg end
end)

-- ================= DEVICE / HWID =================
local function getDeviceType()
    local ok, t = pcall(function()
        if UIS.TouchEnabled and not UIS.KeyboardEnabled then return "Phone/Tablet" end
    end)
    if ok and t then return t end
    return "PC/Laptop"
end
local function getHWID()
    for _, fn in ipairs({"gethwid","get_hwid","hwid"}) do
        local f = rawget(getfenv(), fn) or (getgenv and getgenv()[fn])
        if type(f) == "function" then
            local ok, v = pcall(f); if ok and v then return tostring(v) end
        end
    end
    return "N/A (" .. tostring(LP.UserId) .. ")"
end
local function getExecutorName()
    for _, fn in ipairs({"identifyexecutor","getexecutorname"}) do
        local f = rawget(getfenv(), fn) or (getgenv and getgenv()[fn])
        if type(f) == "function" then
            local ok, v = pcall(f); if ok and v then return tostring(v) end
        end
    end
    return "Unknown"
end
local DEVICE, HWID, EXEC = getDeviceType(), getHWID(), getExecutorName()
local START_TIME = tick()

-- ================= CONFIG =================
local WEAPONS = { "Exogun", "Energy Rifle", "Freeze Ray", "Flare Gun", "Slingshot" }
local function defaultWeaponCfg()
    return { fov = 120, hitChance = 65, hitPart = "Head", silent = false }
end

local Config = {
    aim = { enabled = false, mode = "camera", fov = 120, smooth = 0.32, jitter = 0.6,
            reaction = 0.18, humanize = true, weapons = {} },
    esp = {
        enabled = true, shape = "rounded", spin = true, spinSpeed = 1.2,
        color = Color3.fromRGB(190, 120, 255), gradient = true, gradientSpeed = 0.15,
        name = true, dist = true, hp = true,
        chams = true, chamsXray = true,
        chamsColor = Color3.fromRGB(190, 150, 255),
        chamsFillTransparency = 0.45, chamsOutlineTransparency = 0.1,
        thickness = 1.5, size = 28, icon = "rbxassetid://0",
        showInventory = true, tracers = true, floatingLabels = true,
    },
    visuals = {
        hands = true, handsMat = Enum.Material.ForceField,
        handsTransp = 0.5, handsColor = Color3.fromRGB(150, 200, 255),
        weapon = true, weaponColor = Color3.fromRGB(255, 180, 60), weaponTransp = 0.3,
        bodyOverlay = "ghost",
    },
    reality = {
        enabled = true, tint = Color3.fromRGB(180, 100, 255),
        tintTransparency = 0.86, fovDome = true, fovDomeRadius = 160,
        crosshair = true, crosshairColor = Color3.fromRGB(140, 255, 140),
    },
    cosmetics = {
        enabled = true, color = Color3.fromRGB(190, 140, 255),
        transparency = 0.25, outlineTransparency = 0.05,
        neon = true, spinSpeed = 1.2, rainbow = false,
        hat = "chinese", wings = "angel", wingSpread = 4.5,
        aura = "sphere", halo = true, pet = "cat",
    },
    weather = { enabled = true, type = "winter", intensity = 1, daylight = true, brightness = 2.6 },
    halloween = { enabled = false, color = Color3.fromRGB(255, 140, 40) },
    killSound = { enabled = true, id = "rbxassetid://131961136", volume = 0.7 },
    overlay = { tgkText = "TGK: stikled", enabled = true,
                color = Color3.fromRGB(190, 140, 255), position = Vector2.new(0, 42), size = 16 },
    stealth = {
        minReaction = 0.18, maxFov = 140, idleDisableTime = 6,
        spectatorHeuristic = true,
        rateESP = 1/30, rateCosmetic = 1/20, rateWeather = 1/15,
        allowLighting = false,
    },
    -- клавиша меню по умолчанию RightShift, но меняется в табе Binds
    menuKey = Enum.KeyCode.RightShift,
    binds = {
        aimbotHold   = nil,
        aimbotToggle = nil,
        killSwitch   = nil,
        reloadUI     = nil,
        welcomeClose = nil,
    },
    ui = { welcomeAutoClose = 4, showWelcome = true },
    profileName = "reality",
}
for _, w in ipairs(WEAPONS) do Config.aim.weapons[w] = defaultWeaponCfg() end

local CFG_DIR = "st_rivals_cfg_"
local function cfgPath(name) return CFG_DIR .. name .. ".json" end
local function loadCfg(name)
    if not HAS_FS then return false end
    local p = cfgPath(name or Config.profileName)
    if not isfile(p) then return false end
    return pcall(function()
        local d = HttpService:JSONDecode(readfile(p))
        for k, v in pairs(d) do
            if k == "menuKey" and type(v) == "string" then
                Config.menuKey = Enum.KeyCode[v] or Enum.KeyCode.RightShift
            elseif k == "binds" and type(v) == "table" then
                for bk, bv in pairs(v) do
                    if type(bv) == "string" then Config.binds[bk] = Enum.KeyCode[bv] end
                end
            elseif Config[k] then
                for k2, v2 in pairs(v) do
                    if type(v2) == "table" and type(Config[k][k2]) == "table" then
                        for k3, v3 in pairs(v2) do Config[k][k2][k3] = v3 end
                    else Config[k][k2] = v2 end
                end
            end
        end
    end)
end
local function encodeBinds()
    local out = {}
    for k, v in pairs(Config.binds) do if v then out[k] = v.Name end end
    return out
end
local function saveCfg(name)
    if not HAS_FS then return false end
    name = name or Config.profileName; Config.profileName = name
    return pcall(function()
        local data = {}
        for k, v in pairs(Config) do
            if k ~= "binds" and k ~= "menuKey" then data[k] = v end
        end
        data.binds = encodeBinds()
        data.menuKey = Config.menuKey and Config.menuKey.Name or "RightShift"
        writefile(cfgPath(name), HttpService:JSONEncode(data))
    end)
end
loadCfg(Config.profileName)

-- ================= STYLE =================
local ST = {
    bg = Color3.fromRGB(10,10,14), panel = Color3.fromRGB(16,16,22),
    panel2 = Color3.fromRGB(22,22,30), accent = Color3.fromRGB(170,120,255),
    accent2 = Color3.fromRGB(90,220,200), text = Color3.fromRGB(235,235,245),
    textDim = Color3.fromRGB(150,150,165),
}

-- ================= KILL SWITCH =================
local KILL_SWITCH = false
local _ksBackup = nil
local function setKillSwitch(v)
    KILL_SWITCH = v
    if v then
        _ksBackup = {
            aim = Config.aim.enabled, esp = Config.esp.enabled,
            cosmetics = Config.cosmetics.enabled, weather = Config.weather.enabled,
            reality = Config.reality.enabled, hands = Config.visuals.hands, weapon = Config.visuals.weapon,
        }
        Config.aim.enabled = false; Config.esp.enabled = false
        Config.cosmetics.enabled = false; Config.weather.enabled = false
        Config.reality.enabled = false
        Config.visuals.hands = false; Config.visuals.weapon = false
    elseif _ksBackup then
        Config.aim.enabled = _ksBackup.aim; Config.esp.enabled = _ksBackup.esp
        Config.cosmetics.enabled = _ksBackup.cosmetics; Config.weather.enabled = _ksBackup.weather
        Config.reality.enabled = _ksBackup.reality
        Config.visuals.hands = _ksBackup.hands; Config.visuals.weapon = _ksBackup.weapon
        _ksBackup = nil
    end
end

-- ================= UTILS =================
local function alive(p)
    local c = p.Character; if not c then return false end
    local h = c:FindFirstChildOfClass("Humanoid")
    return h and h.Health > 0
end
local function getPart(p, name)
    local c = p.Character; if not c then return nil end
    return c:FindFirstChild(name) or c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart")
end
local function w2s(pos)
    local sp, on = Camera:WorldToViewportPoint(pos)
    return on and Vector2.new(sp.X, sp.Y) or nil
end
local function currentWeapon()
    local c = LP.Character; if not c then return WEAPONS[1] end
    for _, t in ipairs(c:GetChildren()) do
        if t:IsA("Tool") then
            local n = t.Name:lower()
            for _, w in ipairs(WEAPONS) do if n:find(w:lower()) then return w end end
        end
    end
    return WEAPONS[1]
end
local function hsvColor(base, speed)
    local h, s, v = Color3.toHSV(base); h = (h + tick() * (speed or 0.1)) % 1
    return Color3.fromHSV(h, s, v)
end
local function hasSuspiciousObserver()
    if not Config.stealth.spectatorHeuristic then return false end
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LP then
            local n = p.Name:lower()
            if n:find("mod") or n:find("admin") or n:find("staff") or n:find("dev") then return true end
        end
    end
    return false
end

-- ================= ENEMY INVENTORY =================
local function collectInventory(p)
    local set, names = {}, {}
    local function add(n) if n and n ~= "" and not set[n] then set[n] = true; table.insert(names, n) end end
    local c = p.Character
    if c then
        for _, d in ipairs(c:GetChildren()) do
            if d:IsA("Tool") then add(d.Name)
            elseif d:IsA("Model") then
                local ln = d.Name:lower()
                if ln:find("weapon") or ln:find("gun") or ln:find("bazooka") or ln:find("glove") or ln:find("grenade") or ln:find("slingshot") then add(d.Name) end
            end
        end
        for k, v in pairs(c:GetAttributes()) do
            if type(v) == "string" and (k:lower():find("weapon") or k:lower():find("item") or k:lower():find("inv")) then
                for part in v:gmatch("[^,]+") do add(part:gsub("^%s+",""):gsub("%s+$","")) end
            end
        end
    end
    local bp = p:FindFirstChildOfClass("Backpack")
    if bp then for _, t in ipairs(bp:GetChildren()) do if t:IsA("Tool") then add(t.Name) end end end
    for k, v in pairs(p:GetAttributes()) do
        if type(v) == "string" and (k:lower():find("weapon") or k:lower():find("item") or k:lower():find("inv")) then
            for part in v:gmatch("[^,]+") do add(part:gsub("^%s+",""):gsub("%s+$","")) end
        end
    end
    return names
end

-- ================= WELCOME =================
local function showWelcomePopup(onClose)
    if not Config.ui.showWelcome then if onClose then onClose() end return end
    local gui = Instance.new("ScreenGui"); gui.Name = "ST_Welcome"; gui.ResetOnSpawn = false; gui.Parent = CoreGui
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 440, 0, 250); frame.Position = UDim2.new(0.5, -220, 0.5, -125)
    frame.BackgroundColor3 = ST.bg; frame.BorderSizePixel = 0; frame.Parent = gui
    local accent = Instance.new("Frame")
    accent.Size = UDim2.new(1, 0, 0, 2); accent.BackgroundColor3 = ST.accent; accent.BorderSizePixel = 0; accent.Parent = frame
    local smile = Instance.new("TextLabel")
    smile.Size = UDim2.new(0, 80, 0, 80); smile.Position = UDim2.new(0.5, -40, 0, 20)
    smile.BackgroundTransparency = 1; smile.Text = "🙂"; smile.TextScaled = true; smile.Parent = frame
    local hello = Instance.new("TextLabel")
    hello.Size = UDim2.new(1, -20, 0, 30); hello.Position = UDim2.new(0, 10, 0, 100)
    hello.BackgroundTransparency = 1; hello.Text = "Привет, " .. LP.DisplayName .. "! Auto-Reload готов."
    hello.TextColor3 = ST.text; hello.Font = Enum.Font.GothamBold; hello.TextSize = 14; hello.Parent = frame
    local info = Instance.new("TextLabel")
    info.Size = UDim2.new(1, -20, 0, 64); info.Position = UDim2.new(0, 10, 0, 132)
    info.BackgroundTransparency = 1
    info.Text = string.format("@%s | UserId: %d\nУстройство: %s | Executor: %s\nHWID: %s",
        LP.Name, LP.UserId, DEVICE, EXEC, HWID)
    info.TextColor3 = ST.textDim; info.Font = Enum.Font.Gotham; info.TextSize = 12
    info.TextXAlignment = Enum.TextXAlignment.Left; info.TextWrapped = true; info.Parent = frame
    local barBg = Instance.new("Frame")
    barBg.Size = UDim2.new(1, -40, 0, 4); barBg.Position = UDim2.new(0, 20, 0, 208)
    barBg.BackgroundColor3 = ST.panel2; barBg.BorderSizePixel = 0; barBg.Parent = frame
    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(0, 0, 1, 0); bar.BackgroundColor3 = ST.accent; bar.BorderSizePixel = 0; bar.Parent = barBg
    local hint = Instance.new("TextLabel")
    hint.Size = UDim2.new(1, -40, 0, 16); hint.Position = UDim2.new(0, 20, 0, 220)
    hint.BackgroundTransparency = 1
    hint.Text = "Закрыть: " .. (Config.binds.welcomeClose and Config.binds.welcomeClose.Name or "не задано") .. " (назначь в Binds)"
    hint.TextColor3 = ST.textDim; hint.Font = Enum.Font.Gotham; hint.TextSize = 11; hint.Parent = frame
    local done = false
    local function close() if done then return end; done = true; pcall(function() gui:Destroy() end); if onClose then onClose() end end
    local tween = TweenService:Create(bar, TweenInfo.new(math.max(1, Config.ui.welcomeAutoClose), Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(1, 0, 1, 0) })
    tween:Play(); tween.Completed:Connect(close)
    local conn
    conn = UIS.InputBegan:Connect(function(inp, gp)
        if gp then return end
        if Config.binds.welcomeClose and inp.KeyCode == Config.binds.welcomeClose then
            if conn then conn:Disconnect() end; close()
        end
    end)
end

-- ================= DRAWING =================
local function mkD(t, props)
    if not HAS_DRAWING then return nil end
    local ok, o = pcall(function() return Drawing.new(t) end)
    if not ok or not o then return nil end
    if props then for k, v in pairs(props) do pcall(function() o[k] = v end) end end
    return o
end
local function rmD(o) if o and type(o) == "userdata" and o.Remove then pcall(function() o:Remove() end) end end

-- ================= REALITY =================
local fovDome, crosshair
local function ensureReality()
    if not HAS_DRAWING then return end
    if not fovDome then
        fovDome = mkD("Circle", { Thickness = 1.5, NumSides = 64, Color = Color3.fromRGB(230, 160, 255), Visible = false })
    end
    if not crosshair then
        crosshair = mkD("Square", { Thickness = 2, Filled = true, Color = Config.reality.crosshairColor, Visible = false })
    end
end
local function updateReality()
    if KILL_SWITCH or not Config.reality.enabled then
        if fovDome then fovDome.Visible = false end
        if crosshair then crosshair.Visible = false end
        return
    end
    ensureReality()
    local vs = Camera.ViewportSize
    local center = vs / 2
    if fovDome then
        fovDome.Position = center
        fovDome.Radius = Config.reality.fovDomeRadius
        fovDome.Color = hsvColor(Config.reality.tint, 0.05)
        fovDome.Visible = Config.reality.fovDome
    end
    if crosshair then
        crosshair.Position = center - Vector2.new(2, 2)
        crosshair.Size = Vector2.new(4, 4)
        crosshair.Color = Config.reality.crosshairColor
        crosshair.Visible = Config.reality.crosshair
    end
end

-- ================= ESP =================
local esp, hlMap = {}, {}
local function mkESP(p)
    if not HAS_DRAWING then return end
    local o = {}
    o.box     = mkD("Square", { Thickness = Config.esp.thickness, Filled = false, Color = Config.esp.color, Visible = false })
    o.circle  = mkD("Circle", { Thickness = Config.esp.thickness, NumSides = 48, Color = Config.esp.color, Visible = false })
    o.icon    = mkD("Image",  { Color = Config.esp.color, Visible = false })
    o.name    = mkD("Text",   { Size = 14, Center = true, Outline = true, Color = Color3.new(1,1,1), Visible = false })
    o.dist    = mkD("Text",   { Size = 12, Center = true, Outline = true, Color = Color3.fromRGB(200,200,200), Visible = false })
    o.hp      = mkD("Line",   { Thickness = 2, Color = Color3.fromRGB(0,255,0), Visible = false })
    o.inv     = mkD("Text",   { Size = 11, Center = true, Outline = true, Color = Color3.fromRGB(220,220,255), Visible = false })
    o.tracer  = mkD("Line",   { Thickness = 1, Color = Config.esp.color, Visible = false })
    o.floatLbl= mkD("Text",   { Size = 13, Center = true, Outline = true, Color = Color3.fromRGB(255,220,255), Visible = false })
    esp[p] = o
end
local function rmESP(p)
    local o = esp[p]; if not o then return end
    for _, v in pairs(o) do rmD(v) end; esp[p] = nil
end

local function updateHL(p, on)
    if not HAS_HL then return end
    local c = p.Character; local hl = hlMap[p]
    if not on or not c or not alive(p) then if hl then hl.Enabled = false end; return end
    if not hl then
        local ok, instance = pcall(function() return Instance.new("Highlight") end)
        if not ok or not instance then return end
        hl = instance; hl.Name = "ST_HL"
        local parentOk = pcall(function() hl.Parent = CoreGui end)
        if not parentOk then pcall(function() hl:Destroy() end); return end
        hlMap[p] = hl
    end
    hl.Adornee = c; hl.FillColor = Config.esp.chamsColor; hl.OutlineColor = Config.esp.chamsColor
    hl.FillTransparency = Config.esp.chamsFillTransparency
    hl.OutlineTransparency = Config.esp.chamsOutlineTransparency
    hl.DepthMode = Config.esp.chamsXray and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
    hl.Enabled = true
end

local espTimer = 0
local function updateESP(dt)
    if not HAS_DRAWING or KILL_SWITCH then return end
    espTimer = espTimer + dt
    if espTimer < Config.stealth.rateESP then return end
    espTimer = 0
    local pulse = 1 + math.sin(tick() * 3) * 0.03
    for p, o in pairs(esp) do
        local show = (p ~= LP) and alive(p) and Config.esp.enabled
        local h, hrp
        if show then h = getPart(p, "Head"); hrp = p.Character:FindFirstChild("HumanoidRootPart"); if not h or not hrp then show = false end end
        local function hideAll()
            for _, v in pairs(o) do if v and v.Visible ~= nil then pcall(function() v.Visible = false end) end end
            updateHL(p, false)
        end
        if not show then hideAll() else
            local hs = w2s(h.Position + Vector3.new(0, 0.5, 0))
            local fs = w2s(hrp.Position - Vector3.new(0, 3, 0))
            if hs and fs then
                local hgt = math.abs(fs.Y - hs.Y); local w = hgt * 0.45
                local col = Config.esp.gradient and hsvColor(Config.esp.color, Config.esp.gradientSpeed) or Config.esp.color
                if o.box then
                    o.box.Position = Vector2.new(hs.X - w/2, hs.Y); o.box.Size = Vector2.new(w, hgt)
                    o.box.Color = col; o.box.Visible = (Config.esp.shape == "box" or Config.esp.shape == "rounded")
                end
                if o.circle then
                    o.circle.Position = Vector2.new(hs.X, (hs.Y + fs.Y)/2)
                    o.circle.Radius = (math.max(w, hgt)/2) * pulse
                    o.circle.Color = col; o.circle.Visible = (Config.esp.shape == "circle")
                end
                if o.icon then
                    local cx, cy = hs.X, (hs.Y + fs.Y)/2
                    o.icon.Position = Vector2.new(cx - Config.esp.size/2, cy - Config.esp.size/2)
                    o.icon.Size = Vector2.new(Config.esp.size, Config.esp.size)
                    pcall(function() o.icon.Image = Config.esp.icon end)
                    o.icon.Color = col; o.icon.Visible = (Config.esp.shape == "icon")
                end
                if o.name then o.name.Text = p.DisplayName; o.name.Position = Vector2.new(hs.X, hs.Y - 18); o.name.Visible = Config.esp.name end
                if o.dist then
                    local lph = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
                    local dm = lph and math.floor((lph.Position - hrp.Position).Magnitude) or 0
                    o.dist.Text = dm .. "m"; o.dist.Position = Vector2.new(hs.X, fs.Y + 4); o.dist.Visible = Config.esp.dist
                end
                if o.hp then
                    local hum = p.Character:FindFirstChildOfClass("Humanoid")
                    if hum and Config.esp.hp then
                        local f = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
                        o.hp.From = Vector2.new(hs.X - w/2 - 6, hs.Y + hgt)
                        o.hp.To   = Vector2.new(hs.X - w/2 - 6, hs.Y + hgt - hgt*f)
                        o.hp.Color = Color3.fromRGB(255*(1-f), 255*f, 0); o.hp.Visible = true
                    else o.hp.Visible = false end
                end
                if o.inv then
                    if Config.esp.showInventory then
                        local inv = collectInventory(p)
                        if #inv > 0 then
                            o.inv.Text = table.concat(inv, " | ")
                            o.inv.Position = Vector2.new(hs.X, fs.Y + 18)
                            o.inv.Visible = true
                        else o.inv.Visible = false end
                    else o.inv.Visible = false end
                end
                if o.tracer then
                    if Config.esp.tracers then
                        local vs = Camera.ViewportSize
                        o.tracer.From = Vector2.new(vs.X/2, vs.Y)
                        o.tracer.To = Vector2.new(hs.X, hs.Y)
                        o.tracer.Color = col; o.tracer.Visible = true
                    else o.tracer.Visible = false end
                end
                if o.floatLbl then
                    if Config.esp.floatingLabels then
                        o.floatLbl.Text = p.DisplayName .. " | " .. Config.overlay.tgkText
                        o.floatLbl.Position = Vector2.new(hs.X, hs.Y - 34)
                        o.floatLbl.Color = hsvColor(Color3.fromRGB(255,220,255), 0.1)
                        o.floatLbl.Visible = true
                    else o.floatLbl.Visible = false end
                end
                updateHL(p, Config.esp.chams)
            else hideAll() end
        end
    end
end

-- ================= AIMBOT =================
local fovCircle = mkD("Circle", { Thickness = 1, NumSides = 60, Color = Config.esp.color, Visible = false })
local aimHoldStart, currentTarget, lastAimActivity, lastUsed = 0, nil, 0, tick()
local holdKey = nil

local function getTarget()
    local wc = Config.aim.weapons[currentWeapon()]
    local fov = math.min(wc.fov or Config.aim.fov, Config.stealth.maxFov)
    local best, bd = nil, math.huge
    local ctr = Camera.ViewportSize / 2
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LP and alive(p) then
            local part = getPart(p, wc.hitPart or "Head")
            if part then
                local sp, on = Camera:WorldToViewportPoint(part.Position)
                if on then
                    local d = (Vector2.new(sp.X, sp.Y) - ctr).Magnitude
                    if d <= fov and d < bd then best, bd = p, d end
                end
            end
        end
    end
    return best
end
local function getAimCFrame(p)
    local wc = Config.aim.weapons[currentWeapon()]
    local part = getPart(p, wc.hitPart or "Head")
    if not part then return nil end
    local dir = part.Position - Camera.CFrame.Position
    if dir.Magnitude < 1 then return nil end
    local unit = dir.Unit
    local yaw = math.atan2(-unit.X, -unit.Z)
    local pitch = math.asin(math.clamp(unit.Y, -1, 1))
    local jx, jy = 0, 0
    if Config.aim.humanize then
        jx = (math.random() - 0.5) * Config.aim.jitter * 0.008
        jy = (math.random() - 0.5) * Config.aim.jitter * 0.008
    end
    return CFrame.new(Camera.CFrame.Position) * CFrame.Angles(pitch + jy, yaw + jx, 0)
end
local function aimTick(dt)
    if KILL_SWITCH or not Config.aim.enabled then currentTarget = nil; return end
    if (tick() - lastUsed) > Config.stealth.idleDisableTime then Config.aim.enabled = false; return end
    -- hold-to-aim только если задан бинд
    if not Config.binds.aimbotHold or holdKey ~= Config.binds.aimbotHold then
        currentTarget = nil; aimHoldStart = 0; return
    end
    lastUsed = tick()
    if hasSuspiciousObserver() then currentTarget = nil; return end
    local t = getTarget(); if not t then currentTarget = nil; return end
    if currentTarget ~= t then currentTarget = t; aimHoldStart = tick(); return end
    if (tick() - aimHoldStart) < math.max(Config.aim.reaction, Config.stealth.minReaction) then return end
    local wc = Config.aim.weapons[currentWeapon()]
    if (wc.hitChance or 100) < 100 then
        if (tick() - lastAimActivity) > 0.15 then
            lastAimActivity = tick()
            if math.random(1, 100) > (wc.hitChance or 100) then return end
        end
    end
    local cf = getAimCFrame(t); if cf then Camera.CFrame = Camera.CFrame:Lerp(cf, Config.aim.smooth) end
end

-- ================= LOCAL VISUALS =================
local function applyHands(char)
    if KILL_SWITCH or not char or not Config.visuals.hands then return end
    for _, part in pairs(char:GetDescendants()) do
        if part:IsA("BasePart") and (part.Name:find("Arm") or part.Name:find("Hand")) then
            pcall(function()
                part.LocalTransparencyModifier = Config.visuals.handsTransp
                part.Material = Config.visuals.handsMat
                part.Color = Config.visuals.handsColor
            end)
        end
    end
end
local function applyWeapon(char)
    if KILL_SWITCH or not char or not Config.visuals.weapon then return end
    for _, tool in pairs(char:GetChildren()) do
        if tool:IsA("Tool") then
            for _, d in pairs(tool:GetDescendants()) do
                if d:IsA("BasePart") then
                    pcall(function()
                        d.LocalTransparencyModifier = Config.visuals.weaponTransp
                        d.Color = Config.visuals.weaponColor
                    end)
                end
            end
        end
    end
end
local function applyBodyOverlay(char)
    if KILL_SWITCH or not char then return end
    local mode = Config.visuals.bodyOverlay
    for _, part in pairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            pcall(function()
                if mode == "grid" then part.Material = Enum.Material.ForceField
                elseif mode == "neon" then part.Material = Enum.Material.Neon
                elseif mode == "ghost" then part.LocalTransparencyModifier = 0.6
                elseif mode == "rainbow" then part.Color = hsvColor(Config.cosmetics.color, 0.2) end
            end)
        end
    end
end
local function applyVisuals(char)
    if not char then return end
    applyHands(char); applyWeapon(char); applyBodyOverlay(char)
end

-- ================= COSMETICS =================
local cosmeticFolder
local function ensureCosmeticFolder()
    if cosmeticFolder and cosmeticFolder.Parent then return end
    cosmeticFolder = Instance.new("Folder"); cosmeticFolder.Name = "ST_Cosmetic"
    pcall(function() cosmeticFolder.Parent = Camera end)
end
local function cosColor()
    if Config.cosmetics.rainbow then return hsvColor(Config.cosmetics.color, 0.2) end
    return Config.cosmetics.color
end
local function makePart(name, size, shape)
    local p = Instance.new("Part")
    p.Name = name; p.Anchored = true; p.CanCollide = false
    p.CanQuery = false; p.CanTouch = false; p.Massless = true
    p.Material = Config.cosmetics.neon and Enum.Material.Neon or Enum.Material.SmoothPlastic
    p.Color = cosColor(); p.Transparency = Config.cosmetics.transparency; p.Size = size
    if shape == "cone" then local m = Instance.new("SpecialMesh"); m.MeshType = Enum.MeshType.Cone; m.Parent = p
    elseif shape == "wedge" then local m = Instance.new("SpecialMesh"); m.MeshType = Enum.MeshType.Wedge; m.Parent = p
    elseif shape == "sphere" then local m = Instance.new("SpecialMesh"); m.MeshType = Enum.MeshType.Sphere; m.Parent = p
    elseif shape == "cylinder" then local m = Instance.new("SpecialMesh"); m.MeshType = Enum.MeshType.Cylinder; m.Parent = p end
    p.Parent = cosmeticFolder
    return p
end

local function updateCosmetics(char)
    ensureCosmeticFolder()
    if KILL_SWITCH or not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local head = char:FindFirstChild("Head")
    if not hrp then return end
    if not Config.cosmetics.enabled then
        for _, c in pairs(cosmeticFolder:GetChildren()) do c:Destroy() end
        return
    end
    local function find(n) return cosmeticFolder:FindFirstChild(n) end

    local hat = find("Hat")
    if Config.cosmetics.hat ~= "none" and head then
        if not hat then hat = makePart("Hat", Vector3.new(1.6, 1.2, 1.6), "cone") end
        hat.CFrame = CFrame.new(head.Position + Vector3.new(0, 1.2, 0))
        hat.Color = cosColor(); hat.Transparency = Config.cosmetics.transparency
    elseif hat then hat:Destroy() end

    for _, side in ipairs({"L","R"}) do
        local wing = find("Wing" .. side)
        if Config.cosmetics.wings ~= "none" then
            if not wing then wing = makePart("Wing" .. side, Vector3.new(0.15, 1.8, 2.4), "wedge") end
            local sign = (side == "L") and -1 or 1
            local base = CFrame.new(hrp.Position) * hrp.CFrame.Rotation
            wing.CFrame = base * CFrame.new(sign * Config.cosmetics.wingSpread, 0.4, 0.8) * CFrame.Angles(0, sign * math.rad(25), sign * math.rad(15))
            wing.Color = cosColor(); wing.Transparency = Config.cosmetics.transparency
        elseif wing then wing:Destroy() end
    end

    local aura = find("Aura")
    if Config.cosmetics.aura ~= "none" then
        if not aura then
            aura = Instance.new("SphereHandleAdornment"); aura.Name = "Aura"; aura.Radius = 3.2; aura.AlwaysOnTop = true; aura.Parent = cosmeticFolder
        end
        aura.Adornee = hrp; aura.Color3 = cosColor(); aura.Transparency = Config.cosmetics.transparency + 0.25
    elseif aura then aura:Destroy() end

    local pet = find("Pet")
    if Config.cosmetics.pet ~= "none" then
        if not pet then pet = makePart("Pet", Vector3.new(0.5, 0.5, 0.5), "sphere") end
        local t = tick() * 2
        pet.CFrame = CFrame.new(hrp.Position + Vector3.new(math.cos(t) * 1.6, -1.2, math.sin(t) * 1.6))
        pet.Color = cosColor(); pet.Transparency = Config.cosmetics.transparency
    elseif pet then pet:Destroy() end
end

-- ================= OVERLAY =================
local tgkLabel
local function ensureOverlay()
    if tgkLabel then return end
    if not HAS_DRAWING then return end
    tgkLabel = Drawing.new("Text")
    tgkLabel.Size = Config.overlay.size; tgkLabel.Center = true; tgkLabel.Outline = true
    tgkLabel.Color = Config.overlay.color; tgkLabel.Visible = Config.overlay.enabled
end
local function updateOverlay()
    if not Config.overlay.enabled then if tgkLabel then tgkLabel.Visible = false end; return end
    ensureOverlay()
    if tgkLabel then
        local vs = Camera.ViewportSize
        tgkLabel.Text = Config.overlay.tgkText
        tgkLabel.Position = Vector2.new(vs.X/2 + Config.overlay.position.X, vs.Y/2 + Config.overlay.position.Y)
        tgkLabel.Color = Config.overlay.color; tgkLabel.Visible = true
    end
end

-- ================= WEATHER =================
local weatherFolder, weatherPart, weatherEmitter
local function ensureWeather()
    if weatherFolder and weatherFolder.Parent then return end
    weatherFolder = Instance.new("Folder"); weatherFolder.Name = "ST_Weather"
    pcall(function() weatherFolder.Parent = Camera end)
    weatherPart = Instance.new("Part"); weatherPart.Name = "WeatherPart"; weatherPart.Anchored = true
    weatherPart.CanCollide = false; weatherPart.CanQuery = false; weatherPart.CanTouch = false
    weatherPart.Transparency = 1; weatherPart.Size = Vector3.new(1,1,1); weatherPart.Parent = weatherFolder
    if HAS_PE then weatherEmitter = Instance.new("ParticleEmitter"); weatherEmitter.Name = "WeatherPE"; weatherEmitter.Parent = weatherPart end
end
local function applyWeatherSettings()
    if not weatherEmitter then return end
    local t = Config.weather.type; local mult = math.clamp(Config.weather.intensity, 1, 3)
    if t == "winter" or t == "snow" then
        weatherEmitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
        weatherEmitter.Color = ColorSequence.new(Color3.new(1,1,1))
        weatherEmitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0.3) })
        weatherEmitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.85) })
        weatherEmitter.Lifetime = NumberRange.new(3, 5); weatherEmitter.Speed = NumberRange.new(2, 4)
        weatherEmitter.SpreadAngle = Vector2.new(15, 15); weatherEmitter.Rotation = NumberRange.new(0, 360)
        weatherEmitter.RotSpeed = NumberRange.new(-30, 30); weatherEmitter.Rate = 35 * mult
    elseif t == "halloween" then
        weatherEmitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
        weatherEmitter.Color = ColorSequence.new(Config.halloween.color)
        weatherEmitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.5) })
        weatherEmitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.95) })
        weatherEmitter.Lifetime = NumberRange.new(2, 4); weatherEmitter.Speed = NumberRange.new(1, 2)
        weatherEmitter.SpreadAngle = Vector2.new(180, 180); weatherEmitter.Rate = 18 * mult
    else
        weatherEmitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
        weatherEmitter.Color = ColorSequence.new(Color3.fromRGB(150,180,255))
        weatherEmitter.Size = NumberSequence.new(0.08); weatherEmitter.Transparency = NumberSequence.new(0.6)
        weatherEmitter.Lifetime = NumberRange.new(0.8, 1.2); weatherEmitter.Speed = NumberRange.new(35, 45)
        weatherEmitter.SpreadAngle = Vector2.new(2, 2); weatherEmitter.Rate = 70 * mult
    end
    weatherEmitter.Enabled = true
end
local weatherTimer = 0
local function updateWeather(dt)
    if KILL_SWITCH or not Config.weather.enabled then if weatherFolder then weatherFolder.Parent = nil end; return end
    weatherTimer = weatherTimer + dt
    if weatherTimer < Config.stealth.rateWeather then return end
    weatherTimer = 0
    ensureWeather()
    if weatherFolder then pcall(function() weatherFolder.Parent = Camera end) end
    if Config.weather.daylight and Config.stealth.allowLighting then
        pcall(function()
            Lighting.Brightness = Config.weather.brightness
            Lighting.ClockTime = 14
            Lighting.OutdoorAmbient = Color3.fromRGB(160,170,190)
        end)
    end
    if weatherPart and weatherEmitter then
        local camPos = Camera.CFrame.Position
        local look = Camera.CFrame.LookVector
        weatherPart.CFrame = CFrame.new(camPos + look * 30 + Vector3.new(0, 20, 0))
        weatherEmitter.EmissionDirection = Enum.NormalId.Bottom
        if weatherEmitter.Parent ~= weatherPart then weatherEmitter.Parent = weatherPart end
    end
end

-- ================= KILL SOUND =================
local killSound = Instance.new("Sound")
killSound.Name = "ST_KillSound"; killSound.Volume = Config.killSound.volume; killSound.SoundId = Config.killSound.id
pcall(function() killSound.Parent = SoundService end)
local lastHitTarget, lastHitTime = nil, 0
local function bindCharacter(char, isLocal)
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
    if not hum then return end
    if not isLocal then
        hum.HealthChanged:Connect(function(newH)
            if lastHitTarget == char and (tick() - lastHitTime) < 3 then
                if newH <= 0 and Config.killSound.enabled then
                    pcall(function() killSound:Play() end); lastHitTarget = nil
                end
            end
        end)
    end
end

-- ================= UI =================
local UI_VISIBLE = true
local function buildUI()
    local gui = Instance.new("ScreenGui"); gui.Name = "ST_RivalsAIO"; gui.ResetOnSpawn = false; gui.Parent = CoreGui
    local root = Instance.new("Frame")
    root.Size = UDim2.new(0, 820, 0, 520); root.Position = UDim2.new(0.5, -410, 0.5, -260)
    root.BackgroundColor3 = ST.bg; root.BorderSizePixel = 0; root.Active = true; root.Draggable = true; root.Parent = gui

    local accentLine = Instance.new("Frame")
    accentLine.Size = UDim2.new(1, 0, 0, 2); accentLine.BackgroundColor3 = ST.accent; accentLine.BorderSizePixel = 0; accentLine.Parent = root

    local side = Instance.new("Frame")
    side.Size = UDim2.new(0, 58, 1, 0); side.Position = UDim2.new(0, 0, 0, 2)
    side.BackgroundColor3 = ST.panel; side.BorderSizePixel = 0; side.Parent = root
    local logo = Instance.new("TextLabel")
    logo.Size = UDim2.new(1, 0, 0, 58); logo.BackgroundTransparency = 1
    logo.Text = "ST"; logo.TextColor3 = ST.accent; logo.Font = Enum.Font.GothamBlack; logo.TextSize = 22; logo.Parent = side

    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, -58, 1, -2); content.Position = UDim2.new(0, 58, 0, 2)
    content.BackgroundTransparency = 1; content.Parent = root

    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 40); header.BackgroundColor3 = ST.panel; header.BorderSizePixel = 0; header.Parent = content
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -16, 1, 0); title.Position = UDim2.new(0, 12, 0, 0)
    title.BackgroundTransparency = 1; title.Text = "ST | Rivals AIO v17 — Binds"
    title.TextColor3 = ST.text; title.Font = Enum.Font.GothamBold; title.TextSize = 14; title.TextXAlignment = Enum.TextXAlignment.Left; title.Parent = header

    local tabBar = Instance.new("Frame")
    tabBar.Size = UDim2.new(1, 0, 0, 34); tabBar.Position = UDim2.new(0, 0, 0, 40)
    tabBar.BackgroundColor3 = ST.panel2; tabBar.BorderSizePixel = 0; tabBar.Parent = content

    local pages = {}
    local tabs = { "Aimbot", "ESP", "Reality", "Cosmetics", "Colors", "Visuals", "Weather", "Halloween", "Binds", "Profile", "Misc" }
    local function makePage(name)
        local pg = Instance.new("ScrollingFrame")
        pg.Size = UDim2.new(1, 0, 1, -74); pg.Position = UDim2.new(0, 0, 0, 74)
        pg.BackgroundTransparency = 1; pg.BorderSizePixel = 0; pg.ScrollBarThickness = 3
        pg.CanvasSize = UDim2.new(0, 0, 0, 1000); pg.Visible = false; pg.Parent = content; pages[name] = pg; return pg
    end
    for i, t in ipairs(tabs) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, 74, 1, 0); b.Position = UDim2.new(0, (i-1)*74, 0, 0)
        b.BackgroundTransparency = 1; b.Text = t; b.TextColor3 = ST.textDim
        b.Font = Enum.Font.Gotham; b.TextSize = 10; b.Parent = tabBar
        local pg = makePage(t)
        b.MouseButton1Click:Connect(function()
            for k, p2 in pairs(pages) do p2.Visible = (k == t) end
        end)
    end
    pages["Aimbot"].Visible = true

    local function addCheck(pg, y, label, get, set)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, 340, 0, 24); b.Position = UDim2.new(0, 12, 0, y)
        b.BackgroundColor3 = ST.panel2; b.TextColor3 = ST.text; b.Font = Enum.Font.Gotham
        b.Text = "  " .. (get() and "[ON] " or "[OFF] ") .. label
        b.TextXAlignment = Enum.TextXAlignment.Left; b.Parent = pg
        b.MouseButton1Click:Connect(function()
            set(not get()); b.Text = "  " .. (get() and "[ON] " or "[OFF] ") .. label; saveCfg()
        end)
    end
    local function addSlider(pg, y, label, min, max, get, set)
        local holder = Instance.new("Frame")
        holder.Size = UDim2.new(0, 340, 0, 40); holder.Position = UDim2.new(0, 12, 0, y)
        holder.BackgroundColor3 = ST.panel2; holder.BorderSizePixel = 0; holder.Parent = pg
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(0.7, 0, 0, 16); lbl.BackgroundTransparency = 1
        lbl.Text = label; lbl.TextColor3 = ST.textDim; lbl.Font = Enum.Font.Gotham; lbl.TextSize = 12; lbl.Parent = holder
        local val = Instance.new("TextLabel")
        val.Size = UDim2.new(0.3, 0, 0, 16); val.Position = UDim2.new(0.7, 0, 0, 0)
        val.BackgroundTransparency = 1; val.Text = tostring(get()); val.TextColor3 = ST.accent; val.Font = Enum.Font.Gotham; val.TextSize = 12; val.Parent = holder
        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(1, -8, 0, 4); bar.Position = UDim2.new(0, 4, 0, 28); bar.BackgroundColor3 = Color3.fromRGB(40,40,52); bar.Parent = holder
        local fill = Instance.new("Frame")
        fill.Size = UDim2.new((get()-min)/(max-min), 0, 1, 0); fill.BackgroundColor3 = ST.accent; fill.Parent = bar
        local function upd(x)
            local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            local v = min + (max - min) * rel; set(v); val.Text = tostring(math.floor(v * 100) / 100)
            fill.Size = UDim2.new(rel, 0, 1, 0); saveCfg()
        end
        bar.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                upd(inp.Position.X)
                local c1, c2
                c1 = UIS.InputChanged:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then upd(i.Position.X) end end)
                c2 = UIS.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then if c1 then c1:Disconnect() end; if c2 then c2:Disconnect() end end end)
            end
        end)
    end
    local function addColorBtn(pg, y, label, get, set)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, 340, 0, 26); b.Position = UDim2.new(0, 12, 0, y)
        b.BackgroundColor3 = get(); b.Text = label; b.TextColor3 = Color3.new(1,1,1); b.Font = Enum.Font.Gotham; b.Parent = pg
        b.MouseButton1Click:Connect(function()
            local h, s, v = Color3.toHSV(get()); h = (h + 0.05) % 1
            set(Color3.fromHSV(h, s, v)); b.BackgroundColor3 = get(); saveCfg()
        end)
    end

    -- Aimbot
    local aY = 10
    addCheck(pages["Aimbot"], aY, "Aimbot enabled", function() return Config.aim.enabled end, function(v) Config.aim.enabled = v end); aY = aY + 30
    addSlider(pages["Aimbot"], aY, "Smooth", 0.1, 1.0, function() return math.floor(Config.aim.smooth*100) end, function(v) Config.aim.smooth = v/100 end); aY = aY + 44
    addSlider(pages["Aimbot"], aY, "Jitter", 0, 2, function() return math.floor(Config.aim.jitter*100) end, function(v) Config.aim.jitter = v/100 end); aY = aY + 44
    addSlider(pages["Aimbot"], aY, "Reaction", 0.05, 0.5, function() return math.floor(Config.aim.reaction*100) end, function(v) Config.aim.reaction = v/100 end); aY = aY + 44
    addSlider(pages["Aimbot"], aY, "FOV", 40, 200, function() return Config.aim.fov end, function(v) Config.aim.fov = v end); aY = aY + 44

    -- ESP
    local eY = 10
    addCheck(pages["ESP"], eY, "ESP", function() return Config.esp.enabled end, function(v) Config.esp.enabled = v end); eY = eY + 30
    addCheck(pages["ESP"], eY, "Name", function() return Config.esp.name end, function(v) Config.esp.name = v end); eY = eY + 30
    addCheck(pages["ESP"], eY, "Dist", function() return Config.esp.dist end, function(v) Config.esp.dist = v end); eY = eY + 30
    addCheck(pages["ESP"], eY, "HP", function() return Config.esp.hp end, function(v) Config.esp.hp = v end); eY = eY + 30
    addCheck(pages["ESP"], eY, "Chams", function() return Config.esp.chams end, function(v) Config.esp.chams = v end); eY = eY + 30
    addCheck(pages["ESP"], eY, "Inventory", function() return Config.esp.showInventory end, function(v) Config.esp.showInventory = v end); eY = eY + 30
    addCheck(pages["ESP"], eY, "Tracers", function() return Config.esp.tracers end, function(v) Config.esp.tracers = v end); eY = eY + 30
    addCheck(pages["ESP"], eY, "Floating labels", function() return Config.esp.floatingLabels end, function(v) Config.esp.floatingLabels = v end); eY = eY + 30

    -- Reality
    local rY = 10
    addCheck(pages["Reality"], rY, "Reality filter", function() return Config.reality.enabled end, function(v) Config.reality.enabled = v end); rY = rY + 30
    addCheck(pages["Reality"], rY, "FOV dome", function() return Config.reality.fovDome end, function(v) Config.reality.fovDome = v end); rY = rY + 30
    addCheck(pages["Reality"], rY, "Crosshair", function() return Config.reality.crosshair end, function(v) Config.reality.crosshair = v end); rY = rY + 30
    addSlider(pages["Reality"], rY, "Tint transparency", 0, 1, function() return Config.reality.tintTransparency end, function(v) Config.reality.tintTransparency = v end); rY = rY + 44
    addSlider(pages["Reality"], rY, "FOV dome radius", 60, 260, function() return Config.reality.fovDomeRadius end, function(v) Config.reality.fovDomeRadius = v end); rY = rY + 44
    addColorBtn(pages["Reality"], rY, "Tint color", function() return Config.reality.tint end, function(c) Config.reality.tint = c end); rY = rY + 30
    addColorBtn(pages["Reality"], rY, "Crosshair color", function() return Config.reality.crosshairColor end, function(c) Config.reality.crosshairColor = c end); rY = rY + 30

    -- Cosmetics
    local cY = 10
    addCheck(pages["Cosmetics"], cY, "Cosmetics", function() return Config.cosmetics.enabled end, function(v) Config.cosmetics.enabled = v end); cY = cY + 30
    addCheck(pages["Cosmetics"], cY, "Rainbow", function() return Config.cosmetics.rainbow end, function(v) Config.cosmetics.rainbow = v end); cY = cY + 30
    addSlider(pages["Cosmetics"], cY, "Transparency", 0, 1, function() return Config.cosmetics.transparency end, function(v) Config.cosmetics.transparency = v end); cY = cY + 44
    addSlider(pages["Cosmetics"], cY, "Spin", 0, 5, function() return Config.cosmetics.spinSpeed end, function(v) Config.cosmetics.spinSpeed = v end); cY = cY + 44

    -- Colors
    local colY = 10
    addColorBtn(pages["Colors"], colY, "ESP Color", function() return Config.esp.color end, function(c) Config.esp.color = c end); colY = colY + 30
    addColorBtn(pages["Colors"], colY, "Chams Color", function() return Config.esp.chamsColor end, function(c) Config.esp.chamsColor = c end); colY = colY + 30
    addColorBtn(pages["Colors"], colY, "Cosmetics Color", function() return Config.cosmetics.color end, function(c) Config.cosmetics.color = c end); colY = colY + 30
    addColorBtn(pages["Colors"], colY, "Hands Color", function() return Config.visuals.handsColor end, function(c) Config.visuals.handsColor = c end); colY = colY + 30
    addColorBtn(pages["Colors"], colY, "Weapon Color", function() return Config.visuals.weaponColor end, function(c) Config.visuals.weaponColor = c end); colY = colY + 30
    addColorBtn(pages["Colors"], colY, "TGK Color", function() return Config.overlay.color end, function(c) Config.overlay.color = c end); colY = colY + 30

    -- Visuals
    local vY = 10
    addCheck(pages["Visuals"], vY, "Hands", function() return Config.visuals.hands end, function(v) Config.visuals.hands = v end); vY = vY + 30
    addCheck(pages["Visuals"], vY, "Weapon", function() return Config.visuals.weapon end, function(v) Config.visuals.weapon = v end); vY = vY + 30

    -- Weather
    local wY = 10
    addCheck(pages["Weather"], wY, "Weather", function() return Config.weather.enabled end, function(v) Config.weather.enabled = v end); wY = wY + 30
    addCheck(pages["Weather"], wY, "Daylight", function() return Config.weather.daylight end, function(v) Config.weather.daylight = v end); wY = wY + 30
    addSlider(pages["Weather"], wY, "Intensity", 1, 3, function() return Config.weather.intensity end, function(v) Config.weather.intensity = v end); wY = wY + 44
    local typeBtn = Instance.new("TextButton")
    typeBtn.Size = UDim2.new(0, 180, 0, 24); typeBtn.Position = UDim2.new(0, 12, 0, wY)
    typeBtn.BackgroundColor3 = ST.panel2; typeBtn.TextColor3 = ST.text; typeBtn.Font = Enum.Font.Gotham
    typeBtn.Text = "Type: " .. Config.weather.type; typeBtn.Parent = pages["Weather"]
    typeBtn.MouseButton1Click:Connect(function()
        local order = {"winter","snow","rain","halloween"}
        local idx = 1
        for i, v in ipairs(order) do if v == Config.weather.type then idx = i end end
        Config.weather.type = order[(idx % #order) + 1]
        typeBtn.Text = "Type: " .. Config.weather.type
        applyWeatherSettings(); saveCfg()
    end)

    -- Halloween
    local hY = 10
    addCheck(pages["Halloween"], hY, "Halloween mode", function() return Config.halloween.enabled end, function(v)
        Config.halloween.enabled = v
        Config.weather.type = v and "halloween" or "winter"
        applyWeatherSettings()
    end); hY = hY + 30
    addColorBtn(pages["Halloween"], hY, "Halloween Color", function() return Config.halloween.color end, function(c) Config.halloween.color = c end); hY = hY + 30

    -- ===== BINDS PAGE =====
    local bPage = pages["Binds"]
    local bY = 10

    local function addBindRow(label, getter, setter)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, 340, 0, 26); b.Position = UDim2.new(0, 12, 0, bY)
        b.BackgroundColor3 = ST.panel2; b.TextColor3 = ST.text; b.Font = Enum.Font.Gotham
        b.TextXAlignment = Enum.TextXAlignment.Left
        local function refresh()
            local kc = getter()
            b.Text = "  " .. label .. ": " .. (kc and kc.Name or "не задано")
        end
        refresh()
        b.Parent = bPage
        b.MouseButton1Click:Connect(function()
            b.Text = "  " .. label .. ": нажми клавишу..."
            local conn
            conn = UIS.InputBegan:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.Keyboard then
                    setter(inp.KeyCode)
                    if conn then conn:Disconnect() end
                    refresh()
                    saveCfg()
                end
            end)
        end)
        bY = bY + 30
    end

    addBindRow("Open Menu", function() return Config.menuKey end, function(kc) Config.menuKey = kc end)
    addBindRow("Aimbot Hold", function() return Config.binds.aimbotHold end, function(kc) Config.binds.aimbotHold = kc end)
    addBindRow("Aimbot Toggle", function() return Config.binds.aimbotToggle end, function(kc) Config.binds.aimbotToggle = kc end)
    addBindRow("Kill Switch", function() return Config.binds.killSwitch end, function(kc) Config.binds.killSwitch = kc end)
    addBindRow("Reload UI", function() return Config.binds.reloadUI end, function(kc) Config.binds.reloadUI = kc end)
    addBindRow("Welcome Close", function() return Config.binds.welcomeClose end, function(kc) Config.binds.welcomeClose = kc end)

    -- Profile
    local pY = 10
    local prof = Instance.new("TextLabel")
    prof.Size = UDim2.new(1, -24, 0, 220); prof.Position = UDim2.new(0, 12, 0, pY)
    prof.BackgroundTransparency = 1; prof.TextWrapped = true; prof.TextXAlignment = Enum.TextXAlignment.Left
    prof.TextColor3 = ST.text; prof.Font = Enum.Font.Gotham; prof.TextSize = 13; prof.Parent = pages["Profile"]
    local function refreshProfile()
        prof.Text = string.format(
            "Ник: %s (@%s)\nUserId: %d\nУстройство: %s\nExecutor: %s\nHWID: %s\nАптайм: %d сек\nПрофиль: %s",
            LP.DisplayName, LP.Name, LP.UserId, DEVICE, EXEC, HWID,
            math.floor(tick() - START_TIME), Config.profileName
        )
    end
    refreshProfile()
    task.spawn(function() while true do task.wait(1); pcall(refreshProfile) end end)

    -- Misc
    local mY = 10
    addCheck(pages["Misc"], mY, "TGK overlay", function() return Config.overlay.enabled end, function(v) Config.overlay.enabled = v end); mY = mY + 30
    addCheck(pages["Misc"], mY, "Welcome popup", function() return Config.ui.showWelcome end, function(v) Config.ui.showWelcome = v end); mY = mY + 30
    addSlider(pages["Misc"], mY, "Welcome auto-close (s)", 2, 10, function() return Config.ui.welcomeAutoClose end, function(v) Config.ui.welcomeAutoClose = math.floor(v) end); mY = mY + 44

    local profBox = Instance.new("TextBox")
    profBox.Size = UDim2.new(0, 180, 0, 26); profBox.Position = UDim2.new(0, 12, 0, mY)
    profBox.BackgroundColor3 = ST.panel2; profBox.TextColor3 = ST.text; profBox.PlaceholderText = "profile name"
    profBox.Text = Config.profileName; profBox.Font = Enum.Font.Gotham; profBox.TextSize = 12; profBox.Parent = pages["Misc"]
    local saveBtn = Instance.new("TextButton")
    saveBtn.Size = UDim2.new(0, 100, 0, 26); saveBtn.Position = UDim2.new(0, 196, 0, mY)
    saveBtn.BackgroundColor3 = ST.accent; saveBtn.Text = "Save cfg"; saveBtn.TextColor3 = Color3.new(1,1,1); saveBtn.Font = Enum.Font.GothamBold; saveBtn.Parent = pages["Misc"]
    saveBtn.MouseButton1Click:Connect(function() saveCfg(profBox.Text ~= "" and profBox.Text or "default") end)

    local loadBtn = Instance.new("TextButton")
    loadBtn.Size = UDim2.new(0, 100, 0, 26); loadBtn.Position = UDim2.new(0, 300, 0, mY)
    loadBtn.BackgroundColor3 = ST.panel2; loadBtn.Text = "Load cfg"; loadBtn.TextColor3 = ST.text; loadBtn.Font = Enum.Font.Gotham; loadBtn.Parent = pages["Misc"]
    loadBtn.MouseButton1Click:Connect(function()
        local name = profBox.Text ~= "" and profBox.Text or "default"
        if loadCfg(name) then saveCfg(name); pcall(function() gui:Destroy() end); buildUI() end
    end)

    -- apply visibility
    gui.Enabled = UI_VISIBLE
    return gui
end

-- ================= INIT =================
for _, p in pairs(Players:GetPlayers()) do if p ~= LP then mkESP(p) end end
Players.PlayerAdded:Connect(function(p) if p ~= LP then mkESP(p) end; p.CharacterAdded:Connect(function(c) bindCharacter(c, false) end) end)
Players.PlayerRemoving:Connect(function(p) rmESP(p); local hl = hlMap[p]; if hl then pcall(function() hl:Destroy() end); hlMap[p] = nil end end)
LP.CharacterAdded:Connect(function(c) task.wait(0.5); applyVisuals(c); updateCosmetics(c) end)
if LP.Character then applyVisuals(LP.Character); updateCosmetics(LP.Character) end
for _, p in pairs(Players:GetPlayers()) do if p.Character then bindCharacter(p.Character, p == LP) end end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() Camera = Workspace.CurrentCamera end)

-- ================= BIND HANDLING =================
-- Нажатия обрабатываем здесь
UIS.InputBegan:Connect(function(inp, gp)
    if gp then return end
    if inp.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local k = inp.KeyCode

    -- menu toggle
    if k == Config.menuKey then
        UI_VISIBLE = not UI_VISIBLE
        if CoreGui:FindFirstChild("ST_RivalsAIO") then
            CoreGui.ST_RivalsAIO.Enabled = UI_VISIBLE
        else
            pcall(buildUI)
        end
        return
    end

    -- aimbot hold
    if Config.binds.aimbotHold and k == Config.binds.aimbotHold then
        holdKey = k
        return
    end

    -- aimbot toggle
    if Config.binds.aimbotToggle and k == Config.binds.aimbotToggle then
        Config.aim.enabled = not Config.aim.enabled
        saveCfg()
        return
    end

    -- kill switch
    if Config.binds.killSwitch and k == Config.binds.killSwitch then
        setKillSwitch(not KILL_SWITCH)
        return
    end

    -- reload UI
    if Config.binds.reloadUI and k == Config.binds.reloadUI then
        pcall(function()
            local old = CoreGui:FindFirstChild("ST_RivalsAIO")
            if old then old:Destroy() end
        end)
        pcall(buildUI)
        return
    end

    -- welcome close (если welcome открыт)
    if Config.binds.welcomeClose and k == Config.binds.welcomeClose then
        -- закрытие welcome обрабатывается в showWelcomePopup; здесь дубль на случай
        return
    end
end)

UIS.InputEnded:Connect(function(inp, gp)
    if inp.UserInputType == Enum.UserInputType.Keyboard then
        if Config.binds.aimbotHold and inp.KeyCode == Config.binds.aimbotHold then
            holdKey = nil
        end
    end
end)

-- ================= PERSISTENT WATCHER =================
if _G.ST_RIVALS_RUNNING then
    pcall(function() if _G.ST_RIVALS_CLEANUP then _G.ST_RIVALS_CLEANUP() end end)
end
_G.ST_RIVALS_RUNNING = true
local cleanupFns = {}
local function registerCleanup(fn) table.insert(cleanupFns, fn) end
_G.ST_RIVALS_CLEANUP = function()
    for _, fn in ipairs(cleanupFns) do pcall(fn) end
    cleanupFns = {}
    _G.ST_RIVALS_RUNNING = false
end

local function uiExists()
    return CoreGui and CoreGui:FindFirstChild("ST_RivalsAIO") ~= nil
end
local function ensureUI()
    if not uiExists() then pcall(buildUI) end
end
local function ensureCamera()
    if Workspace.CurrentCamera and Workspace.CurrentCamera ~= Camera then
        Camera = Workspace.CurrentCamera
        pcall(ensureWeather); pcall(ensureCosmeticFolder); pcall(ensureReality)
    end
end
local function reapplyAll()
    local char = LP.Character
    if char then
        pcall(function() applyVisuals(char) end)
        pcall(function() updateCosmetics(char) end)
        pcall(function() bindCharacter(char, true) end)
    end
    pcall(loadCfg, Config.profileName)
    pcall(ensureUI)
    pcall(ensureCamera)
end

local cConn = LP.CharacterAdded:Connect(function() task.wait(0.5); reapplyAll() end)
registerCleanup(function() cConn:Disconnect() end)
local camConn = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() task.wait(0.2); ensureCamera() end)
registerCleanup(function() camConn:Disconnect() end)
local watchdog = task.spawn(function()
    while _G.ST_RIVALS_RUNNING do
        task.wait(2)
        pcall(ensureUI); pcall(ensureCamera)
        pcall(function() if LP.Character then applyVisuals(LP.Character); updateCosmetics(LP.Character) end end)
    end
end)
registerCleanup(function() pcall(function() task.cancel(watchdog) end) end)

-- ================= START =================
showWelcomePopup(function()
    local g = buildUI()
    if g then g.Enabled = UI_VISIBLE end
    reapplyAll()
end)

-- ================= MAIN LOOP =================
RunService.RenderStepped:Connect(function(dt)
    if KILL_SWITCH then return end
    updateReality()
    updateESP(dt)
    local char = LP.Character
    if char then applyVisuals(char); updateCosmetics(char) end
    if fovCircle then
        if Config.aim.enabled then
            fovCircle.Position = Camera.ViewportSize / 2
            fovCircle.Radius = Config.aim.fov
            fovCircle.Color = Config.esp.color
            fovCircle.Visible = true
        else fovCircle.Visible = false end
    end
    if Config.aim.enabled then
        local t = getTarget()
        if t and Config.binds.aimbotHold and holdKey == Config.binds.aimbotHold then
            aimTick(dt)
        elseif Config.binds.aimbotHold == nil then
            -- если бинд не задан — aimbot не наводится (только индикатор)
        end
    end
    updateOverlay()
    updateWeather(dt)
end)