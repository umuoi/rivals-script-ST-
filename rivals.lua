--[[
    ST — Rivals AIO (FINAL: hard aimbot + working weather + follow cosmetics + single GUI)
    All OFF by default. Menu: RightShift.
]]

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local Workspace    = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local HttpService  = game:GetService("HttpService")

local LP = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local HAS_DRAWING = (typeof(Drawing) == "table" and Drawing.new ~= nil)
local HAS_HL      = pcall(function() return Instance.new("Highlight") end)
local HAS_FS      = (isfile ~= nil and writefile ~= nil and readfile ~= nil)
local HAS_PE      = pcall(function() return Instance.new("ParticleEmitter") end)

local PlayerGui = LP:WaitForChild("PlayerGui")
local CoreGui = PlayerGui
pcall(function()
    local cg = game:GetService("CoreGui")
    if cg then CoreGui = cg end
end)

-- убрать старые окна
for _, c in ipairs({CoreGui, PlayerGui}) do
    if c then
        for _, n in ipairs({"ST_RivalsAIO","ST_Welcome","ST_Cosmetic","ST_HL","ST_CloseDialog","ST_Palette","ST_Weather"}) do
            local o = c:FindFirstChild(n); if o then pcall(function() o:Destroy() end) end
        end
    end
end
if _G.ST_CLEANUP then pcall(_G.ST_CLEANUP) end

local function parentGui(g)
    local ok = pcall(function() g.Parent = PlayerGui end)
    if not ok then pcall(function() g.Parent = CoreGui end) end
