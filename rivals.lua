--[[
    ST — Rivals AIO (clean build)
    All OFF by default. Menu: RightShift.
    Aimbot toggle, ESP (HP bottom, tracers), crosshair (spin/RGB),
    pastel palette, 3D cosmetics (MeshId/TextureId), Close dialog.
]]

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local Workspace    = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local LP = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local HAS_DRAWING = (typeof(Drawing) == "table" and Drawing.new ~= nil)
local HAS_HL      = pcall(function() return Instance.new("Highlight") end)

local PlayerGui = LP:WaitForChild("PlayerGui")
local CoreGui = PlayerGui
pcall(function()
    local cg = game:GetService("CoreGui")
    if cg then CoreGui = cg end
end)

for _, c in ipairs({CoreGui, PlayerGui}) do
    if c then
        for _, n in ipairs({"ST_RivalsAIO","ST_Welcome","ST_Cosmetic","ST_HL","ST_CloseDialog","ST_Palette"}) do
            local o = c:FindFirstChild(n); if o then pcall(function() o:Destroy() end) end
        end
    end
end
if _G.ST_CLEANUP then pcall(_G.ST_CLEANUP) end

local function parentGui(g)
    local ok = pcall(function() g.Parent = PlayerGui end)
    if not ok then pcall(function() g.Parent = CoreGui end) end
end

-- ================= COSMETIC PRESETS (твои ID) =================
local COS_PRESETS = {
    wings = {
        { name = "Robo (Subspace)", mesh = 134668998982711, tex = 93601620048056 },
        { name = "Halloween Pumpkin", mesh = 11325826981, tex = 11325832466 },
        { name = "Tix Wings", mesh = 382868293, tex = 382868351 },
        { name = "Wingssc", mesh = 139638260314263, tex = nil },
    },
    halo = {
        { name = "Green Halo", mesh = 6462228984, tex = 6462229062 },
    },
    hat = {
        { name = "Dunce Cone", mesh = 15310891, tex = 15310898 },
        { name = "Witch Hat", mesh = 1165248, tex = 1165237 },
        { name = "White Witch", mesh = 1165242, tex = 5206966 },
        { name = "Pumpkin Witch", mesh = 131355863, tex = 131355883 },
        { name = "King Crown", mesh = 585831505, tex = 6858318706 },
        { name = "Rainbow Hat", mesh = 10157297094, tex = nil },
        { name = "Elf Hat", mesh = 8096291741, tex = nil },
    },
    pet = {
        { name = "Dragon Koi Evolved", mesh = 122344250579609 },
        { name = "Ribbon Dragon", mesh = 93030591621601 },
        { name = "Starlight Mini Dragon", mesh = 129673504406607 },
        { name = "Dragon Koi Baby", mesh = 109861838304484 },
        { name = "Ember Dragon", mesh = 75156288929394 },
    },
    head = {
        { name = "Among Us", mesh = 6779025456, tex = 6779025490 },
        { name = "Rainbow Head", mesh = 6241458355, tex = 6241458390 },
        { name = "Skull", mesh = 36869983, tex = 36869975 },
    },
}

local function asset(id)
    if not id then return "" end
    return "rbxassetid://" .. tostring(id)
end

-- ================= CONFIG (ALL OFF) =================
local WEAPONS = { "Exogun", "Energy Rifle", "Freeze Ray", "Flare Gun", "Slingshot" }
local function wdef() return { fov = 120, hitChance = 65, hitPart = "Head" } end

local Config = {
    aim = { enabled = false, fov = 120, smooth = 0.32, jitter = 0.6, reaction = 0.18, weapons = {} },
    esp = {
        enabled = false, color = Color3.fromRGB(180,238,242),
        name = true, dist = true, hpBottom = true,
        chams = false, chamsColor = Color3.fromRGB(220,205,250),
        chamsFill = 0.55, chamsOutline = 0.1, tracers = true,
    },
    visuals = { hands = false, handsColor = Color3.fromRGB(190,220,255), handsTransp = 0.5,
                weapon = false, weaponColor = Color3.fromRGB(255,220,200), weaponTransp = 0.3 },
    crosshair = { enabled = false, spin = false, rgb = false,
                  color = Color3.fromRGB(245,247,250), size = 10, thickness = 2,
                  spinSpeed = 2.0, gap = 4 },
    cosmetics = {
        enabled = false,
        kind = "none", -- none | wings | halo | hat | pet | head
        presetIndex = 1,
        color = Color3.fromRGB(180,238,242),
        transp = 0.15,
    },
    menuKey = Enum.KeyCode.RightShift,
}
for _, w in ipairs(WEAPONS) do Config.aim.weapons[w] = wdef() end

-- ================= STYLE =================
local ST = {
    bg = Color3.fromRGB(9,9,11), panel = Color3.fromRGB(15,15,19), panel2 = Color3.fromRGB(21,21,27),
    border = Color3.fromRGB(30,30,38), accent = Color3.fromRGB(180,238,242),
    text = Color3.fromRGB(235,235,245), dim = Color3.fromRGB(140,140,155),
    on = Color3.fromRGB(110,230,150), off = Color3.fromRGB(48,48,58),
}