end
local function asset(id) if not id then return "" end return "rbxassetid://" .. tostring(id) end
local function round(obj, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = obj
end
local function stroke(obj, col, th, tr)
    local s = Instance.new("UIStroke"); s.Color = col or Color3.fromRGB(60,60,80)
    s.Thickness = th or 1; s.Transparency = tr or 0.5; s.Parent = obj
end

-- ================= COSMETIC PRESETS =================
local COS_PRESETS = {
    wings = {
        { name = "Tix Wings", mesh = 382868293, tex = 382868351 },
        { name = "Robo Wings", mesh = 134668998982711, tex = 93601620048056 },
        { name = "Halloween Pumpkin", mesh = 11325826981, tex = 11325832466 },
        { name = "Wingssc", mesh = 139638260314263, tex = nil },
    },
    halo = { { name = "Green Halo", mesh = 6462228984, tex = 6462229062 } },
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

-- ================= CONFIG =================
local Config = {
    aim = {
        enabled=false, fov=160, reaction=0, targetPart="Head",
        throughWalls=false, lockCamera=true, smooth=1.0
    },
    esp = { enabled=false, box=true, color=Color3.fromRGB(180,238,242), name=true, dist=true, hpBottom=true,
            chams=false, chamsColor=Color3.fromRGB(220,205,250), chamsFill=0.55, chamsOutline=0.1, tracers=true },
    visuals = { hands=false, handsColor=Color3.fromRGB(190,220,255), handsTransp=0.5,
                weapon=false, weaponColor=Color3.fromRGB(255,220,200), weaponTransp=0.3 },
    crosshair = { enabled=false, spin=false, rgb=false, color=Color3.fromRGB(245,247,250),
                  size=10, thickness=2, spinSpeed=2.0, gap=4 },
    cosmetics = { enabled=false, kind="none", indexByKind={wings=1,halo=1,hat=1,pet=1,head=1},
                  color=Color3.fromRGB(180,238,242), transp=0.15 },
    weather = { enabled=false, kind="snow", intensity=1 },
    binds = { aimbot=Enum.KeyCode.None, esp=Enum.KeyCode.None },
    menuKey = Enum.KeyCode.RightShift,
}

-- ================= PERSIST =================
local CFG_PATH = "st_rivals_cfg.json"
local function serialize(v)
    local t = typeof(v)
    if t == "Color3" then return { __t="Color3", r=v.R, g=v.G, b=v.B }
    elseif t == "EnumItem" then return { __t="Enum", e=tostring(v.EnumType), n=v.Name }
    elseif t == "Vector2" then return { __t="Vec2", x=v.X, y=v.Y }
    elseif t == "table" then local o={}; for k,val in pairs(v) do o[k]=serialize(val) end; return o end
    return v
end
local function deserialize(v)
    if type(v)=="table" then
        if v.__t=="Color3" then return Color3.new(v.r,v.g,v.b) end
        if v.__t=="Enum" then
            local ok,e=pcall(function() return Enum[v.e] end)
            if ok and e and e[v.n] then return e[v.n] end
            return Enum.KeyCode.None
        end
        if v.__t=="Vec2" then return Vector2.new(v.x,v.y) end
        local o={}; for k,val in pairs(v) do o[k]=deserialize(val) end; return o
    end
    return v
end
local function saveConfig()
    local data=serialize(Config)
    if HAS_FS then pcall(function() writefile(CFG_PATH, HttpService:JSONEncode(data)) end)
    else _G.ST_CFG=data end
end
local function loadConfig()
    local raw
    if HAS_FS and isfile(CFG_PATH) then pcall(function() raw=HttpService:JSONDecode(readfile(CFG_PATH)) end)
    else raw=_G.ST_CFG end
    if not raw then return end
    pcall(function()
        local d=deserialize(raw)
        for sec,val in pairs(d) do
            if Config[sec] and type(Config[sec])=="table" and type(val)=="table" then
                for k,v in pairs(val) do
                    if Config[sec][k] ~= nil then
                        if type(Config[sec][k])=="table" and type(v)=="table" then
                            for k2,v2 in pairs(v) do if Config[sec][k][k2] ~= nil then Config[sec][k][k2]=v2 end end
                        else Config[sec][k]=v end
                    end
                end
            end
        end
    end)
end
loadConfig()

-- ================= STYLE =================
local ST = {
    bg=Color3.fromRGB(10,10,14), panel=Color3.fromRGB(16,16,22), panel2=Color3.fromRGB(22,22,30),
    panel3=Color3.fromRGB(28,28,38), border=Color3.fromRGB(36,36,48),
    accent=Color3.fromRGB(160,130,250), accent2=Color3.fromRGB(180,238,242),
    text=Color3.fromRGB(235,235,245), dim=Color3.fromRGB(150,150,165),
    on=Color3.fromRGB(120,230,160), off=Color3.fromRGB(55,55,68),
}

-- ================= UTILS =================
local function alive(p)
    local c=p.Character; if not c then return false end
    local h=c:FindFirstChildOfClass("Humanoid"); return h and h.Health>0
end
local function w2s(pos)
    local sp,on=Camera:WorldToViewportPoint(pos); return on and Vector2.new(sp.X,sp.Y) or nil
end
local function hsv(speed) return Color3.fromHSV((tick()*(speed or 0.2))%1, 0.85, 1) end

local TARGET_PARTS = {"Head","Torso","Left Arm","Right Arm","Left Leg","Right Leg"}
local function getBodyPart(p, name)
    local c=p.Character; if not c then return nil end
    if name=="Head" then return c:FindFirstChild("Head") end
    if name=="Torso" then return c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso") or c:FindFirstChild("HumanoidRootPart") end
    if name=="Left Arm" then return c:FindFirstChild("LeftUpperArm") or c:FindFirstChild("Left Arm") end
    if name=="Right Arm" then return c:FindFirstChild("RightUpperArm") or c:FindFirstChild("Right Arm") end
    if name=="Left Leg" then return c:FindFirstChild("LeftUpperLeg") or c:FindFirstChild("Left Leg") end
    if name=="Right Leg" then return c:FindFirstChild("RightUpperLeg") or c:FindFirstChild("Right Leg") end
    return c:FindFirstChild("Head")
end

local function mkD(t, props)
    if not HAS_DRAWING then return nil end
    local ok,o=pcall(function() return Drawing.new(t) end)
    if not ok or not o then return nil end
    if props then for k,v in pairs(props) do pcall(function() o[k]=v end) end end
    return o
end
local function rmD(o) if o and type(o)=="userdata" and o.Remove then pcall(function() o:Remove() end) end end

-- ================= LOCAL VISUALS =================
local function applyHands(c)
    if not c or not Config.visuals or not Config.visuals.hands then return end
    for _,pt in pairs(c:GetDescendants()) do
        if pt:IsA("BasePart") and (pt.Name:find("Arm") or pt.Name:find("Hand")) then
            pcall(function() pt.LocalTransparencyModifier=Config.visuals.handsTransp; pt.Color=Config.visuals.handsColor end)
        end
    end
end
local function applyWeapon(c)
    if not c or not Config.visuals or not Config.visuals.weapon then return end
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

-- ================= WELCOME FRAME (внутри единого GUI) =================
local function buildWelcomeFrame(parentGuiObj, done)
    local f=Instance.new("Frame")
    f.Name="WelcomeFrame"
    f.Size=UDim2.new(0,380,0,190); f.Position=UDim2.new(0.5,-190,0.5,-95)
    f.BackgroundColor3=ST.bg; f.BorderSizePixel=0; f.Parent=parentGuiObj
    round(f,16); stroke(f, ST.accent, 1, 0.35)

    for i=1,22 do
        local sf=Instance.new("TextLabel"); sf.Size=UDim2.new(0,12,0,12); sf.BackgroundTransparency=1
        sf.Text="❄"; sf.TextColor3=Color3.fromRGB(225,240,248); sf.TextScaled=true; sf.TextTransparency=0.2
        sf.Position=UDim2.new(math.random(),-0.02,math.random()*0.8,0); sf.Parent=f
        task.spawn(function()
            while sf.Parent do
                task.wait(0.05)
                local p=sf.Position
                sf.Position=UDim2.new(p.X.Scale,p.X.Offset,p.Y.Scale+0.004,p.Y.Offset)
                if sf.Position.Y.Scale>1 then sf.Position=UDim2.new(math.random(),-0.02,-0.05,0) end
            end
        end)
    end

    local smile=Instance.new("TextLabel"); smile.Size=UDim2.new(0,60,0,60); smile.Position=UDim2.new(0.5,-30,0,16)
    smile.BackgroundTransparency=1; smile.Text="😊"; smile.TextScaled=true; smile.Parent=f
    local cap=Instance.new("TextLabel"); cap.Size=UDim2.new(0,26,0,26); cap.Position=UDim2.new(0.5,2,0,8)
    cap.BackgroundTransparency=1; cap.Text="🎅"; cap.TextScaled=true; cap.Parent=f

    local hi=Instance.new("TextLabel"); hi.Size=UDim2.new(1,-20,0,24); hi.Position=UDim2.new(0,10,0,84)
    hi.BackgroundTransparency=1; hi.Text="Привет, "..LP.DisplayName.."!"; hi.TextColor3=ST.text
    hi.Font=Enum.Font.GothamBold; hi.TextSize=15; hi.Parent=f
    local sb=Instance.new("TextLabel"); sb.Size=UDim2.new(1,-20,0,18); sb.Position=UDim2.new(0,10,0,110)
    sb.BackgroundTransparency=1; sb.Text="Зимняя загрузка..."; sb.TextColor3=ST.dim
    sb.Font=Enum.Font.Gotham; sb.TextSize=12; sb.Parent=f

    local bg=Instance.new("Frame"); bg.Size=UDim2.new(1,-40,0,4); bg.Position=UDim2.new(0,20,0,140)
    bg.BackgroundColor3=ST.panel2; bg.BorderSizePixel=0; bg.Parent=f
    local bar=Instance.new("Frame"); bar.Size=UDim2.new(0,0,1,0); bar.BackgroundColor3=ST.accent; bar.BorderSizePixel=0; bar.Parent=bg

    TweenService:Create(bar,TweenInfo.new(1.5,Enum.EasingStyle.Quad),{Size=UDim2.new(1,0,1,0)}):Play()
    task.delay(1.7, function()
        TweenService:Create(f,TweenInfo.new(0.35),{BackgroundTransparency=1}):Play()
        task.wait(0.35)
        pcall(function() f:Destroy() end)
        if done then done() end
    end)
end

-- ================= CROSSHAIR =================
local chLines={}
local function ensureCrosshair()
    if not HAS_DRAWING then return end
    if #chLines==0 then for i=1,4 do chLines[i]=mkD("Line",{Thickness=2,Visible=false}) end end
end
local function updateCrosshair()
    if not Config.crosshair.enabled then
        for _,l in ipairs(chLines) do if l then l.Visible=false end end; return
    end
    ensureCrosshair()
    local vs=Camera.ViewportSize; local cx,cy=vs.X/2,vs.Y/2
    local col=Config.crosshair.rgb and hsv(0.15) or Config.crosshair.color
    local ang=Config.crosshair.spin and (tick()*Config.crosshair.spinSpeed) or 0
    local g=Config.crosshair.gap; local s=Config.crosshair.size
    local dirs={{1,0},{0,1},{-1,0},{0,-1}}
    for i,d in ipairs(dirs) do
        local l=chLines[i]; if l then
            local dx,dy=d[1],d[2]
            if ang~=0 then local c,si=math.cos(ang),math.sin(ang); dx,dy=dx*c-dy*si,dx*si+dy*c end
            l.From=Vector2.new(cx+dx*g,cy+dy*g); l.To=Vector2.new(cx+dx*(g+s),cy+dy*(g+s))
            l.Color=col; l.Thickness=Config.crosshair.thickness; l.Visible=true
        end
    end
end

-- ================= ESP =================
local esp, hlMap = {}, {}
local function mkESP(p)
    if not HAS_DRAWING then return end
    esp[p]={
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
local function updHL(p,on)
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
        if show then h=getBodyPart(p,"Head"); hrp=p.Character:FindFirstChild("HumanoidRootPart"); if not h or not hrp then show=false end end
        local function hide()
            for _,v in pairs(o) do if v and v.Visible~=nil then pcall(function() v.Visible=false end) end end
            updHL(p,false)
        end
        if not show then hide() else
            local hs=w2s(h.Position+Vector3.new(0,0.5,0)); local fs=w2s(hrp.Position-Vector3.new(0,3,0))
            if hs and fs then
                local hgt=math.abs(fs.Y-hs.Y); local w=hgt*0.45; local col=Config.esp.color
                o.box.Position=Vector2.new(hs.X-w/2,hs.Y); o.box.Size=Vector2.new(w,hgt)
                o.box.Color=col; o.box.Visible=Config.esp.box
                o.name.Text=p.DisplayName; o.name.Position=Vector2.new(hs.X,hs.Y-16); o.name.Visible=Config.esp.name
                local lph=LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
                local dm=lph and math.floor((lph.Position-hrp.Position).Magnitude) or 0
                o.dist.Text=dm.."m"; o.dist.Position=Vector2.new(hs.X,fs.Y+6); o.dist.Visible=Config.esp.dist
                local hum=p.Character:FindFirstChildOfClass("Humanoid")
                if hum and Config.esp.hpBottom then
                    local f=math.clamp(hum.Health/hum.MaxHealth,0,1); local y=fs.Y+20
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

-- ================= AIMBOT (hard-lock) =================
local fovC=mkD("Circle",{Thickness=1,NumSides=60,Visible=false})
local aimTarget, aimLockPart, aimStart = nil, nil, 0

local function isVisible(fromPos, toPos, targetPlayer)
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Exclude
    local ex={}
    if LP.Character then table.insert(ex, LP.Character) end
    if targetPlayer and targetPlayer.Character then table.insert(ex, targetPlayer.Character) end
    params.FilterDescendantsInstances=ex
    local res=Workspace:Raycast(fromPos, toPos-fromPos, params)
    if not res then return true end
    if targetPlayer and targetPlayer.Character and res.Instance and res.Instance:IsDescendantOf(targetPlayer.Character) then return true end
    return false
end

local function getTarget()
    local fov=Config.aim.fov; local ctr=Camera.ViewportSize/2; local best,bd=nil,math.huge
    for _,p in pairs(Players:GetPlayers()) do
        if p~=LP and alive(p) then
            local pt=getBodyPart(p, Config.aim.targetPart)
            if pt and pt.Parent then
                local sp,on=Camera:WorldToViewportPoint(pt.Position)
                if on then
                    local d=(Vector2.new(sp.X,sp.Y)-ctr).Magnitude
                    if d<=fov and d<bd then
                        if Config.aim.throughWalls or isVisible(Camera.CFrame.Position, pt.Position, p) then
                            best, bd = p, d
                        end
                    end
                end
            end
        end
    end
    return best
end

local function aimTick(dt)
    if not Config.aim.enabled then aimTarget=nil; aimLockPart=nil; return end

    local keep=false
    if aimTarget and alive(aimTarget) then
        local pt=getBodyPart(aimTarget, Config.aim.targetPart)
        if pt and pt.Parent then
            aimLockPart=pt
            local sp,on=Camera:WorldToViewportPoint(pt.Position)
            if on then
                local ctr=Camera.ViewportSize/2
                local d=(Vector2.new(sp.X,sp.Y)-ctr).Magnitude
                if d<=(Config.aim.fov*1.3) then
                    if Config.aim.throughWalls or isVisible(Camera.CFrame.Position, pt.Position, aimTarget) then
                        keep=true
                    end
                end
            end
        end
    end

    if not keep then
        local t=getTarget()
        if not t then aimTarget=nil; aimLockPart=nil; return end
        aimTarget=t; aimLockPart=getBodyPart(t, Config.aim.targetPart); aimStart=tick(); return
    end

    if (tick()-aimStart)<Config.aim.reaction then return end

    local pt=aimLockPart or getBodyPart(aimTarget, Config.aim.targetPart)
    if not pt then aimTarget=nil; aimLockPart=nil; return end
    aimLockPart=pt

    local camPos=Camera.CFrame.Position
    local targetPos=pt.Position

    local tool=LP.Character and LP.Character:FindFirstChildOfClass("Tool")
    if tool then
        local n=tool.Name:lower()
        if n:find("shotgun") or n:find("exogun") or n:find("flare") then
            targetPos=targetPos+Vector3.new(0,0.2,0)
        end
    end

    if (targetPos-camPos).Magnitude<0.5 then return end
    local cf=CFrame.lookAt(camPos, targetPos)

    if Config.aim.lockCamera then
        Camera.CFrame=cf
    else
        local alpha=math.clamp(Config.aim.smooth,0.05,1.0)
        Camera.CFrame=Camera.CFrame:Lerp(cf,alpha)
    end
end

-- ================= COSMETICS =================
local cosFolder, cosActive
local function ensureCos()
    if cosFolder and cosFolder.Parent then return end
    cosFolder=Instance.new("Folder"); cosFolder.Name="ST_Cosmetic"
    pcall(function() cosFolder.Parent=Camera end)
end
local function clearCos()
    if cosFolder then for _,c in pairs(cosFolder:GetChildren()) do pcall(function() c:Destroy() end) end end
    cosActive=nil
end
local function spawnCos(name,mesh,tex,size)
    local p=Instance.new("Part"); p.Name=name; p.Anchored=true; p.CanCollide=false
    p.CanQuery=false; p.CanTouch=false; p.Massless=true; p.Transparency=0
    p.Color=Config.cosmetics.color; p.Size=size or Vector3.new(1,1,1); p.Material=Enum.Material.SmoothPlastic
    local m=Instance.new("SpecialMesh"); m.MeshType=Enum.MeshType.FileMesh
    m.MeshId=asset(mesh); if tex then m.TextureId=asset(tex) end
    m.Scale=Vector3.new(1,1,1); m.Parent=p; p.Parent=cosFolder; return p
end
local function updateCos(c)
    ensureCos(); if not c then clearCos(); return end
    local hrp=c:FindFirstChild("HumanoidRootPart"); local head=c:FindFirstChild("Head")
    if not hrp then clearCos(); return end
    if not Config.cosmetics.enabled or Config.cosmetics.kind=="none" then clearCos(); return end
    local kind=Config.cosmetics.kind
    local list=COS_PRESETS[kind]; if not list then clearCos(); return end
    local idx=math.clamp(Config.cosmetics.indexByKind[kind] or 1,1,#list)
    local item=list[idx]; if not item then clearCos(); return end

    local wantKey=kind.."|"..tostring(item.mesh).."|"..tostring(item.tex).."|"..tostring(Config.cosmetics.color)
    if not cosActive or cosActive.key~=wantKey then
        clearCos()
        local p=spawnCos("ActiveCos", item.mesh, item.tex)
        cosActive={part=p, key=wantKey, kind=kind}
    end
    if cosActive and cosActive.part then
        cosActive.part.Color=Config.cosmetics.color
        cosActive.part.Transparency=Config.cosmetics.transp
    end
end
local function followCos(c)
    if not cosActive or not cosActive.part then return end
    local hrp=c and c:FindFirstChild("HumanoidRootPart")
    local head=c and c:FindFirstChild("Head")
    if not hrp then return end
    local p=cosActive.part; local kind=cosActive.kind
    if kind=="wings" then p.CFrame=hrp.CFrame*CFrame.new(0,0.4,0.8)
    elseif kind=="halo" then if head then p.CFrame=head.CFrame*CFrame.new(0,1.0,0) end
    elseif kind=="hat" then if head then p.CFrame=head.CFrame*CFrame.new(0,0.7,0) end
    elseif kind=="pet" then local t=tick()*2; p.CFrame=CFrame.new(hrp.Position+Vector3.new(math.cos(t)*1.2,-1.0,math.sin(t)*1.2))
    elseif kind=="head" then if head then p.CFrame=head.CFrame end end
    p.Color=Config.cosmetics.color; p.Transparency=Config.cosmetics.transp
end

-- ================= WEATHER (working) =================
local weatherFolder, weatherPart, weatherEmitter
local WEATHER_IDS = {
    snow=304777684, rain=419625073, fog=122434485,
    leaves=330779576, stars=5860841663, lightning=569507523
}
local function ensureWeather()
    if weatherFolder and weatherFolder.Parent then return end
    weatherFolder=Instance.new("Folder"); weatherFolder.Name="ST_Weather"
    pcall(function() weatherFolder.Parent=Camera end)
    weatherPart=Instance.new("Part"); weatherPart.Name="WeatherPart"; weatherPart.Anchored=true
    weatherPart.CanCollide=false; weatherPart.CanQuery=false; weatherPart.CanTouch=false
    weatherPart.Transparency=1; weatherPart.Size=Vector3.new(1,1,1); weatherPart.Parent=weatherFolder
    if HAS_PE then
        weatherEmitter=Instance.new("ParticleEmitter"); weatherEmitter.Name="WeatherPE"; weatherEmitter.Parent=weatherPart
    end
end
local function applyWeather()
    if not Config.weather.enabled then
        if weatherEmitter then weatherEmitter.Enabled=false end
        return
    end
    ensureWeather()
    if not weatherEmitter then return end

    local kind=Config.weather.kind or "snow"
    local mult=math.clamp(Config.weather.intensity or 1,1,3)

    weatherEmitter.Texture="rbxassetid://"..(WEATHER_IDS[kind] or WEATHER_IDS.snow)
    weatherEmitter.Enabled=true

    if kind=="rain" then
        weatherEmitter.Color=ColorSequence.new(Color3.fromRGB(150,180,255))
        weatherEmitter.Size=NumberSequence.new(0.12); weatherEmitter.Transparency=NumberSequence.new(0.5)
        weatherEmitter.Lifetime=NumberRange.new(0.8,1.2); weatherEmitter.Speed=NumberRange.new(35,45)
        weatherEmitter.SpreadAngle=Vector2.new(2,2); weatherEmitter.Rate=70*mult
    elseif kind=="fog" then
        weatherEmitter.Color=ColorSequence.new(Color3.fromRGB(200,200,220))
        weatherEmitter.Size=NumberSequence.new(4); weatherEmitter.Transparency=NumberSequence.new(0.85)
        weatherEmitter.Lifetime=NumberRange.new(6,9); weatherEmitter.Speed=NumberRange.new(0.5,1.5)
        weatherEmitter.SpreadAngle=Vector2.new(180,180); weatherEmitter.Rate=5*mult
    elseif kind=="leaves" then
        weatherEmitter.Color=ColorSequence.new(Color3.fromRGB(230,150,80))
        weatherEmitter.Size=NumberSequence.new(0.35); weatherEmitter.Transparency=NumberSequence.new(0.2)
        weatherEmitter.Lifetime=NumberRange.new(4,6); weatherEmitter.Speed=NumberRange.new(3,6)
        weatherEmitter.SpreadAngle=Vector2.new(30,30); weatherEmitter.Rate=25*mult
    elseif kind=="stars" then
        weatherEmitter.Color=ColorSequence.new(Color3.fromRGB(255,255,200))
        weatherEmitter.Size=NumberSequence.new(0.15); weatherEmitter.Transparency=NumberSequence.new(0.1)
        weatherEmitter.Lifetime=NumberRange.new(2,4); weatherEmitter.Speed=NumberRange.new(1,2)
        weatherEmitter.SpreadAngle=Vector2.new(180,180); weatherEmitter.Rate=20*mult
    elseif kind=="lightning" then
        weatherEmitter.Color=ColorSequence.new(Color3.fromRGB(200,220,255))
        weatherEmitter.Size=NumberSequence.new(0.4); weatherEmitter.Transparency=NumberSequence.new(0.1)
        weatherEmitter.Lifetime=NumberRange.new(0.15,0.25); weatherEmitter.Speed=NumberRange.new(50,70)
        weatherEmitter.SpreadAngle=Vector2.new(5,5); weatherEmitter.Rate=10*mult
    else
        weatherEmitter.Color=ColorSequence.new(Color3.new(1,1,1))
        weatherEmitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0.15),NumberSequenceKeypoint.new(1,0.35)})
        weatherEmitter.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.35),NumberSequenceKeypoint.new(1,0.9)})
        weatherEmitter.Lifetime=NumberRange.new(3,5); weatherEmitter.Speed=NumberRange.new(2,4)
        weatherEmitter.SpreadAngle=Vector2.new(15,15); weatherEmitter.Rotation=NumberRange.new(0,360)
        weatherEmitter.RotSpeed=NumberRange.new(-30,30); weatherEmitter.Rate=35*mult
    end
end
local weatherT=0
local function updateWeather(dt)
    if not Config.weather.enabled then if weatherFolder then weatherFolder.Parent=nil end; return end
    weatherT=weatherT+dt; if weatherT<1/15 then return end; weatherT=0
    ensureWeather(); pcall(function() weatherFolder.Parent=Camera end)
    if weatherPart and weatherEmitter then
        local camPos=Camera.CFrame.Position; local look=Camera.CFrame.LookVector
        weatherPart.CFrame=CFrame.new(camPos+look*30+Vector3.new(0,20,0))
        weatherEmitter.EmissionDirection=Enum.NormalId.Bottom
        if weatherEmitter.Parent~=weatherPart then weatherEmitter.Parent=weatherPart end
    end
end

-- ================= PALETTE (128) =================
local PALETTE={}
do
    local names={"белый","лёд","бирюза","мята","лаванда","персик","роза","голубой","крем","серый","графит","синий",
        "шалфей","сирень","пудра","аква","лимон","кокос","туман","индиго","небо","коралл","карамель","нефрит",
        "лайм","фуксия","пудра-роза","облако","жасмин","пломбир","морская волна","изумруд","аметист","топаз","опал","янтарь"}
    local idx=1
    for h=0,15 do
        for s=1,8 do
            local hue=(h/16)%1
            local sat=0.10+s*0.06
            local val=0.98-((s%3)*0.04)
            table.insert(PALETTE, { names[idx] or ("цвет "..idx), Color3.fromHSV(hue, math.clamp(sat,0.08,0.55), val) })
            idx=idx+1
        end
    end