-- ================= UTILS =================
local function alive(p)
    local c=p.Character; if not c then return false end
    local h=c:FindFirstChildOfClass("Humanoid"); return h and h.Health>0
end
local function part(p, name)
    local c=p.Character; if not c then return nil end
    return c:FindFirstChild(name) or c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart")
end
local function w2s(pos)
    local sp,on=Camera:WorldToViewportPoint(pos); return on and Vector2.new(sp.X,sp.Y) or nil
end
local function curWeapon()
    local c=LP.Character; if not c then return WEAPONS[1] end
    for _,t in ipairs(c:GetChildren()) do
        if t:IsA("Tool") then
            local n=t.Name:lower()
            for _,w in ipairs(WEAPONS) do if n:find(w:lower()) then return w end end
        end
    end
    return WEAPONS[1]
end
local function hsv(speed)
    return Color3.fromHSV((tick()*(speed or 0.2))%1, 0.85, 1)
end

-- ================= DRAWING =================
local function mkD(t, props)
    if not HAS_DRAWING then return nil end
    local ok,o = pcall(function() return Drawing.new(t) end)
    if not ok or not o then return nil end
    if props then for k,v in pairs(props) do pcall(function() o[k]=v end) end end
    return o
end
local function rmD(o) if o and type(o)=="userdata" and o.Remove then pcall(function() o:Remove() end) end end

-- ================= WELCOME =================
local function showWelcome(done)
    local gui=Instance.new("ScreenGui"); gui.Name="ST_Welcome"; gui.ResetOnSpawn=false; parentGui(gui)
    local f=Instance.new("Frame")
    f.Size=UDim2.new(0,340,0,160); f.Position=UDim2.new(0.5,-170,0.5,-80)
    f.BackgroundColor3=ST.bg; f.BorderSizePixel=0; f.BackgroundTransparency=1; f.Parent=gui
    local ln=Instance.new("Frame"); ln.Size=UDim2.new(1,0,0,2); ln.BackgroundColor3=ST.accent; ln.BorderSizePixel=0; ln.Parent=f
    local sm=Instance.new("TextLabel"); sm.Size=UDim2.new(0,56,0,56); sm.Position=UDim2.new(0.5,-28,0,16)
    sm.BackgroundTransparency=1; sm.Text="🙂"; sm.TextScaled=true; sm.Parent=f
    local hi=Instance.new("TextLabel"); hi.Size=UDim2.new(1,-20,0,24); hi.Position=UDim2.new(0,10,0,78)
    hi.BackgroundTransparency=1; hi.Text="Привет, "..LP.DisplayName.."!"
    hi.TextColor3=ST.text; hi.Font=Enum.Font.GothamBold; hi.TextSize=15; hi.Parent=f
    local sb=Instance.new("TextLabel"); sb.Size=UDim2.new(1,-20,0,18); sb.Position=UDim2.new(0,10,0,104)
    sb.BackgroundTransparency=1; sb.Text="Загрузка..."; sb.TextColor3=ST.dim; sb.Font=Enum.Font.Gotham; sb.TextSize=12; sb.Parent=f
    local bg=Instance.new("Frame"); bg.Size=UDim2.new(1,-40,0,4); bg.Position=UDim2.new(0,20,0,134)
    bg.BackgroundColor3=ST.panel2; bg.BorderSizePixel=0; bg.Parent=f
    local bar=Instance.new("Frame"); bar.Size=UDim2.new(0,0,1,0); bar.BackgroundColor3=ST.accent; bar.BorderSizePixel=0; bar.Parent=bg
    TweenService:Create(f,TweenInfo.new(0.25),{BackgroundTransparency=0}):Play()
    TweenService:Create(bar,TweenInfo.new(1.5,Enum.EasingStyle.Quad),{Size=UDim2.new(1,0,1,0)}):Play()
    task.delay(1.7,function()
        TweenService:Create(f,TweenInfo.new(0.35),{BackgroundTransparency=1}):Play()
        task.wait(0.35); pcall(function() gui:Destroy() end); if done then done() end
    end)
end

-- ================= CROSSHAIR =================
local chLines = {}
local function ensureCrosshair()
    if not HAS_DRAWING then return end
    if #chLines == 0 then for i=1,4 do chLines[i]=mkD("Line",{Thickness=2,Visible=false}) end end
end
local function updateCrosshair()
    if not Config.crosshair.enabled then
        for _,l in ipairs(chLines) do if l then l.Visible=false end end; return
    end
    ensureCrosshair()
    local vs=Camera.ViewportSize; local cx,cy=vs.X/2,vs.Y/2
    local col = Config.crosshair.rgb and hsv(0.15) or Config.crosshair.color
    local ang = Config.crosshair.spin and (tick()*Config.crosshair.spinSpeed) or 0
    local g = Config.crosshair.gap; local s = Config.crosshair.size
    local dirs = { {1,0}, {0,1}, {-1,0}, {0,-1} }
    for i,d in ipairs(dirs) do
        local l = chLines[i]; if l then
            local dx,dy = d[1],d[2]
            if ang ~= 0 then local c,si=math.cos(ang),math.sin(ang); dx,dy = dx*c-dy*si, dx*si+dy*c end
            l.From = Vector2.new(cx + dx*g, cy + dy*g)
            l.To   = Vector2.new(cx + dx*(g+s), cy + dy*(g+s))
            l.Color = col; l.Thickness = Config.crosshair.thickness; l.Visible = true
        end
    end
end

-- ================= ESP =================
local esp, hlMap = {}, {}
local function mkESP(p)
    if not HAS_DRAWING then return end
    esp[p] = {
        box=mkD("Square",{Thickness=1.5,Filled=false,Visible=false}),
        name=mkD("Text",{Size=13,Center=true,Outline=true,Color=Color3.new(1,1,1),Visible=false}),
        dist=mkD("Text",{Size=11,Center=true,Outline=true,Color=Color3.fromRGB(220,220,220),Visible=false}),
        hp=mkD("Line",{Thickness=3,Visible=false}),
        hpBg=mkD("Line",{Thickness=3,Color=Color3.fromRGB(30,30,40),Visible=false}),
        tracer=mkD("Line",{Thickness=1,Visible=false}),
    }
end
local function rmESP(p)
    local o=esp[p]; if not o then return end
    for _,v in pairs(o) do rmD(v) end; esp[p]=nil
end
local function updHL(p, on)
    if not HAS_HL then return end
    local c=p.Character; local hl=hlMap[p]
    if not on or not c or not alive(p) then if hl then hl.Enabled=false end; return end
    if not hl then
        local ok,inst=pcall(function() return Instance.new("Highlight") end)
        if not ok or not inst then return end
        hl=inst; hl.Name="ST_HL"; hl.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
        pcall(function() hl.Parent=CoreGui end); hlMap[p]=hl
    end
    hl.Adornee=c; hl.FillColor=Config.esp.chamsColor; hl.OutlineColor=Config.esp.chamsColor
    hl.FillTransparency=Config.esp.chamsFill; hl.OutlineTransparency=Config.esp.chamsOutline; hl.Enabled=true
end
local espT=0
local function updateESP(dt)
    if not HAS_DRAWING then return end
    espT=espT+dt; if espT<1/30 then return end; espT=0
    for p,o in pairs(esp) do
        local show=(p~=LP) and alive(p) and Config.esp.enabled
        local h,hrp
        if show then h=part(p,"Head"); hrp=p.Character:FindFirstChild("HumanoidRootPart"); if not h or not hrp then show=false end end
        local function hide()
            for _,v in pairs(o) do if v and v.Visible~=nil then pcall(function() v.Visible=false end) end end
            updHL(p,false)
        end
        if not show then hide() else
            local hs=w2s(h.Position+Vector3.new(0,0.5,0)); local fs=w2s(hrp.Position-Vector3.new(0,3,0))
            if hs and fs then
                local hgt=math.abs(fs.Y-hs.Y); local w=hgt*0.45; local col=Config.esp.color
                o.box.Position=Vector2.new(hs.X-w/2,hs.Y); o.box.Size=Vector2.new(w,hgt); o.box.Color=col; o.box.Visible=true
                o.name.Text=p.DisplayName; o.name.Position=Vector2.new(hs.X,hs.Y-16); o.name.Visible=Config.esp.name
                local lph=LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
                local dm=lph and math.floor((lph.Position-hrp.Position).Magnitude) or 0
                o.dist.Text=dm.."m"; o.dist.Position=Vector2.new(hs.X,fs.Y+6); o.dist.Visible=Config.esp.dist
                local hum=p.Character:FindFirstChildOfClass("Humanoid")
                if hum and Config.esp.hpBottom then
                    local f=math.clamp(hum.Health/hum.MaxHealth,0,1)
                    local y=fs.Y+20
                    o.hpBg.From=Vector2.new(hs.X-w/2,y); o.hpBg.To=Vector2.new(hs.X+w/2,y); o.hpBg.Visible=true
                    o.hp.From=Vector2.new(hs.X-w/2,y); o.hp.To=Vector2.new(hs.X-w/2+w*f,y)
                    o.hp.Color=Color3.fromRGB(255*(1-f),255*f,0); o.hp.Visible=true
                else o.hp.Visible=false; o.hpBg.Visible=false end
                if Config.esp.tracers then
                    local vs=Camera.ViewportSize
                    o.tracer.From=Vector2.new(vs.X/2,vs.Y); o.tracer.To=Vector2.new(hs.X,hs.Y)
                    o.tracer.Color=col; o.tracer.Visible=true
                else o.tracer.Visible=false end
                updHL(p, Config.esp.chams)
            else hide() end
        end
    end
end

-- ================= AIMBOT (ON/OFF, само наводится) =================
local fovC = mkD("Circle",{Thickness=1,NumSides=60,Visible=false})
local aimStart, target = 0, nil
local function getTarget()
    local wc=Config.aim.weapons[curWeapon()]; local fov=wc.fov or Config.aim.fov
    local best,bd=nil,math.huge; local ctr=Camera.ViewportSize/2
    for _,p in pairs(Players:GetPlayers()) do
        if p~=LP and alive(p) then
            local pt=part(p,wc.hitPart or "Head")
            if pt then
                local sp,on=Camera:WorldToViewportPoint(pt.Position)
                if on then
                    local d=(Vector2.new(sp.X,sp.Y)-ctr).Magnitude
                    if d<=fov and d<bd then best,bd=p,d end
                end
            end
        end
    end
    return best