end

local function openPalette(current,onPick)
    local old=CoreGui:FindFirstChild("ST_Palette") or PlayerGui:FindFirstChild("ST_Palette")
    if old then old:Destroy() end
    local gui=Instance.new("ScreenGui"); gui.Name="ST_Palette"; gui.ResetOnSpawn=false; parentGui(gui)
    local f=Instance.new("Frame"); f.Size=UDim2.new(0,420,0,460); f.Position=UDim2.new(0.5,-210,0.5,-230)
    f.BackgroundColor3=ST.panel; f.BorderSizePixel=0; f.Active=true; f.Draggable=true; f.Parent=gui
    round(f,14); stroke(f, ST.accent,1,0.4)
    local line=Instance.new("Frame"); line.Size=UDim2.new(1,0,0,2); line.BackgroundColor3=ST.accent; line.BorderSizePixel=0; line.Parent=f
    local title=Instance.new("TextLabel"); title.Size=UDim2.new(1,-16,0,28); title.Position=UDim2.new(0,8,0,6)
    title.BackgroundTransparency=1; title.Text="Палитра (128)"; title.TextColor3=ST.text
    title.Font=Enum.Font.GothamBold; title.TextSize=13; title.Parent=f
    local grid=Instance.new("ScrollingFrame"); grid.Size=UDim2.new(1,-20,1,-40); grid.Position=UDim2.new(0,10,0,36)
    grid.BackgroundTransparency=1; grid.BorderSizePixel=0; grid.ScrollBarThickness=3
    grid.CanvasSize=UDim2.new(0,0,0,math.ceil(#PALETTE/8)*46); grid.Parent=f
    for i,item in ipairs(PALETTE) do
        local b=Instance.new("TextButton")
        local col=(i-1)%8; local row=math.floor((i-1)/8)
        b.Size=UDim2.new(0,44,0,44); b.Position=UDim2.new(0,col*48,0,row*46)
        b.BackgroundColor3=item[2]; b.BorderSizePixel=0; b.Text=""; b.Parent=grid
        round(b,10); stroke(b, Color3.new(1,1,1),1,0.7)
        b.MouseButton1Click:Connect(function() onPick(item[2]); pcall(function() gui:Destroy() end) end)
    end
end

-- ================= CLOSE =================
local UNLOADED=false
local function closeCheat()
    UNLOADED=true
    Config.aim.enabled=false; Config.esp.enabled=false; Config.crosshair.enabled=false
    Config.cosmetics.enabled=false; Config.weather.enabled=false
    for p,o in pairs(esp) do
        for _,v in pairs(o) do if v and v.Visible~=nil then pcall(function() v.Visible=false end) end end
        updHL(p,false)
    end
    if fovC then fovC.Visible=false end
    for _,l in ipairs(chLines) do if l then l.Visible=false end end
    clearCos()
    if weatherFolder then pcall(function() weatherFolder:Destroy() end); weatherFolder=nil end
    for _,n in ipairs({"ST_RivalsAIO","ST_CloseDialog","ST_Palette"}) do
        for _,c in ipairs({CoreGui,PlayerGui}) do
            local g=c and c:FindFirstChild(n); if g then pcall(function() g:Destroy() end) end
        end
    end
    if _G.ST_CLEANUP then pcall(_G.ST_CLEANUP) end
end

-- ================= UI =================
local UI_VISIBLE=true
local function buildUI()
    for _, n in ipairs({"ST_RivalsAIO","ST_Welcome","ST_CloseDialog","ST_Palette"}) do
        for _, c in ipairs({CoreGui, PlayerGui}) do
            local o = c and c:FindFirstChild(n); if o then pcall(function() o:Destroy() end) end
        end
    end
    local gui=Instance.new("ScreenGui"); gui.Name="ST_RivalsAIO"; gui.ResetOnSpawn=false; parentGui(gui)

    local root=Instance.new("Frame")
    root.Name="MainRoot"
    root.Size=UDim2.new(0,680,0,460); root.Position=UDim2.new(0.5,-340,0.5,-230)
    root.BackgroundColor3=ST.bg; root.BorderSizePixel=0; root.Active=true; root.Draggable=true; root.Parent=gui
    root.Visible=false
    round(root,14); stroke(root, ST.border,1,0.4)

    buildWelcomeFrame(gui, function() root.Visible=true end)

    local header=Instance.new("Frame"); header.Size=UDim2.new(1,0,0,42); header.BackgroundColor3=ST.panel; header.BorderSizePixel=0; header.Parent=root
    round(header,14)
    local title=Instance.new("TextLabel"); title.Size=UDim2.new(1,-70,1,0); title.Position=UDim2.new(0,14,0,0)
    title.BackgroundTransparency=1; title.Text="ST"; title.TextColor3=ST.text; title.Font=Enum.Font.GothamBlack; title.TextSize=18; title.TextXAlignment=Enum.TextXAlignment.Left; title.Parent=header
    local closeBtn=Instance.new("TextButton"); closeBtn.Size=UDim2.new(0,32,0,28); closeBtn.Position=UDim2.new(1,-42,0,7)
    closeBtn.BackgroundColor3=ST.panel2; closeBtn.Text="✕"; closeBtn.TextColor3=ST.text; closeBtn.Font=Enum.Font.GothamBold; closeBtn.TextSize=13; closeBtn.Parent=header
    round(closeBtn,8)

    local side=Instance.new("Frame"); side.Size=UDim2.new(0,120,1,-42); side.Position=UDim2.new(0,0,0,42)
    side.BackgroundColor3=ST.panel; side.BorderSizePixel=0; side.Parent=root; round(side,12)
    local pages={}; local tabNames={"Aimbot","ESP","Crosshair","Cosmetics","Weather","Binds","Config","Colors"}
    local content=Instance.new("Frame"); content.Size=UDim2.new(1,-120,1,-42); content.Position=UDim2.new(0,120,0,42)
    content.BackgroundColor3=ST.bg; content.BorderSizePixel=0; content.Parent=root

    local function makePage(name)
        local pg=Instance.new("ScrollingFrame"); pg.Size=UDim2.new(1,0,1,0); pg.BackgroundTransparency=1; pg.BorderSizePixel=0
        pg.ScrollBarThickness=3; pg.CanvasSize=UDim2.new(0,0,0,1100); pg.Visible=false; pg.Parent=content; pages[name]=pg; return pg
    end
    for i,name in ipairs(tabNames) do
        local b=Instance.new("TextButton"); b.Size=UDim2.new(1,-10,0,32); b.Position=UDim2.new(0,5,0,6+(i-1)*36)
        b.BackgroundColor3=ST.panel2; b.Text=name; b.TextColor3=ST.text; b.Font=Enum.Font.Gotham; b.TextSize=12; b.Parent=side
        round(b,8)
        local pg=makePage(name)
        b.MouseButton1Click:Connect(function()
            for k,p in pairs(pages) do p.Visible=(k==name) end
        end)
        b.MouseEnter:Connect(function() TweenService:Create(b,TweenInfo.new(0.1),{BackgroundColor3=ST.panel3}):Play() end)
        b.MouseLeave:Connect(function() TweenService:Create(b,TweenInfo.new(0.1),{BackgroundColor3=ST.panel2}):Play() end)
    end
    pages["Aimbot"].Visible=true

    local function addToggle(pg,y,label,get,set)
        local holder=Instance.new("Frame"); holder.Size=UDim2.new(0,320,0,30); holder.Position=UDim2.new(0,14,0,y)
        holder.BackgroundColor3=ST.panel2; holder.BorderSizePixel=0; holder.Parent=pg; round(holder,8)
        stroke(holder, ST.border,1,0.5)
        local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(1,-60,1,0); lbl.Position=UDim2.new(0,10,0,0)
        lbl.BackgroundTransparency=1; lbl.Text=label; lbl.TextColor3=ST.text; lbl.Font=Enum.Font.Gotham; lbl.TextSize=12
        lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.Parent=holder
        local sw=Instance.new("Frame"); sw.Size=UDim2.new(0,42,0,20); sw.Position=UDim2.new(1,-50,0,5)
        sw.BackgroundColor3=get() and ST.on or ST.off; sw.BorderSizePixel=0; sw.Parent=holder; round(sw,10)
        local knob=Instance.new("Frame"); knob.Size=UDim2.new(0,16,0,16); knob.AnchorPoint=Vector2.new(0.5,0.5)
        knob.Position=UDim2.new(get() and 0.76 or 0.24,0,0.5,0)
        knob.BackgroundColor3=Color3.new(1,1,1); knob.BorderSizePixel=0; knob.Parent=sw; round(knob,8)
        local clickBtn=Instance.new("TextButton"); clickBtn.Size=UDim2.new(1,0,1,0); clickBtn.BackgroundTransparency=1; clickBtn.Text=""; clickBtn.Parent=holder
        clickBtn.MouseEnter:Connect(function() TweenService:Create(holder,TweenInfo.new(0.12),{BackgroundColor3=ST.panel3}):Play() end)
        clickBtn.MouseLeave:Connect(function() TweenService:Create(holder,TweenInfo.new(0.12),{BackgroundColor3=ST.panel2}):Play() end)
        clickBtn.MouseButton1Down:Connect(function() TweenService:Create(holder,TweenInfo.new(0.07),{Size=UDim2.new(0,316,0,28)}):Play() end)
        clickBtn.MouseButton1Up:Connect(function() TweenService:Create(holder,TweenInfo.new(0.1),{Size=UDim2.new(0,320,0,30)}):Play() end)
        clickBtn.MouseButton1Click:Connect(function()
            set(not get())
            local on=get()
            TweenService:Create(sw,TweenInfo.new(0.15),{BackgroundColor3=on and ST.on or ST.off}):Play()
            TweenService:Create(knob,TweenInfo.new(0.15),{Position=UDim2.new(on and 0.76 or 0.24,0,0.5,0)}):Play()
            saveConfig()
        end)
    end

    local function addSlider(pg,y,label,min,max,get,set)
        local holder=Instance.new("Frame"); holder.Size=UDim2.new(0,320,0,42); holder.Position=UDim2.new(0,14,0,y)
        holder.BackgroundColor3=ST.panel2; holder.BorderSizePixel=0; holder.Parent=pg; round(holder,8)
        local lbl=Instance.new("TextLabel"); lbl.Size=UDim2.new(0.7,0,0,16); lbl.Position=UDim2.new(0,10,0,2); lbl.BackgroundTransparency=1
        lbl.Text=label; lbl.TextColor3=ST.dim; lbl.Font=Enum.Font.Gotham; lbl.TextSize=12; lbl.Parent=holder
        local val=Instance.new("TextLabel"); val.Size=UDim2.new(0.3,0,0,16); val.Position=UDim2.new(0.7,0,0,2); val.BackgroundTransparency=1
        val.Text=tostring(get()); val.TextColor3=ST.accent; val.Font=Enum.Font.Gotham; val.TextSize=12; val.Parent=holder
        local bar=Instance.new("Frame"); bar.Size=UDim2.new(1,-20,0,4); bar.Position=UDim2.new(0,10,0,26)
        bar.BackgroundColor3=Color3.fromRGB(40,40,52); bar.Parent=holder; round(bar,2)
        local fill=Instance.new("Frame"); fill.Size=UDim2.new((get()-min)/(max-min),0,1,0); fill.BackgroundColor3=ST.accent; fill.Parent=bar; round(fill,2)
        local function upd(x)
            local rel=math.clamp((x-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)
            local v=min+(max-min)*rel; set(v); val.Text=tostring(math.floor(v*100)/100)
            fill.Size=UDim2.new(rel,0,1,0); saveConfig()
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
        local b=Instance.new("TextButton"); b.Size=UDim2.new(0,320,0,28); b.Position=UDim2.new(0,14,0,y)
        b.BackgroundColor3=get(); b.Text=label; b.TextColor3=Color3.new(1,1,1); b.Font=Enum.Font.Gotham; b.TextSize=12; b.Parent=pg; round(b,8)
        b.MouseEnter:Connect(function() TweenService:Create(b,TweenInfo.new(0.1),{BackgroundColor3=b.BackgroundColor3:Lerp(Color3.new(1,1,1),0.15)}):Play() end)
        b.MouseLeave:Connect(function() TweenService:Create(b,TweenInfo.new(0.1),{BackgroundColor3=get()}):Play() end)
        b.MouseButton1Click:Connect(function()
            openPalette(get(), function(c)
                set(c); b.BackgroundColor3=c
                if LP.Character then updateCos(LP.Character); followCos(LP.Character) end
                saveConfig()
            end)
        end)
    end

    -- Aimbot
    local aY=12
    addToggle(pages["Aimbot"],aY,"Aimbot (ON/OFF)",function() return Config.aim.enabled end,function(v) Config.aim.enabled=v end); aY=aY+38
    addSlider(pages["Aimbot"],aY,"FOV",40,260,function() return Config.aim.fov end,function(v) Config.aim.fov=v end); aY=aY+50
    addToggle(pages["Aimbot"],aY,"Through walls",function() return Config.aim.throughWalls end,function(v) Config.aim.throughWalls=v end); aY=aY+38
    addToggle(pages["Aimbot"],aY,"Lock camera",function() return Config.aim.lockCamera end,function(v) Config.aim.lockCamera=v end); aY=aY+38

    local partTitle=Instance.new("TextLabel"); partTitle.Size=UDim2.new(0,320,0,18); partTitle.Position=UDim2.new(0,14,0,aY)
    partTitle.BackgroundTransparency=1; partTitle.Text="Target part"; partTitle.TextColor3=ST.dim
    partTitle.Font=Enum.Font.Gotham; partTitle.TextSize=12; partTitle.TextXAlignment=Enum.TextXAlignment.Left; partTitle.Parent=pages["Aimbot"]
    aY=aY+22
    for _,partName in ipairs(TARGET_PARTS) do
        local b=Instance.new("TextButton"); b.Size=UDim2.new(0,150,0,24); b.Position=UDim2.new(0,14,0,aY)
        b.BackgroundColor3=(Config.aim.targetPart==partName) and ST.accent or ST.panel2
        b.Text=partName; b.TextColor3=Color3.new(1,1,1); b.Font=Enum.Font.Gotham; b.TextSize=11
        b.Parent=pages["Aimbot"]; round(b,6)
        b.MouseEnter:Connect(function() if Config.aim.targetPart~=partName then TweenService:Create(b,TweenInfo.new(0.1),{BackgroundColor3=ST.panel3}):Play() end end)
        b.MouseLeave:Connect(function() if Config.aim.targetPart~=partName then TweenService:Create(b,TweenInfo.new(0.1),{BackgroundColor3=ST.panel2}):Play() end end)
        b.MouseButton1Click:Connect(function()
            Config.aim.targetPart=partName
            for _,ch in ipairs(pages["Aimbot"]:GetChildren()) do
                if ch:IsA("TextButton") and ch:GetAttribute("partbtn") then ch.BackgroundColor3=ST.panel2 end
            end
            b.BackgroundColor3=ST.accent
            saveConfig()
        end)
        b:SetAttribute("partbtn",true)
        aY=aY+28
    end

    -- ESP
    local eY=12
    addToggle(pages["ESP"],eY,"ESP",function() return Config.esp.enabled end,function(v) Config.esp.enabled=v end); eY=eY+38
    addToggle(pages["ESP"],eY,"Box",function() return Config.esp.box end,function(v) Config.esp.box=v end); eY=eY+38
    addToggle(pages["ESP"],eY,"Name",function() return Config.esp.name end,function(v) Config.esp.name=v end); eY=eY+38
    addToggle(pages["ESP"],eY,"Distance",function() return Config.esp.dist end,function(v) Config.esp.dist=v end); eY=eY+38
    addToggle(pages["ESP"],eY,"HP (bottom)",function() return Config.esp.hpBottom end,function(v) Config.esp.hpBottom=v end); eY=eY+38
    addToggle(pages["ESP"],eY,"Chams",function() return Config.esp.chams end,function(v) Config.esp.chams=v end); eY=eY+38
    addToggle(pages["ESP"],eY,"Tracers",function() return Config.esp.tracers end,function(v) Config.esp.tracers=v end)

    -- Crosshair
    local chY=12
    addToggle(pages["Crosshair"],chY,"Crosshair",function() return Config.crosshair.enabled end,function(v) Config.crosshair.enabled=v end); chY=chY+38
    addToggle(pages["Crosshair"],chY,"Spin",function() return Config.crosshair.spin end,function(v) Config.crosshair.spin=v end); chY=chY+38
    addToggle(pages["Crosshair"],chY,"RGB",function() return Config.crosshair.rgb end,function(v) Config.crosshair.rgb=v end); chY=chY+38
    addSlider(pages["Crosshair"],chY,"Spin speed",0.5,6,function() return Config.crosshair.spinSpeed end,function(v) Config.crosshair.spinSpeed=v end); chY=chY+50
    addSlider(pages["Crosshair"],chY,"Size",4,24,function() return Config.crosshair.size end,function(v) Config.crosshair.size=v end); chY=chY+50
    addSlider(pages["Crosshair"],chY,"Thickness",1,4,function() return Config.crosshair.thickness end,function(v) Config.crosshair.thickness=v end); chY=chY+50
    addColorBtn(pages["Crosshair"],chY,"Crosshair color",function() return Config.crosshair.color end,function(c) Config.crosshair.color=c end)

    -- Cosmetics
    local cY=12
    addToggle(pages["Cosmetics"],cY,"Cosmetics",function() return Config.cosmetics.enabled end,function(v) Config.cosmetics.enabled=v; if LP.Character then updateCos(LP.Character); followCos(LP.Character) end end); cY=cY+38
    local kinds={"wings","halo","hat","pet","head","none"}
    local presetStart = cY + 34
    local function refreshCos()
        if LP.Character then updateCos(LP.Character); followCos(LP.Character) end
    end
    local function rebuildPresetList()
        for _,ch in ipairs(pages["Cosmetics"]:GetChildren()) do
            if ch:GetAttribute("presetbtn") then ch:Destroy() end
        end
        local kind=Config.cosmetics.kind
        local list=COS_PRESETS[kind]
        local py=presetStart
        if list then
            for i,item in ipairs(list) do
                local b=Instance.new("TextButton"); b.Size=UDim2.new(0,320,0,24); b.Position=UDim2.new(0,14,0,py)
                b.BackgroundColor3=ST.panel2; b.Text=item.name; b.TextColor3=ST.text; b.Font=Enum.Font.Gotham; b.TextSize=11
                b.TextXAlignment=Enum.TextXAlignment.Left; b.Parent=pages["Cosmetics"]; round(b,6)
                b:SetAttribute("presetbtn",true)
                b.MouseEnter:Connect(function() TweenService:Create(b,TweenInfo.new(0.1),{BackgroundColor3=ST.panel3}):Play() end)
                b.MouseLeave:Connect(function() TweenService:Create(b,TweenInfo.new(0.1),{BackgroundColor3=ST.panel2}):Play() end)
                b.MouseButton1Click:Connect(function()
                    Config.cosmetics.indexByKind[kind]=i
                    Config.cosmetics.enabled=true
                    refreshCos()
                    saveConfig()
                end)
                py=py+28
            end
        end
    end
    for _,k in ipairs(kinds) do
        local b=Instance.new("TextButton"); b.Size=UDim2.new(0,150,0,26); b.Position=UDim2.new(0,14,0,cY)
        b.BackgroundColor3=(Config.cosmetics.kind==k) and ST.accent or ST.panel2; b.Text=k:upper(); b.TextColor3=Color3.new(1,1,1)
        b.Font=Enum.Font.Gotham; b.TextSize=11; b.Parent=pages["Cosmetics"]; round(b,8)
        b.MouseEnter:Connect(function() if Config.cosmetics.kind~=k then TweenService:Create(b,TweenInfo.new(0.1),{BackgroundColor3=ST.panel3}):Play() end end)
        b.MouseLeave:Connect(function() if Config.cosmetics.kind~=k then TweenService:Create(b,TweenInfo.new(0.1),{BackgroundColor3=ST.panel2}):Play() end end)
        b.MouseButton1Click:Connect(function()
            Config.cosmetics.kind=k
            Config.cosmetics.enabled=true
            for _,ch in ipairs(pages["Cosmetics"]:GetChildren()) do
                if ch:IsA("TextButton") and ch:GetAttribute("kindbtn") then ch.BackgroundColor3=ST.panel2 end
            end
            b.BackgroundColor3=ST.accent
            rebuildPresetList()
            refreshCos()
            saveConfig()
        end)
        b:SetAttribute("kindbtn",true)
        cY=cY+30
    end
    rebuildPresetList()
    local afterPresets = presetStart + 140
    addSlider(pages["Cosmetics"],afterPresets,"Transparency",0,1,function() return Config.cosmetics.transp end,function(v) Config.cosmetics.transp=v; refreshCos() end)
    addColorBtn(pages["Cosmetics"],afterPresets+44,"Cosmetic color",function() return Config.cosmetics.color end,function(c) Config.cosmetics.color=c; refreshCos() end)

    -- Weather (working)
    local wY=12
    addToggle(pages["Weather"],wY,"Weather",
        function() return Config.weather.enabled end,
        function(v)
            Config.weather.enabled=v
            if v then applyWeather() else
                if weatherEmitter then weatherEmitter.Enabled=false end
                if weatherFolder then weatherFolder.Parent=nil end
            end
            saveConfig()
        end); wY=wY+38
    addSlider(pages["Weather"],wY,"Intensity",1,3,
        function() return Config.weather.intensity end,
        function(v) Config.weather.intensity=math.floor(v); applyWeather(); saveConfig() end); wY=wY+50
    local wtypes={"snow","rain","fog","leaves","stars","lightning"}
    for _,wt in ipairs(wtypes) do
        local b=Instance.new("TextButton"); b.Size=UDim2.new(0,150,0,24); b.Position=UDim2.new(0,14,0,wY)
        b.BackgroundColor3=(Config.weather.kind==wt) and ST.accent or ST.panel2; b.Text=wt:upper(); b.TextColor3=Color3.new(1,1,1)
        b.Font=Enum.Font.Gotham; b.TextSize=10; b.Parent=pages["Weather"]; round(b,6)
        b.MouseEnter:Connect(function() TweenService:Create(b,TweenInfo.new(0.1),{BackgroundColor3=ST.panel3}):Play() end)
        b.MouseLeave:Connect(function() if Config.weather.kind~=wt then TweenService:Create(b,TweenInfo.new(0.1),{BackgroundColor3=ST.panel2}):Play() end end)
        b.MouseButton1Click:Connect(function()
            Config.weather.kind=wt
            Config.weather.enabled=true
            applyWeather()
            saveConfig()
        end)
        wY=wY+28
    end

    -- Binds
    local bY=12
    local function addBindRow(label,get,set)
        local b=Instance.new("TextButton"); b.Size=UDim2.new(0,320,0,26); b.Position=UDim2.new(0,14,0,bY)
        b.BackgroundColor3=ST.panel2; b.TextColor3=ST.text; b.Font=Enum.Font.Gotham; b.TextSize=12
        b.Text="  "..label..": "..(get() and get().Name or "None"); b.TextXAlignment=Enum.TextXAlignment.Left
        b.Parent=pages["Binds"]; round(b,8)
        b.MouseEnter:Connect(function() TweenService:Create(b,TweenInfo.new(0.1),{BackgroundColor3=ST.panel3}):Play() end)
        b.MouseLeave:Connect(function() TweenService:Create(b,TweenInfo.new(0.1),{BackgroundColor3=ST.panel2}):Play() end)
        b.MouseButton1Click:Connect(function()
            b.Text="  "..label..": нажми клавишу..."
            local conn
            conn=UIS.InputBegan:Connect(function(inp)
                if inp.UserInputType==Enum.UserInputType.Keyboard then
                    set(inp.KeyCode); conn:Disconnect(); b.Text="  "..label..": "..inp.KeyCode.Name; saveConfig()
                end
            end)
        end)
        bY=bY+32
    end
    addBindRow("Open Menu",function() return Config.menuKey end,function(k) Config.menuKey=k end)
    addBindRow("Aimbot",function() return Config.binds.aimbot end,function(k) Config.binds.aimbot=k end)
    addBindRow("ESP",function() return Config.binds.esp end,function(k) Config.binds.esp=k end)

    -- Config
    local cfgY=12
    local saveB=Instance.new("TextButton"); saveB.Size=UDim2.new(0,320,0,28); saveB.Position=UDim2.new(0,14,0,cfgY)
    saveB.BackgroundColor3=ST.accent; saveB.Text="Save config"; saveB.TextColor3=Color3.new(1,1,1); saveB.Font=Enum.Font.GothamBold; saveB.TextSize=12
    saveB.Parent=pages["Config"]; round(saveB,8); cfgY=cfgY+36
    local loadB=Instance.new("TextButton"); loadB.Size=UDim2.new(0,320,0,28); loadB.Position=UDim2.new(0,14,0,cfgY)
    loadB.BackgroundColor3=ST.panel2; loadB.Text="Load config"; loadB.TextColor3=ST.text; loadB.Font=Enum.Font.Gotham; loadB.TextSize=12
    loadB.Parent=pages["Config"]; round(loadB,8)
    saveB.MouseButton1Click:Connect(function() saveConfig() end)
    loadB.MouseButton1Click:Connect(function() loadConfig(); if LP.Character then updateCos(LP.Character); followCos(LP.Character) end end)

    -- Colors
    local colY=12
    addColorBtn(pages["Colors"],colY,"ESP Color",function() return Config.esp.color end,function(c) Config.esp.color=c end); colY=colY+32
    addColorBtn(pages["Colors"],colY,"Box Color",function() return Config.esp.color end,function(c) Config.esp.color=c end); colY=colY+32
    addColorBtn(pages["Colors"],colY,"Chams Color",function() return Config.esp.chamsColor end,function(c) Config.esp.chamsColor=c end); colY=colY+32
    addColorBtn(pages["Colors"],colY,"Crosshair Color",function() return Config.crosshair.color end,function(c) Config.crosshair.color=c end); colY=colY+32
    addColorBtn(pages["Colors"],colY,"Cosmetic Color",function() return Config.cosmetics.color end,function(c) Config.cosmetics.color=c; if LP.Character then updateCos(LP.Character); followCos(LP.Character) end end)

    closeBtn.MouseButton1Click:Connect(function()
        local old=CoreGui:FindFirstChild("ST_CloseDialog") or PlayerGui:FindFirstChild("ST_CloseDialog")
        if old then old:Destroy() end
        local dgui=Instance.new("ScreenGui"); dgui.Name="ST_CloseDialog"; dgui.ResetOnSpawn=false; parentGui(dgui)
        local df=Instance.new("Frame"); df.Size=UDim2.new(0,300,0,140); df.Position=UDim2.new(0.5,-150,0.5,-70)
        df.BackgroundColor3=ST.panel; df.BorderSizePixel=0; df.Active=true; df.Draggable=true; df.Parent=dgui; round(df,14); stroke(df, ST.accent,1,0.4)
        local dt=Instance.new("TextLabel"); dt.Size=UDim2.new(1,-20,0,28); dt.Position=UDim2.new(0,10,0,12)
        dt.BackgroundTransparency=1; dt.Text="Закрыть меню?"; dt.TextColor3=ST.text; dt.Font=Enum.Font.GothamBold; dt.TextSize=14; dt.Parent=df
        local bh=Instance.new("TextButton"); bh.Size=UDim2.new(0,130,0,34); bh.Position=UDim2.new(0,14,0,60)
        bh.BackgroundColor3=ST.panel2; bh.Text="Скрыть"; bh.TextColor3=ST.text; bh.Font=Enum.Font.Gotham; bh.TextSize=11; bh.Parent=df; round(bh,8)
        local bc=Instance.new("TextButton"); bc.Size=UDim2.new(0,130,0,34); bc.Position=UDim2.new(0,156,0,60)
        bc.BackgroundColor3=Color3.fromRGB(80,25,35); bc.Text="Закрыть"; bc.TextColor3=Color3.new(1,1,1); bc.Font=Enum.Font.GothamBold; bc.TextSize=11; bc.Parent=df; round(bc,8)
        bh.MouseButton1Click:Connect(function()
            UI_VISIBLE=false
            local g=CoreGui:FindFirstChild("ST_RivalsAIO") or PlayerGui:FindFirstChild("ST_RivalsAIO")
            if g then g.Enabled=false end
            pcall(function() dgui:Destroy() end)
        end)
        bc.MouseButton1Click:Connect(function() pcall(function() dgui:Destroy() end); closeCheat() end)
    end)

    gui.Enabled=UI_VISIBLE
    return gui
end

-- ================= INIT =================
for _,p in pairs(Players:GetPlayers()) do if p~=LP then mkESP(p) end end
Players.PlayerAdded:Connect(function(p) if p~=LP then mkESP(p) end end)
Players.PlayerRemoving:Connect(function(p)
    rmESP(p); local hl=hlMap[p]; if hl then pcall(function() hl:Destroy() end); hlMap[p]=nil end
end)
LP.CharacterAdded:Connect(function(c) task.wait(0.5); applyVisuals(c); updateCos(c); followCos(c) end)
if LP.Character then applyVisuals(LP.Character); updateCos(LP.Character); followCos(LP.Character) end

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    Camera=Workspace.CurrentCamera
end)

if _G.ST_RIVALS_RUNNING then pcall(function() if _G.ST_CLEANUP then _G.ST_CLEANUP() end end) end
_G.ST_RIVALS_RUNNING=true
local cleanFns={}
local function reg(fn) table.insert(cleanFns,fn) end
_G.ST_CLEANUP=function() for _,fn in ipairs(cleanFns) do pcall(fn) end; cleanFns={}; _G.ST_RIVALS_RUNNING=false end

local function ensureUIExists()
    local g=(CoreGui and CoreGui:FindFirstChild("ST_RivalsAIO")) or (PlayerGui and PlayerGui:FindFirstChild("ST_RivalsAIO"))
    if not g then pcall(buildUI) end
end
local function ensureAll()
    ensureUIExists()
    pcall(function() if LP.Character then applyVisuals(LP.Character); updateCos(LP.Character); followCos(LP.Character) end end)
    pcall(function() updateWeather(0) end)
    pcall(function() if Config.weather.enabled then applyWeather() end end)
    if Workspace.CurrentCamera and Workspace.CurrentCamera ~= Camera then Camera=Workspace.CurrentCamera end
end

local cConn=LP.CharacterAdded:Connect(function() task.wait(0.5); ensureAll() end)
reg(function() cConn:Disconnect() end)
local camConn=Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() task.wait(0.2); ensureAll() end)
reg(function() camConn:Disconnect() end)
local wsConn=Workspace.ChildAdded:Connect(function() task.wait(0.3); ensureAll() end)
reg(function() wsConn:Disconnect() end)
local wd=task.spawn(function()
    while _G.ST_RIVALS_RUNNING do
        task.wait(2)
        pcall(ensureAll)
    end
end)
reg(function() pcall(function() task.cancel(wd) end) end)

UIS.InputBegan:Connect(function(inp, gp)
    if gp then return end
    if inp.UserInputType ~= Enum.UserInputType.Keyboard then return end
    local k = inp.KeyCode
    if k == Config.menuKey then
        local g=(CoreGui and CoreGui:FindFirstChild("ST_RivalsAIO")) or (PlayerGui and PlayerGui:FindFirstChild("ST_RivalsAIO"))
        if g then UI_VISIBLE = not UI_VISIBLE; g.Enabled = UI_VISIBLE else pcall(buildUI) end
        return
    end
    if Config.binds.aimbot ~= Enum.KeyCode.None and k == Config.binds.aimbot then
        Config.aim.enabled = not Config.aim.enabled; saveConfig(); return
    end
    if Config.binds.esp ~= Enum.KeyCode.None and k == Config.binds.esp then
        Config.esp.enabled = not Config.esp.enabled; saveConfig(); return
    end
end)

local mainGui = buildUI()
if mainGui then mainGui.Enabled = UI_VISIBLE end
ensureAll()
if Config.weather.enabled then task.defer(function() pcall(applyWeather) end) end

RunService.RenderStepped:Connect(function(dt)
    if UNLOADED then return end
    updateCrosshair()
    updateESP(dt)
    local char=LP.Character
    if char then
        applyVisuals(char)
        updateCos(char)
        followCos(char)
    end
    if fovC then
        if Config.aim.enabled then
            fovC.Position=Camera.ViewportSize/2; fovC.Radius=Config.aim.fov
            fovC.Color=Config.esp.color; fovC.Visible=true
        else fovC.Visible=false end
    end
    if Config.aim.enabled then aimTick(dt) end
    updateWeather(dt)
end)