end
local function aimCF(p)
    local wc=Config.aim.weapons[curWeapon()]; local pt=part(p,wc.hitPart or "Head"); if not pt then return nil end
    local dir=pt.Position-Camera.CFrame.Position; if dir.Magnitude<1 then return nil end
    local u=dir.Unit; local yaw=math.atan2(-u.X,-u.Z); local pitch=math.asin(math.clamp(u.Y,-1,1))
    local jx=(math.random()-0.5)*Config.aim.jitter*0.008
    local jy=(math.random()-0.5)*Config.aim.jitter*0.008
    return CFrame.new(Camera.CFrame.Position)*CFrame.Angles(pitch+jy,yaw+jx,0)
end
local function aimTick(dt)
    if not Config.aim.enabled then target=nil; return end
    local t=getTarget(); if not t then target=nil; return end
    if target~=t then target=t; aimStart=tick(); return end
    if (tick()-aimStart)<Config.aim.reaction then return end
    local cf=aimCF(t); if cf then Camera.CFrame=Camera.CFrame:Lerp(cf,Config.aim.smooth) end
end

-- ================= VISUALS =================
local function applyHands(c)
    if not c or not Config.visuals.hands then return end
    for _,pt in pairs(c:GetDescendants()) do
        if pt:IsA("BasePart") and (pt.Name:find("Arm") or pt.Name:find("Hand")) then
            pcall(function() pt.LocalTransparencyModifier=Config.visuals.handsTransp; pt.Color=Config.visuals.handsColor end)
        end
    end
end
local function applyWeapon(c)
    if not c or not Config.visuals.weapon then return end
    for _,t in pairs(c:GetChildren()) do
        if t:IsA("Tool") then
            for _,d in pairs(t:GetDescendants()) do
                if d:IsA("BasePart") then
                    pcall(function() d.LocalTransparencyModifier=Config.visuals.weaponTransp; d.Color=Config.visuals.weaponColor end)
                end
            end
        end
    end
end
local function applyVisuals(c) if not c then return end applyHands(c); applyWeapon(c) end

-- ================= COSMETICS (real MeshId/TextureId) =================
local cosFolder
local function ensureCos()
    if cosFolder and cosFolder.Parent then return end
    cosFolder=Instance.new("Folder"); cosFolder.Name="ST_Cosmetic"
    pcall(function() cosFolder.Parent=Camera end)
end
local function clearCos()
    if cosFolder then
        for _,c in pairs(cosFolder:GetChildren()) do pcall(function() c:Destroy() end) end
    end
end
local function spawnCos(name, mesh, tex, size)
    local p=Instance.new("Part")
    p.Name=name; p.Anchored=true; p.CanCollide=false
    p.CanQuery=false; p.CanTouch=false; p.Massless=true
    p.Transparency=0; p.Color=Config.cosmetics.color
    p.Size=size or Vector3.new(1,1,1)
    p.Material=Enum.Material.SmoothPlastic
    local m=Instance.new("SpecialMesh")
    m.MeshType=Enum.MeshType.FileMesh
    m.MeshId=asset(mesh)
    if tex then m.TextureId=asset(tex) end
    m.Scale=Vector3.new(1,1,1)
    m.Parent=p
    p.Parent=cosFolder
    return p
end
local function updateCos(c)
    ensureCos()
    if not c then return end
    local hrp=c:FindFirstChild("HumanoidRootPart")
    local head=c:FindFirstChild("Head")
    if not hrp then return end

    if not Config.cosmetics.enabled or Config.cosmetics.kind=="none" then
        clearCos(); return
    end
    local kind=Config.cosmetics.kind
    local list=COS_PRESETS[kind]
    if not list then clearCos(); return end
    local idx=math.clamp(Config.cosmetics.presetIndex or 1,1,#list)
    local item=list[idx]
    if not item then clearCos(); return end

    -- keep only one active cosmetic part
    local existing=cosFolder:FindFirstChild("ActiveCos")
    if existing then existing:Destroy() end

    local p=spawnCos("ActiveCos", item.mesh, item.tex)
    if kind=="wings" then
        p.CFrame=hrp.CFrame*CFrame.new(0,0.4,0.8)
        p.Size=Vector3.new(1,1,1)
    elseif kind=="halo" then
        p.CFrame=head.CFrame*CFrame.new(0,1.0,0)
        p.Size=Vector3.new(1,1,1)
    elseif kind=="hat" then
        p.CFrame=head.CFrame*CFrame.new(0,0.7,0)
        p.Size=Vector3.new(1,1,1)
    elseif kind=="pet" then
        local t=tick()*2
        p.CFrame=CFrame.new(hrp.Position+Vector3.new(math.cos(t)*1.2,-1.0,math.sin(t)*1.2))
        p.Size=Vector3.new(1,1,1)
    elseif kind=="head" then
        p.CFrame=head.CFrame
        p.Size=Vector3.new(1,1,1)
    end
    p.Color=Config.cosmetics.color
    p.Transparency=Config.cosmetics.transp
end

-- ================= CLOSE / KILL =================
local UNLOADED = false
local function closeCheat()
    UNLOADED = true
    Config.aim.enabled=false; Config.esp.enabled=false; Config.crosshair.enabled=false
    Config.cosmetics.enabled=false; Config.visuals.hands=false; Config.visuals.weapon=false
    for p,o in pairs(esp) do
        for _,v in pairs(o) do if v and v.Visible~=nil then pcall(function() v.Visible=false end) end end
        updHL(p,false)
    end
    if fovC then fovC.Visible=false end
    for _,l in ipairs(chLines) do if l then l.Visible=false end end
    clearCos()
    for _,n in ipairs({"ST_RivalsAIO","ST_Welcome","ST_CloseDialog","ST_Palette"}) do
        for _,c in ipairs({CoreGui,PlayerGui}) do
            local g=c and c:FindFirstChild(n); if g then pcall(function() g:Destroy() end) end
        end
    end
    if _G.ST_CLEANUP then pcall(_G.ST_CLEANUP) end
end

-- ================= PASTEL PALETTE =================
local PASTEL = {
    { "Нежно-белый",        Color3.fromRGB(245,247,250) },
    { "Мягкий лед",         Color3.fromRGB(225,240,248) },
    { "Светлый бирюзовый",  Color3.fromRGB(180,238,242) },
    { "Мятный",             Color3.fromRGB(196,245,225) },
    { "Лавандовый",         Color3.fromRGB(220,205,250) },
    { "Персиковый",         Color3.fromRGB(255,220,200) },
    { "Розовый жемчуг",     Color3.fromRGB(250,210,230) },
    { "Нежно-голубой",      Color3.fromRGB(190,220,255) },
    { "Кремовый",           Color3.fromRGB(250,240,215) },
    { "Светлый серый",      Color3.fromRGB(210,215,225) },
    { "Тёмный графит",      Color3.fromRGB(65,70,85) },
    { "Глубокий синий",     Color3.fromRGB(40,55,95) },
}

local function openPalette(current, onPick)
    local old=CoreGui:FindFirstChild("ST_Palette") or PlayerGui:FindFirstChild("ST_Palette")
    if old then old:Destroy() end
    local gui=Instance.new("ScreenGui"); gui.Name="ST_Palette"; gui.ResetOnSpawn=false; parentGui(gui)
    local f=Instance.new("Frame"); f.Size=UDim2.new(0,250,0,290); f.Position=UDim2.new(0.5,-125,0.5,-145)
    f.BackgroundColor3=ST.panel; f.BorderSizePixel=0; f.Active=true; f.Draggable=true; f.Parent=gui
    local line=Instance.new("Frame"); line.Size=UDim2.new(1,0,0,2); line.BackgroundColor3=ST.accent; line.BorderSizePixel=0; line.Parent=f
    local title=Instance.new("TextLabel"); title.Size=UDim2.new(1,-16,0,26); title.Position=UDim2.new(0,8,0,6)
    title.BackgroundTransparency=1; title.Text="Выбери цвет"; title.TextColor3=ST.text; title.Font=Enum.Font.GothamBold; title.TextSize=13; title.Parent=f

    for i,item in ipairs(PASTEL) do
        local btn=Instance.new("TextButton")
        local col=(i-1)%3; local row=math.floor((i-1)/3)
        btn.Size=UDim2.new(0,62,0,62); btn.Position=UDim2.new(0,16+col*74,0,40+row*72)
        btn.BackgroundColor3=item[2]; btn.BorderSizePixel=0; btn.Text=""; btn.Parent=f
        local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(1,0); corner.Parent=btn
        btn.MouseButton1Click:Connect(function()
            onPick(item[2]); pcall(function() gui:Destroy() end)
        end)
    end
end

-- ================= UI =================
local UI_VISIBLE = true
local function buildUI()
    local gui=Instance.new("ScreenGui"); gui.Name="ST_RivalsAIO"; gui.ResetOnSpawn=false; parentGui(gui)
    local root=Instance.new("Frame")
    root.Size=UDim2.new(0,680,0,440); root.Position=UDim2.new(0.5,-340,0.5,-220)
    root.BackgroundColor3=ST.bg; root.BorderSizePixel=0; root.Active=true; root.Draggable=true; root.Parent=gui

    local top=Instance.new("Frame"); top.Size=UDim2.new(1,0,0,2); top.BackgroundColor3=ST.accent; top.BorderSizePixel=0; top.Parent=root
    local header=Instance.new("Frame"); header.Size=UDim2.new(1,0,0,42); header.BackgroundColor3=ST.panel; header.BorderSizePixel=0; header.Parent=root
    local title=Instance.new("TextLabel"); title.Size=UDim2.new(1,-70,1,0); title.Position=UDim2.new(0,14,0,0)
    title.BackgroundTransparency=1; title.Text="ST"; title.TextColor3=ST.text; title.Font=Enum.Font.GothamBlack; title.TextSize=18; title.TextXAlignment=Enum.TextXAlignment.Left; title.Parent=header

    local closeBtn=Instance.new("TextButton"); closeBtn.Size=UDim2.new(0,32,0,28); closeBtn.Position=UDim2.new(1,-42,0,7)
    closeBtn.BackgroundColor3=ST.panel2; closeBtn.Text="✕"; closeBtn.TextColor3=ST.text; closeBtn.Font=Enum.Font.GothamBold; closeBtn.TextSize=13; closeBtn.Parent=header

    -- side tabs
    local side=Instance.new("Frame"); side.Size=UDim2.new(0,120,1,-42); side.Position=UDim2.new(0,0,0,42); side.BackgroundColor3=ST.panel; side.BorderSizePixel=0; side.Parent=root
    local pages={}; local tabNames={"Aimbot","ESP","Crosshair","Cosmetics","Colors"}
    local content=Instance.new("Frame"); content.Size=UDim2.new(1,-120,1,-42); content.Position=UDim2.new(0,120,0,42)
    content.BackgroundColor3=ST.bg; content.BorderSizePixel=0; content.Parent=root

    local function makePage(name)
        local pg=Instance.new("ScrollingFrame"); pg.Size=UDim2.new(1,0,1,0); pg.BackgroundTransparency=1; pg.BorderSizePixel=0
        pg.ScrollBarThickness=3; pg.CanvasSize=UDim2.new(0,0,0,800); pg.Visible=false; pg.Parent=content; pages[name]=pg; return pg
    end
    for i,name in ipairs(tabNames) do
        local b=Instance.new("TextButton"); b.Size=UDim2.new(1,-10,0,32); b.Position=UDim2.new(0,5,0,6+(i-1)*36)
        b.BackgroundColor3=ST.panel2; b.Text=name; b.TextColor3=ST.text; b.Font=Enum.Font.Gotham; b.TextSize=12; b.Parent=side
        local pg=makePage(name)
        b.MouseButton1Click:Connect(function()
            for k,p in pairs(pages) do p.Visible=(k==name) end
        end)
    end
    pages["Aimbot"].Visible=true

    local function addCheck(pg,y,label,get,set)
        local b=Instance.new("TextButton"); b.Size=UDim2.new(0,320,0,26); b.Position=UDim2.new(0,14,0,y)
        b.BackgroundColor3=ST.panel2; b.TextColor3=ST.text; b.Font=Enum.Font.Gotham; b.TextSize=12
        b.Text="  "..(get() and "[ON] " or "[OFF] ")..label; b.TextXAlignment=Enum.TextXAlignment.Left; b.Parent=pg
        b.MouseButton1Click:Connect(function() set(not get()); b.Text="  "..(get() and "[ON] " or "[OFF] ")..label end)
    end
    local function addSlider(pg,y,label,min,max,get,set)
        local holder=Instance.new("Frame"); holder.Size=UDim2.new(0,320,0,40); holder.Position=UDim2.new(0,14,0,y)
        holder.BackgroundColor3=ST.panel2; holder.BorderSizePixel=0; holder.Parent=pg
        local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(0.7,0,0,16); lbl.BackgroundTransparency=1
        lbl.Text=label; lbl.TextColor3=ST.dim; lbl.Font=Enum.Font.Gotham; lbl.TextSize=12; lbl.Parent=holder
        local val=Instance.new("TextLabel"); val.Size=UDim2.new(0.3,0,0,16); val.Position=UDim2.new(0.7,0,0,0); val.BackgroundTransparency=1
        val.Text=tostring(get()); val.TextColor3=ST.accent; val.Font=Enum.Font.Gotham; val.TextSize=12; val.Parent=holder
        local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,-8,0,4); bar.Position=UDim2.new(0,4,0,28); bar.BackgroundColor3=Color3.fromRGB(40,40,52); bar.Parent=holder
        local fill=Instance.new("Frame"); fill.Size=UDim2.new((get()-min)/(max-min),0,1,0); fill.BackgroundColor3=ST.accent; fill.Parent=bar
        local function upd(x)
            local rel=math.clamp((x-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)
            local v=min+(max-min)*rel; set(v); val.Text=tostring(math.floor(v*100)/100)
            fill.Size=UDim2.new(rel,0,1,0)
        end
        bar.InputBegan:Connect(function(inp)
            if inp.UserInputType==Enum.UserInputType.MouseButton1 or inp.UserInputType==Enum.UserInputType.Touch then
                upd(inp.Position.X)
                local c1,c2
                c1=UIS.InputChanged:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch then upd(i.Position.X) end end)
                c2=UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then if c1 then c1:Disconnect() end; if c2 then c2:Disconnect() end end end)
            end
        end)
    end
    local function addColorBtn(pg,y,label,get,set)
        local b=Instance.new("TextButton"); b.Size=UDim2.new(0,320,0,26); b.Position=UDim2.new(0,14,0,y)
        b.BackgroundColor3=get(); b.Text=label; b.TextColor3=Color3.new(1,1,1); b.Font=Enum.Font.Gotham; b.TextSize=12; b.Parent=pg
        b.MouseButton1Click:Connect(function()
            openPalette(get(), function(c) set(c); b.BackgroundColor3=c end)
        end)
    end

    -- Aimbot
    local aY=12
    addCheck(pages["Aimbot"],aY,"Aimbot (ON/OFF)",function() return Config.aim.enabled end,function(v) Config.aim.enabled=v end); aY=aY+32
    addSlider(pages["Aimbot"],aY,"FOV",40,200,function() return Config.aim.fov end,function(v) Config.aim.fov=v end); aY=aY+44
    addSlider(pages["Aimbot"],aY,"Smooth",0.1,1,function() return Config.aim.smooth end,function(v) Config.aim.smooth=v end); aY=aY+44
    addSlider(pages["Aimbot"],aY,"Reaction",0.05,0.5,function() return Config.aim.reaction end,function(v) Config.aim.reaction=v end); aY=aY+44

    -- ESP
    local eY=12
    addCheck(pages["ESP"],eY,"ESP",function() return Config.esp.enabled end,function(v) Config.esp.enabled=v end); eY=eY+32
    addCheck(pages["ESP"],eY,"Name",function() return Config.esp.name end,function(v) Config.esp.name=v end); eY=eY+32
    addCheck(pages["ESP"],eY,"Distance",function() return Config.esp.dist end,function(v) Config.esp.dist=v end); eY=eY+32
    addCheck(pages["ESP"],eY,"HP (bottom)",function() return Config.esp.hpBottom end,function(v) Config.esp.hpBottom=v end); eY=eY+32
    addCheck(pages["ESP"],eY,"Chams",function() return Config.esp.chams end,function(v) Config.esp.chams=v end); eY=eY+32
    addCheck(pages["ESP"],eY,"Tracers",function() return Config.esp.tracers end,function(v) Config.esp.tracers=v end); eY=eY+32

    -- Crosshair
    local chY=12
    addCheck(pages["Crosshair"],chY,"Crosshair",function() return Config.crosshair.enabled end,function(v) Config.crosshair.enabled=v end); chY=chY+32
    addCheck(pages["Crosshair"],chY,"Spin",function() return Config.crosshair.spin end,function(v) Config.crosshair.spin=v end); chY=chY+32
    addCheck(pages["Crosshair"],chY,"RGB",function() return Config.crosshair.rgb end,function(v) Config.crosshair.rgb=v end); chY=chY+32
    addSlider(pages["Crosshair"],chY,"Spin speed",0.5,6,function() return Config.crosshair.spinSpeed end,function(v) Config.crosshair.spinSpeed=v end); chY=chY+44
    addSlider(pages["Crosshair"],chY,"Size",4,24,function() return Config.crosshair.size end,function(v) Config.crosshair.size=v end); chY=chY+44
    addSlider(pages["Crosshair"],chY,"Thickness",1,4,function() return Config.crosshair.thickness end,function(v) Config.crosshair.thickness=v end); chY=chY+44
    addColorBtn(pages["Crosshair"],chY,"Crosshair color",function() return Config.crosshair.color end,function(c) Config.crosshair.color=c end)

    -- Cosmetics
    local cY=12
    addCheck(pages["Cosmetics"],cY,"Cosmetics",function() return Config.cosmetics.enabled end,function(v) Config.cosmetics.enabled=v end); cY=cY+32
    local kinds={"wings","halo","hat","pet","head","none"}
    for _,k in ipairs(kinds) do
        local b=Instance.new("TextButton"); b.Size=UDim2.new(0,150,0,26); b.Position=UDim2.new(0,14,0,cY)
        b.BackgroundColor3=(Config.cosmetics.kind==k) and ST.accent or ST.panel2; b.Text=k:upper(); b.TextColor3=Color3.new(1,1,1)
        b.Font=Enum.Font.Gotham; b.TextSize=11; b.Parent=pages["Cosmetics"]
        b.MouseButton1Click:Connect(function()
            Config.cosmetics.kind=k
            for _,ch in ipairs(pages["Cosmetics"]:GetChildren()) do
                if ch:IsA("TextButton") and ch:GetAttribute("kindbtn") then ch.BackgroundColor3=ST.panel2 end
            end
            b.BackgroundColor3=ST.accent
        end)
        b:SetAttribute("kindbtn",true)
        cY=cY+30
    end
    addSlider(pages["Cosmetics"],cY,"Preset index",1,5,function() return Config.cosmetics.presetIndex end,function(v) Config.cosmetics.presetIndex=math.floor(v) end); cY=cY+44
    addSlider(pages["Cosmetics"],cY,"Transparency",0,1,function() return Config.cosmetics.transp end,function(v) Config.cosmetics.transp=v end); cY=cY+44
    addColorBtn(pages["Cosmetics"],cY,"Cosmetic color",function() return Config.cosmetics.color end,function(c) Config.cosmetics.color=c end)

    -- Colors
    local colY=12
    addColorBtn(pages["Colors"],colY,"ESP Color",function() return Config.esp.color end,function(c) Config.esp.color=c end); colY=colY+32
    addColorBtn(pages["Colors"],colY,"Chams Color",function() return Config.esp.chamsColor end,function(c) Config.esp.chamsColor=c end); colY=colY+32
    addColorBtn(pages["Colors"],colY,"Hands Color",function() return Config.visuals.handsColor end,function(c) Config.visuals.handsColor=c end); colY=colY+32
    addColorBtn(pages["Colors"],colY,"Weapon Color",function() return Config.visuals.weaponColor end,function(c) Config.visuals.weaponColor=c end)

    -- close dialog
    closeBtn.MouseButton1Click:Connect(function()
        local old=CoreGui:FindFirstChild("ST_CloseDialog") or PlayerGui:FindFirstChild("ST_CloseDialog")
        if old then old:Destroy() end
        local dgui=Instance.new("ScreenGui"); dgui.Name="ST_CloseDialog"; dgui.ResetOnSpawn=false; parentGui(dgui)
        local df=Instance.new("Frame"); df.Size=UDim2.new(0,300,0,140); df.Position=UDim2.new(0.5,-150,0.5,-70)
        df.BackgroundColor3=ST.panel; df.BorderSizePixel=0; df.Active=true; df.Draggable=true; df.Parent=dgui
        local dl=Instance.new("Frame"); dl.Size=UDim2.new(1,0,0,2); dl.BackgroundColor3=ST.accent; dl.BorderSizePixel=0; dl.Parent=df
        local dt=Instance.new("TextLabel"); dt.Size=UDim2.new(1,-20,0,28); dt.Position=UDim2.new(0,10,0,12)
        dt.BackgroundTransparency=1; dt.Text="Закрыть меню?"; dt.TextColor3=ST.text; dt.Font=Enum.Font.GothamBold; dt.TextSize=14; dt.Parent=df
        local bh=Instance.new("TextButton"); bh.Size=UDim2.new(0,130,0,34); bh.Position=UDim2.new(0,14,0,60)
        bh.BackgroundColor3=ST.panel2; bh.Text="Скрыть (на клавишу)"; bh.TextColor3=ST.text; bh.Font=Enum.Font.Gotham; bh.TextSize=11; bh.Parent=df
        local bc=Instance.new("TextButton"); bc.Size=UDim2.new(0,130,0,34); bc.Position=UDim2.new(0,156,0,60)
        bc.BackgroundColor3=Color3.fromRGB(80,25,35); bc.Text="Закрыть полностью"; bc.TextColor3=Color3.new(1,1,1); bc.Font=Enum.Font.GothamBold; bc.TextSize=11; bc.Parent=df
        bh.MouseButton1Click:Connect(function()
            UI_VISIBLE=false
            local g=CoreGui:FindFirstChild("ST_RivalsAIO") or PlayerGui:FindFirstChild("ST_RivalsAIO")
            if g then g.Enabled=false end
            pcall(function() dgui:Destroy() end)
        end)
        bc.MouseButton1Click:Connect(function()
            pcall(function() dgui:Destroy() end)
            closeCheat()
        end)
    end)

    gui.Enabled=UI_VISIBLE
    return gui
end

-- ================= INIT =================
for _,p in pairs(Players:GetPlayers()) do if p~=LP then mkESP(p) end end
Players.PlayerAdded:Connect(function(p) if p~=LP then mkESP(p) end end)
Players.PlayerRemoving:Connect(function(p) rmESP(p); local hl=hlMap[p]; if hl then pcall(function() hl:Destroy() end); hlMap[p]=nil end end)
LP.CharacterAdded:Connect(function(c) task.wait(0.5); applyVisuals(c); updateCos(c) end)
if LP.Character then applyVisuals(LP.Character); updateCos(LP.Character) end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() Camera=Workspace.CurrentCamera end)

UIS.InputBegan:Connect(function(inp, gp)
    if gp then return end
    if inp.UserInputType ~= Enum.UserInputType.Keyboard then return end
    if inp.KeyCode == Config.menuKey then
        local g=CoreGui:FindFirstChild("ST_RivalsAIO") or PlayerGui:FindFirstChild("ST_RivalsAIO")
        if g then UI_VISIBLE = not UI_VISIBLE; g.Enabled = UI_VISIBLE else pcall(buildUI) end
    end
end)

-- ================= WATCHDOG =================
if _G.ST_RIVALS_RUNNING then pcall(function() if _G.ST_CLEANUP then _G.ST_CLEANUP() end end) end
_G.ST_RIVALS_RUNNING = true
local cleanFns = {}
local function reg(fn) table.insert(cleanFns, fn) end
_G.ST_CLEANUP = function() for _,fn in ipairs(cleanFns) do pcall(fn) end; cleanFns={}; _G.ST_RIVALS_RUNNING=false end

local cConn = LP.CharacterAdded:Connect(function() task.wait(0.5); applyVisuals(LP.Character); updateCos(LP.Character) end)
reg(function() cConn:Disconnect() end)

local wd = task.spawn(function()
    while _G.ST_RIVALS_RUNNING do
        task.wait(2)
        pcall(function()
            if LP.Character then applyVisuals(LP.Character); updateCos(LP.Character) end
        end)
    end
end)
reg(function() pcall(function() task.cancel(wd) end) end)

showWelcome(function()
    local g = buildUI()
    if g then g.Enabled = UI_VISIBLE end
end)

-- ================= MAIN LOOP =================
RunService.RenderStepped:Connect(function(dt)
    if UNLOADED then return end
    updateCrosshair()
    updateESP(dt)
    local char=LP.Character
    if char then applyVisuals(char); updateCos(char) end
    if fovC then
        if Config.aim.enabled then
            fovC.Position=Camera.ViewportSize/2; fovC.Radius=Config.aim.fov
            fovC.Color=Config.esp.color; fovC.Visible=true
        else fovC.Visible=false end
    end
    if Config.aim.enabled then aimTick(dt) end
end)
