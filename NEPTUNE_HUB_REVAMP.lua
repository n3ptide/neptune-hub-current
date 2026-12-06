-- NEPTUNE HUB (v10.3 - MASS OPTIMIZED NEPTUNE CLASS)
-- Features:
-- - Larger 770x520 Neptune UI + instant tab filter/search bar + hover highlights
-- - Preloading splash screen with UI SFX (music held until loading completes)
-- - Default music playback even when menu is closed/minimized ("i n j u r y" - Cight)
-- - Optimized Neptune skybox (throttled rotation, light starfield, disables default Clouds)
-- - Wall-checked Aimbot + Airdrop NPC Aimbot + Airdrop Notifier & 3D ESP
-- - Speed Hack, Infinite Jump, Anti-Ragdoll, Cool-blue Fullbright, X-Ray, FPS Booster, ESP
-- - Full Unload cleanup in Settings

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Connections = {}
local IsUnloaded = false
local LoadingComplete = false

local function trackConn(conn)
    if conn then
        table.insert(Connections, conn)
    end
    return conn
end

-- // CONFIGURATION & STATE //
local Config = {
    MenuOpen = true,
    MinimizeKey = Enum.KeyCode.K,

    -- Audio ("i n j u r y" by Cight)
    MusicEnabled = true,
    PlayWhenClosed = true,
    MusicVolume = 0.65,
    MusicAssetId = "rbxassetid://76132090046534",
    LoaderSfxAssetId = "rbxassetid://4499400560",
    MusicStartTime = 2,
    MusicFadeStart = 40,
    MusicFadeDuration = 2,

    -- Aimbot & Airdrop NPC Aimbot
    AimbotEnabled = false,
    AimbotKey = Enum.UserInputType.MouseButton2,
    AimbotSmoothness = 0.24,
    AimbotFov = 140,
    AimbotPart = "Head",
    AimbotTeamCheck = true,
    AimbotWallCheck = true,
    ShowFovCircle = true,
    AirdropNpcAimbot = true,
    AirdropNpcRadius = 220,

    -- Airdrop Notifier & ESP
    AirdropNotifierEnabled = true,
    AirdropEspEnabled = true,
    AirdropScanRadius = 2500,

    -- Movement
    SpeedHackEnabled = false,
    WalkSpeedValue = 42,
    InfiniteJumpEnabled = false,
    AntiRagdoll = false,

    -- ESP
    EspEnabled = false,
    EspBoxes = true,
    EspNames = true,
    EspDistance = true,
    EspHealth = true,
    EspTracers = false,
    EspTeamCheck = true,
    EspMaxDist = 1000,
    EspColor = Color3.fromRGB(56, 189, 248),

    -- World / Visuals
    Fullbright = false,
    XRay = false,
    XRayTransparency = 0.65,
    NeptuneSky = true,
    FpsBooster = false,
}

-- // GUI PARENT (SOLARA SAFE) //
local function getGuiParent()
    if typeof(gethui) == "function" then
        local ok, res = pcall(gethui)
        if ok and res then
            return res
        end
    end
    local okCg, cg = pcall(function()
        return CoreGui
    end)
    if okCg and cg then
        local testOk = pcall(function()
            local f = Instance.new("Folder")
            f.Parent = cg
            f:Destroy()
        end)
        if testOk then
            return cg
        end
    end
    return LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local GUI_PARENT = getGuiParent()
if not GUI_PARENT then
    return
end

for _, name in ipairs({"NeptuneHubUI", "N3ptideHubUI", "LexushubJnkKeyLoader"}) do
    local old = GUI_PARENT:FindFirstChild(name)
    if old then
        pcall(function()
            old:Destroy()
        end)
    end
end

-- // NEPTUNE CLASS THEME PALETTE //
local Theme = {
    BgVoid       = Color3.fromRGB(4, 8, 17),
    BgDark       = Color3.fromRGB(7, 13, 27),
    BgPanel      = Color3.fromRGB(11, 20, 40),
    BgCard       = Color3.fromRGB(15, 28, 55),
    BgCardAlt    = Color3.fromRGB(21, 39, 75),
    BgHover      = Color3.fromRGB(29, 55, 104),
    Border       = Color3.fromRGB(46, 92, 168),
    BorderSubtle = Color3.fromRGB(28, 55, 104),
    Accent       = Color3.fromRGB(56, 189, 248),
    AccentSoft   = Color3.fromRGB(125, 211, 252),
    AccentBright = Color3.fromRGB(186, 230, 253),
    AccentDeep   = Color3.fromRGB(29, 78, 216),
    TextPrimary  = Color3.fromRGB(244, 250, 255),
    TextMuted    = Color3.fromRGB(144, 177, 219),
    TextDim      = Color3.fromRGB(95, 128, 172),
    Success      = Color3.fromRGB(52, 211, 153),
    Warning      = Color3.fromRGB(251, 191, 36),
    Danger       = Color3.fromRGB(248, 113, 113),
}

local function playUiSfx(pitch)
    if IsUnloaded then
        return
    end
    pcall(function()
        local sfx = Instance.new("Sound")
        sfx.Name = "Neptune_UISfx"
        sfx.SoundId = Config.LoaderSfxAssetId
        sfx.Volume = 0.45
        sfx.PlaybackSpeed = pitch or 1
        sfx.Parent = SoundService
        sfx:Play()
        sfx.Ended:Connect(function()
            pcall(function()
                sfx:Destroy()
            end)
        end)
        task.delay(2.5, function()
            if sfx and sfx.Parent then
                pcall(function()
                    sfx:Destroy()
                end)
            end
        end)
    end)
end

local function attachHoverHighlight(targetFrame, strokeObj, baseBg, hoverBg, baseStroke, hoverStroke, baseTransp, hoverTransp)
    if not targetFrame then
        return
    end
    local bBg = baseBg or targetFrame.BackgroundColor3
    local hBg = hoverBg or Theme.BgHover
    local bTr = baseTransp or targetFrame.BackgroundTransparency
    local hTr = hoverTransp or math.max(0.04, bTr - 0.08)

    trackConn(targetFrame.MouseEnter:Connect(function()
        if IsUnloaded then
            return
        end
        TweenService:Create(targetFrame, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundColor3 = hBg,
            BackgroundTransparency = hTr,
        }):Play()
        if strokeObj then
            TweenService:Create(strokeObj, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Color = hoverStroke or Theme.Accent,
                Transparency = 0.08,
            }):Play()
        end
    end))

    trackConn(targetFrame.MouseLeave:Connect(function()
        if IsUnloaded then
            return
        end
        TweenService:Create(targetFrame, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundColor3 = bBg,
            BackgroundTransparency = bTr,
        }):Play()
        if strokeObj then
            TweenService:Create(strokeObj, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Color = baseStroke or Theme.BorderSubtle,
                Transparency = 0.35,
            }):Play()
        end
    end))
end

-- // SCREEN GUI & TOAST NOTIFICATION LAYER //
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "NeptuneHubUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 100000
ScreenGui.Parent = GUI_PARENT

local ToastContainer = Instance.new("Frame")
ToastContainer.Name = "ToastContainer"
ToastContainer.BackgroundTransparency = 1
ToastContainer.AnchorPoint = Vector2.new(1, 0)
ToastContainer.Position = UDim2.new(1, -22, 0, 22)
ToastContainer.Size = UDim2.fromOffset(345, 270)
ToastContainer.ZIndex = 50
ToastContainer.Parent = ScreenGui

local ToastLayout = Instance.new("UIListLayout")
ToastLayout.Padding = UDim.new(0, 8)
ToastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
ToastLayout.VerticalAlignment = Enum.VerticalAlignment.Top
ToastLayout.Parent = ToastContainer

local function pushNotification(title, body, accentCol, duration)
    if IsUnloaded or not ToastContainer.Parent then
        return
    end
    local life = duration or 5.5
    local col = accentCol or Theme.Accent

    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 66)
    card.Position = UDim2.fromOffset(370, 0)
    card.BackgroundColor3 = Theme.BgPanel
    card.BackgroundTransparency = 0.05
    card.BorderSizePixel = 0
    card.ZIndex = 51
    card.Parent = ToastContainer
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)

    local stroke = Instance.new("UIStroke")
    stroke.Color = col
    stroke.Thickness = 1.35
    stroke.Transparency = 0.22
    stroke.Parent = card

    local stripe = Instance.new("Frame")
    stripe.Position = UDim2.fromOffset(0, 8)
    stripe.Size = UDim2.fromOffset(4, 50)
    stripe.BackgroundColor3 = col
    stripe.BorderSizePixel = 0
    stripe.ZIndex = 52
    stripe.Parent = card
    Instance.new("UICorner", stripe).CornerRadius = UDim.new(1, 0)

    local tLbl = Instance.new("TextLabel")
    tLbl.BackgroundTransparency = 1
    tLbl.Position = UDim2.fromOffset(15, 8)
    tLbl.Size = UDim2.new(1, -26, 0, 18)
    tLbl.Font = Enum.Font.GothamBold
    tLbl.Text = title
    tLbl.TextColor3 = col
    tLbl.TextSize = 12
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.ZIndex = 52
    tLbl.Parent = card

    local bLbl = Instance.new("TextLabel")
    bLbl.BackgroundTransparency = 1
    bLbl.Position = UDim2.fromOffset(15, 28)
    bLbl.Size = UDim2.new(1, -26, 0, 28)
    bLbl.Font = Enum.Font.Gotham
    bLbl.Text = body
    bLbl.TextColor3 = Theme.TextPrimary
    bLbl.TextSize = 11
    bLbl.TextWrapped = true
    bLbl.TextXAlignment = Enum.TextXAlignment.Left
    bLbl.TextYAlignment = Enum.TextYAlignment.Top
    bLbl.ZIndex = 52
    bLbl.Parent = card

    local progBg = Instance.new("Frame")
    progBg.Position = UDim2.new(0, 15, 1, -5)
    progBg.Size = UDim2.new(1, -30, 0, 2)
    progBg.BackgroundColor3 = Theme.BgDark
    progBg.BorderSizePixel = 0
    progBg.ZIndex = 52
    progBg.Parent = card

    local progFill = Instance.new("Frame")
    progFill.Size = UDim2.fromScale(1, 1)
    progFill.BackgroundColor3 = col
    progFill.BorderSizePixel = 0
    progFill.ZIndex = 53
    progFill.Parent = progBg

    TweenService:Create(card, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Position = UDim2.fromOffset(0, 0)
    }):Play()

    TweenService:Create(progFill, TweenInfo.new(life, Enum.EasingStyle.Linear), {
        Size = UDim2.fromScale(0, 1)
    }):Play()

    task.delay(life, function()
        if not card or not card.Parent then
            return
        end
        local outTw = TweenService:Create(card, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            BackgroundTransparency = 1
        })
        outTw:Play()
        outTw.Completed:Connect(function()
            if card and card.Parent then
                card:Destroy()
            end
        end)
    end)
end

-- // AUDIO SYSTEM ("i n j u r y" - Cight) //
local MenuMusic = Instance.new("Sound")
MenuMusic.Name = "Neptune_InjurySound"
MenuMusic.SoundId = Config.MusicAssetId
MenuMusic.Volume = Config.MusicVolume
MenuMusic.Looped = false
MenuMusic.Parent = SoundService

local isFadingOut = false
local fadeToken = 0
local activeFadeTween = nil

local function shouldMusicBePlaying()
    if IsUnloaded or not LoadingComplete or not Config.MusicEnabled then
        return false
    end
    return Config.MenuOpen or Config.PlayWhenClosed
end

local function startMusicLoopFromStart()
    if IsUnloaded or not LoadingComplete then
        return
    end
    fadeToken = fadeToken + 1
    isFadingOut = false
    if activeFadeTween then
        pcall(function()
            activeFadeTween:Cancel()
        end)
        activeFadeTween = nil
    end
    MenuMusic.Volume = Config.MusicVolume
    pcall(function()
        MenuMusic.TimePosition = Config.MusicStartTime
        if shouldMusicBePlaying() then
            MenuMusic:Play()
        end
    end)
end

local function triggerFadeAndRestart()
    if IsUnloaded or not LoadingComplete or isFadingOut then
        return
    end
    isFadingOut = true
    fadeToken = fadeToken + 1
    local myToken = fadeToken

    activeFadeTween = TweenService:Create(
        MenuMusic,
        TweenInfo.new(Config.MusicFadeDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
        { Volume = 0 }
    )
    activeFadeTween:Play()
    activeFadeTween.Completed:Connect(function()
        if myToken ~= fadeToken then
            return
        end
        isFadingOut = false
        activeFadeTween = nil
        if IsUnloaded then
            return
        end
        if shouldMusicBePlaying() then
            startMusicLoopFromStart()
        else
            pcall(function()
                MenuMusic:Pause()
                MenuMusic.TimePosition = Config.MusicStartTime
                MenuMusic.Volume = Config.MusicVolume
            end)
        end
    end)
end

local function syncMusicState()
    if IsUnloaded then
        return
    end
    if not LoadingComplete then
        if MenuMusic.IsPlaying then
            pcall(function()
                MenuMusic:Stop()
            end)
        end
        return
    end
    if not isFadingOut then
        MenuMusic.Volume = Config.MusicVolume
    end
    if shouldMusicBePlaying() then
        if MenuMusic.TimePosition < Config.MusicStartTime then
            pcall(function()
                MenuMusic.TimePosition = Config.MusicStartTime
            end)
        end
        if not MenuMusic.IsPlaying then
            pcall(function()
                MenuMusic:Play()
            end)
        end
    else
        fadeToken = fadeToken + 1
        isFadingOut = false
        if activeFadeTween then
            pcall(function()
                activeFadeTween:Cancel()
            end)
            activeFadeTween = nil
        end
        MenuMusic.Volume = Config.MusicVolume
        if MenuMusic.IsPlaying then
            pcall(function()
                MenuMusic:Pause()
            end)
        end
    end
end

trackConn(MenuMusic.Ended:Connect(function()
    if not IsUnloaded and shouldMusicBePlaying() then
        startMusicLoopFromStart()
    end
end))

local lastMusicCheck = 0
trackConn(RunService.Heartbeat:Connect(function()
    if IsUnloaded or not shouldMusicBePlaying() then
        return
    end
    local now = os.clock()
    if now - lastMusicCheck < 0.12 then
        return
    end
    lastMusicCheck = now
    if not isFadingOut and MenuMusic.TimePosition >= Config.MusicFadeStart then
        triggerFadeAndRestart()
    end
end))

-- // AIRDROP TRACKER & NOTIFIER //
local ActiveAirdrops = {}
local KnownAirdropIds = {}
local AirdropStatusCallback = nil

local AirdropKeywords = {
    "airdrop",
    "air drop",
    "supplydrop",
    "supply drop",
    "carepackage",
    "care package",
    "dropcrate",
    "supplycrate",
    "crate_drop",
}

local function matchesAirdropName(name)
    if not name or name == "" then
        return false
    end
    local lower = string.lower(name)
    if string.find(lower, "npc", 1, true) or string.find(lower, "guard", 1, true) or string.find(lower, "bot", 1, true) then
        return false
    end
    for _, kw in ipairs(AirdropKeywords) do
        if string.find(lower, kw, 1, true) then
            return true
        end
    end
    return false
end

local function extractWorldPosition(inst)
    if not inst or not inst.Parent then
        return nil
    end
    if inst:IsA("BasePart") then
        return inst.Position
    elseif inst:IsA("Model") then
        local prim = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
        return prim and prim.Position or nil
    elseif inst:IsA("Attachment") then
        return inst.WorldPosition
    end
    return nil
end

local function getDistanceFromPlayer(pos)
    if not pos then
        return nil
    end
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then
        return math.floor((hrp.Position - pos).Magnitude)
    end
    local cam = Workspace.CurrentCamera
    if cam then
        return math.floor((cam.CFrame.Position - pos).Magnitude)
    end
    return nil
end

local function registerAirdropCandidate(inst)
    if IsUnloaded or not inst or not inst.Parent or ActiveAirdrops[inst] then
        return
    end
    if not (inst:IsA("Model") or inst:IsA("BasePart") or inst:IsA("Folder")) then
        return
    end
    if not matchesAirdropName(inst.Name) then
        return
    end

    local anc = inst.Parent
    while anc and anc ~= Workspace do
        if ActiveAirdrops[anc] then
            return
        end
        anc = anc.Parent
    end

    local pos = extractWorldPosition(inst)
    if not pos then
        return
    end

    ActiveAirdrops[inst] = {
        Instance = inst,
        Name = inst.Name,
        Position = pos,
    }

    local sig = inst.Name .. ":" .. tostring(math.floor(pos.X * 0.1)) .. ":" .. tostring(math.floor(pos.Z * 0.1))
    local isNew = not KnownAirdropIds[sig]
    KnownAirdropIds[sig] = true

    if isNew and LoadingComplete and Config.AirdropNotifierEnabled then
        local dist = getDistanceFromPlayer(pos)
        local distStr = dist and (tostring(dist) .. " studs away") or "Active in map"
        pushNotification(
            "AIRDROP DETECTED // " .. string.upper(inst.Name),
            distStr .. " • NPC aimbot ready near drop.",
            Theme.Warning,
            6.5
        )
    end
end

local function refreshAirdrops()
    if IsUnloaded then
        return
    end
    local count = 0
    local nearestDist = nil

    for inst, data in pairs(ActiveAirdrops) do
        if not inst or not inst.Parent then
            ActiveAirdrops[inst] = nil
        else
            local newPos = extractWorldPosition(inst)
            if newPos then
                data.Position = newPos
            end
            count = count + 1
            local d = getDistanceFromPlayer(data.Position)
            if d and (not nearestDist or d < nearestDist) then
                nearestDist = d
            end
        end
    end

    for _, obj in ipairs(Workspace:GetDescendants()) do
        if matchesAirdropName(obj.Name) and not ActiveAirdrops[obj] then
            registerAirdropCandidate(obj)
            if ActiveAirdrops[obj] then
                count = count + 1
                local d = getDistanceFromPlayer(ActiveAirdrops[obj].Position)
                if d and (not nearestDist or d < nearestDist) then
                    nearestDist = d
                end
            end
        end
    end

    if AirdropStatusCallback then
        if count == 0 then
            AirdropStatusCallback("Scanning Workspace for active Airdrops...")
        else
            local dTxt = nearestDist and (" • Nearest: " .. tostring(nearestDist) .. "m") or ""
            AirdropStatusCallback(tostring(count) .. " Active Airdrop(s)" .. dTxt)
        end
    end
end

trackConn(Workspace.DescendantAdded:Connect(function(desc)
    if not IsUnloaded and matchesAirdropName(desc.Name) then
        task.defer(function()
            if not IsUnloaded then
                registerAirdropCandidate(desc)
            end
        end)
    end
end))

trackConn(Workspace.DescendantRemoving:Connect(function(desc)
    if ActiveAirdrops[desc] then
        ActiveAirdrops[desc] = nil
    end
end))

-- // MOVEMENT SYSTEM (SPEED HACK, INFINITE JUMP, ANTI-RAGDOLL) //
local OriginalWalkSpeed = nil
local OriginalJumpPower = nil
local OriginalJumpHeight = nil
local OriginalUseJumpPower = nil

local function captureHumanoidDefaults(hum)
    if not hum then
        return
    end
    if OriginalWalkSpeed == nil then OriginalWalkSpeed = hum.WalkSpeed end
    if OriginalJumpPower == nil then OriginalJumpPower = hum.JumpPower end
    if OriginalJumpHeight == nil then OriginalJumpHeight = hum.JumpHeight end
    if OriginalUseJumpPower == nil then OriginalUseJumpPower = hum.UseJumpPower end
end

local function restoreHumanoidDefaults(hum)
    if not hum then
        return
    end
    if OriginalWalkSpeed ~= nil then hum.WalkSpeed = OriginalWalkSpeed end
    if OriginalUseJumpPower ~= nil then hum.UseJumpPower = OriginalUseJumpPower end
    if OriginalJumpHeight ~= nil then hum.JumpHeight = OriginalJumpHeight end
    if OriginalJumpPower ~= nil then hum.JumpPower = OriginalJumpPower end
end

trackConn(UserInputService.JumpRequest:Connect(function()
    if IsUnloaded or not Config.InfiniteJumpEnabled then
        return
    end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health > 0 then
        if hum.SeatPart then
            pcall(function()
                hum.Sit = false
            end)
        end
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end))

trackConn(RunService.Heartbeat:Connect(function(dt)
    if IsUnloaded then
        return
    end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then
        return
    end

    captureHumanoidDefaults(hum)

    if Config.SpeedHackEnabled then
        if hum.WalkSpeed ~= Config.WalkSpeedValue then
            hum.WalkSpeed = Config.WalkSpeedValue
        end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp and not hum.SeatPart and hum.MoveDirection.Magnitude > 0.05 then
            local moveDir = Vector3.new(hum.MoveDirection.X, 0, hum.MoveDirection.Z)
            if moveDir.Magnitude > 0.001 then
                moveDir = moveDir.Unit
                local targetSpeed = Config.WalkSpeedValue
                local curVel = hrp.AssemblyLinearVelocity
                local horizVel = Vector3.new(curVel.X, 0, curVel.Z)
                if horizVel.Magnitude < targetSpeed * 0.92 then
                    local blended = horizVel:Lerp(moveDir * targetSpeed, math.clamp(dt * 14, 0, 1))
                    hrp.AssemblyLinearVelocity = Vector3.new(blended.X, curVel.Y, blended.Z)
                end
            end
        end
    elseif OriginalWalkSpeed ~= nil and hum.WalkSpeed ~= OriginalWalkSpeed then
        hum.WalkSpeed = OriginalWalkSpeed
    end

    if Config.AntiRagdoll then
        local state = hum:GetState()
        if state == Enum.HumanoidStateType.Physics
            or state == Enum.HumanoidStateType.Ragdoll
            or state == Enum.HumanoidStateType.FallingDown then
            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
        hum.PlatformStand = false
        for _, inst in ipairs(char:GetDescendants()) do
            if inst:IsA("BallSocketConstraint") then
                pcall(function()
                    inst.Enabled = false
                end)
            elseif inst:IsA("Motor6D") and not inst.Enabled then
                pcall(function()
                    inst.Enabled = true
                end)
            end
        end
    end
end))

-- // CUSTOM COOL-BLUE FULLBRIGHT, X-RAY & FPS BOOSTER //
local OriginalLighting = {
    ClockTime = Lighting.ClockTime,
    Brightness = Lighting.Brightness,
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    ColorShift_Top = Lighting.ColorShift_Top,
    ColorShift_Bottom = Lighting.ColorShift_Bottom,
    FogColor = Lighting.FogColor,
    FogEnd = Lighting.FogEnd,
    FogStart = Lighting.FogStart,
    GlobalShadows = Lighting.GlobalShadows,
    EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
    EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
}

local CoolBlueTint = Lighting:FindFirstChild("Neptune_CoolBlueCC")
if not CoolBlueTint then
    CoolBlueTint = Instance.new("ColorCorrectionEffect")
    CoolBlueTint.Name = "Neptune_CoolBlueCC"
    CoolBlueTint.TintColor = Color3.fromRGB(165, 224, 255)
    CoolBlueTint.Saturation = 0.18
    CoolBlueTint.Contrast = 0.08
    CoolBlueTint.Brightness = 0.04
    CoolBlueTint.Enabled = false
    CoolBlueTint.Parent = Lighting
end

local FullbrightConn = nil
local function applyCoolBlueLighting()
    Lighting.GlobalShadows = false
    Lighting.Brightness = 2.2
    Lighting.ClockTime = 14
    Lighting.Ambient = Color3.fromRGB(95, 185, 255)
    Lighting.OutdoorAmbient = Color3.fromRGB(115, 205, 255)
    Lighting.ColorShift_Top = Color3.fromRGB(130, 215, 255)
    Lighting.ColorShift_Bottom = Color3.fromRGB(45, 115, 215)
    Lighting.EnvironmentDiffuseScale = 0.85
    Lighting.EnvironmentSpecularScale = 0.65
    if CoolBlueTint then
        CoolBlueTint.TintColor = Color3.fromRGB(165, 224, 255)
        CoolBlueTint.Saturation = 0.18
        CoolBlueTint.Contrast = 0.08
        CoolBlueTint.Brightness = 0.04
        CoolBlueTint.Enabled = true
    end
end

local lastFbEnforce = 0
local function setFullbright(enabled)
    Config.Fullbright = enabled and not IsUnloaded
    if FullbrightConn then
        FullbrightConn:Disconnect()
        FullbrightConn = nil
    end

    if Config.Fullbright then
        applyCoolBlueLighting()
        lastFbEnforce = os.clock()
        FullbrightConn = trackConn(RunService.Heartbeat:Connect(function()
            if IsUnloaded or not Config.Fullbright then
                return
            end
            local now = os.clock()
            if now - lastFbEnforce >= 0.35 then
                lastFbEnforce = now
                applyCoolBlueLighting()
            end
        end))
    else
        if CoolBlueTint then
            CoolBlueTint.Enabled = false
        end
        Lighting.GlobalShadows = OriginalLighting.GlobalShadows
        Lighting.Brightness = OriginalLighting.Brightness
        Lighting.ClockTime = OriginalLighting.ClockTime
        Lighting.Ambient = OriginalLighting.Ambient
        Lighting.OutdoorAmbient = OriginalLighting.OutdoorAmbient
        Lighting.ColorShift_Top = OriginalLighting.ColorShift_Top
        Lighting.ColorShift_Bottom = OriginalLighting.ColorShift_Bottom
        Lighting.EnvironmentDiffuseScale = OriginalLighting.EnvironmentDiffuseScale
        Lighting.EnvironmentSpecularScale = OriginalLighting.EnvironmentSpecularScale
    end
end

local FpsSavedParts = {}
local FpsSavedEffects = {}
local FpsDescConn = nil

local function isNeptunePart(inst)
    local n = inst.Name
    return n == "NeptunePlanet" or n == "NeptuneAtmosphere" or n == "NeptuneRing"
end

local function applyFpsBoostToInstance(inst)
    if inst:IsA("BasePart") and not isNeptunePart(inst) then
        if FpsSavedParts[inst] == nil then
            FpsSavedParts[inst] = {
                Material = inst.Material,
                CastShadow = inst.CastShadow,
                Reflectance = inst.Reflectance,
            }
        end
        pcall(function()
            inst.CastShadow = false
            inst.Reflectance = 0
            if inst.Material ~= Enum.Material.Neon and inst.Material ~= Enum.Material.ForceField then
                inst.Material = Enum.Material.SmoothPlastic
            end
        end)
    elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles") then
        if FpsSavedEffects[inst] == nil then
            FpsSavedEffects[inst] = inst.Enabled
        end
        pcall(function()
            inst.Enabled = false
        end)
    elseif inst:IsA("PostEffect") and inst ~= CoolBlueTint then
        if FpsSavedEffects[inst] == nil then
            FpsSavedEffects[inst] = inst.Enabled
        end
        pcall(function()
            inst.Enabled = false
        end)
    end
end

local function setFpsBooster(enabled)
    Config.FpsBooster = enabled and not IsUnloaded
    if FpsDescConn then
        FpsDescConn:Disconnect()
        FpsDescConn = nil
    end

    if Config.FpsBooster then
        pcall(function()
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        end)
        for _, obj in ipairs(Workspace:GetDescendants()) do
            applyFpsBoostToInstance(obj)
        end
        for _, obj in ipairs(Lighting:GetChildren()) do
            if obj:IsA("PostEffect") and obj ~= CoolBlueTint then
                applyFpsBoostToInstance(obj)
            end
        end
        FpsDescConn = trackConn(Workspace.DescendantAdded:Connect(function(desc)
            if IsUnloaded or not Config.FpsBooster then
                return
            end
            task.defer(function()
                if not IsUnloaded and Config.FpsBooster then
                    applyFpsBoostToInstance(desc)
                end
            end)
        end))
    else
        for part, data in pairs(FpsSavedParts) do
            if part and part.Parent then
                pcall(function()
                    part.Material = data.Material
                    part.CastShadow = data.CastShadow
                    part.Reflectance = data.Reflectance
                end)
            end
        end
        table.clear(FpsSavedParts)

        for eff, wasEnabled in pairs(FpsSavedEffects) do
            if eff and eff.Parent then
                pcall(function()
                    eff.Enabled = wasEnabled
                end)
            end
        end
        table.clear(FpsSavedEffects)
    end
end

local XRaySavedTransparency = {}

local function isPlayerCharacterPart(part)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr.Character and part:IsDescendantOf(plr.Character) then
            return true
        end
    end
    return false
end

local function applyXRayToPart(part, enabled)
    if not part:IsA("BasePart") or isNeptunePart(part) or isPlayerCharacterPart(part) then
        return
    end
    if enabled and not IsUnloaded then
        if XRaySavedTransparency[part] == nil then
            XRaySavedTransparency[part] = part.LocalTransparencyModifier
        end
        part.LocalTransparencyModifier = math.max(XRaySavedTransparency[part], Config.XRayTransparency)
    elseif XRaySavedTransparency[part] ~= nil then
        part.LocalTransparencyModifier = XRaySavedTransparency[part]
        XRaySavedTransparency[part] = nil
    end
end

local function setXRay(enabled)
    Config.XRay = enabled and not IsUnloaded
    for _, obj in ipairs(Workspace:GetDescendants()) do
        applyXRayToPart(obj, Config.XRay)
    end
    if not Config.XRay then
        table.clear(XRaySavedTransparency)
    end
end

trackConn(Workspace.DescendantAdded:Connect(function(desc)
    if not IsUnloaded and Config.XRay and desc:IsA("BasePart") then
        task.defer(function()
            if not IsUnloaded and Config.XRay then
                applyXRayToPart(desc, true)
            end
        end)
    end
end))

-- // OPTIMIZED SPACE SKYBOX + NEPTUNE OVERHEAD //
local OriginalSky = Lighting:FindFirstChildOfClass("Sky")
if OriginalSky then
    OriginalSky = OriginalSky:Clone()
end

local DisabledClouds = {}
local SpaceFolder = nil
local NeptuneSkyObj = nil
local NeptuneSpinConn = nil

local function setDefaultCloudsEnabled(enabled)
    if not enabled then
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("Clouds") then
                if DisabledClouds[obj] == nil then
                    DisabledClouds[obj] = obj.Enabled
                end
                pcall(function()
                    obj.Enabled = false
                end)
            end
        end
        for _, obj in ipairs(Lighting:GetDescendants()) do
            if obj:IsA("Clouds") then
                if DisabledClouds[obj] == nil then
                    DisabledClouds[obj] = obj.Enabled
                end
                pcall(function()
                    obj.Enabled = false
                end)
            end
        end
    else
        for cloudObj, wasEnabled in pairs(DisabledClouds) do
            if cloudObj and cloudObj.Parent then
                pcall(function()
                    cloudObj.Enabled = wasEnabled
                end)
            end
        end
        table.clear(DisabledClouds)
    end
end

local function cleanupNeptuneVisualsOnly()
    if NeptuneSpinConn then
        NeptuneSpinConn:Disconnect()
        NeptuneSpinConn = nil
    end
    if NeptuneSkyObj then
        pcall(function()
            NeptuneSkyObj:Destroy()
        end)
        NeptuneSkyObj = nil
    end
    if SpaceFolder then
        pcall(function()
            SpaceFolder:Destroy()
        end)
        SpaceFolder = nil
    end
    for _, v in ipairs(Lighting:GetChildren()) do
        if v:IsA("Sky") and v.Name == "NeptuneSpaceSky" then
            pcall(function()
                v:Destroy()
            end)
        end
    end
end

local function disableNeptuneSky()
    cleanupNeptuneVisualsOnly()
    setDefaultCloudsEnabled(true)
    if OriginalSky and not Lighting:FindFirstChildOfClass("Sky") then
        OriginalSky:Clone().Parent = Lighting
    end
    if not Config.Fullbright then
        Lighting.ClockTime = OriginalLighting.ClockTime
        Lighting.Brightness = OriginalLighting.Brightness
        Lighting.Ambient = OriginalLighting.Ambient
        Lighting.OutdoorAmbient = OriginalLighting.OutdoorAmbient
    end
    Lighting.FogColor = OriginalLighting.FogColor
    Lighting.FogEnd = OriginalLighting.FogEnd
    Lighting.GlobalShadows = OriginalLighting.GlobalShadows
end

local function enableNeptuneSky()
    if IsUnloaded then
        return
    end
    cleanupNeptuneVisualsOnly()
    setDefaultCloudsEnabled(false)

    for _, v in ipairs(Lighting:GetChildren()) do
        if v:IsA("Sky") then
            v:Destroy()
        end
    end

    local sky = Instance.new("Sky")
    sky.Name = "NeptuneSpaceSky"
    sky.SkyboxBk = "rbxassetid://159454299"
    sky.SkyboxDn = "rbxassetid://159454296"
    sky.SkyboxFt = "rbxassetid://159454293"
    sky.SkyboxLf = "rbxassetid://159454286"
    sky.SkyboxRt = "rbxassetid://159454300"
    sky.SkyboxUp = "rbxassetid://159454288"
    sky.StarCount = 1800
    sky.SunAngularSize = 0
    sky.MoonAngularSize = 0
    sky.CelestialBodiesShown = false
    sky.Parent = Lighting
    NeptuneSkyObj = sky

    if not Config.Fullbright then
        Lighting.ClockTime = 0
        Lighting.Brightness = 1.6
        Lighting.Ambient = Color3.fromRGB(28, 48, 88)
        Lighting.OutdoorAmbient = Color3.fromRGB(36, 64, 118)
    end
    Lighting.FogColor = Color3.fromRGB(8, 14, 30)
    Lighting.FogEnd = 2500

    local folder = Instance.new("Folder")
    folder.Name = "Neptune_NeptuneVisual"
    folder.Parent = Workspace
    SpaceFolder = folder

    local planet = Instance.new("Part")
    planet.Name = "NeptunePlanet"
    planet.Shape = Enum.PartType.Ball
    planet.Size = Vector3.new(230, 230, 230)
    planet.Material = Enum.Material.SmoothPlastic
    planet.Color = Color3.fromRGB(36, 114, 235)
    planet.Anchored = true
    planet.CanCollide = false
    planet.CanTouch = false
    planet.CanQuery = false
    planet.CastShadow = false
    planet.Parent = folder

    local atmosphere = Instance.new("Part")
    atmosphere.Name = "NeptuneAtmosphere"
    atmosphere.Shape = Enum.PartType.Ball
    atmosphere.Size = Vector3.new(244, 244, 244)
    atmosphere.Material = Enum.Material.ForceField
    atmosphere.Color = Color3.fromRGB(96, 205, 255)
    atmosphere.Transparency = 0.42
    atmosphere.Anchored = true
    atmosphere.CanCollide = false
    atmosphere.CanTouch = false
    atmosphere.CanQuery = false
    atmosphere.CastShadow = false
    atmosphere.Parent = folder

    local ring = Instance.new("Part")
    ring.Name = "NeptuneRing"
    ring.Shape = Enum.PartType.Cylinder
    ring.Size = Vector3.new(1.5, 390, 390)
    ring.Material = Enum.Material.ForceField
    ring.Color = Color3.fromRGB(125, 211, 252)
    ring.Transparency = 0.6
    ring.Anchored = true
    ring.CanCollide = false
    ring.CanTouch = false
    ring.CanQuery = false
    ring.CastShadow = false
    ring.Parent = folder

    local angle = 0
    local accum = 0
    local skyOffset = Vector3.new(0, 620, -480)
    NeptuneSpinConn = RunService.RenderStepped:Connect(function(dt)
        if IsUnloaded or not Config.NeptuneSky or not folder.Parent then
            return
        end
        accum = accum + dt
        if accum < 0.033 then
            return
        end
        local stepDt = accum
        accum = 0

        local cam = Workspace.CurrentCamera
        if not cam then
            return
        end
        angle = (angle + stepDt * 4.5) % 360
        local skyPos = cam.CFrame.Position + skyOffset
        local planetCf = CFrame.new(skyPos) * CFrame.Angles(math.rad(18), math.rad(angle), math.rad(-22))
        planet.CFrame = planetCf
        atmosphere.CFrame = planetCf
        ring.CFrame = CFrame.new(skyPos) * CFrame.Angles(math.rad(18), math.rad(angle * 0.5), math.rad(68))
    end)
end

-- // AIMBOT + AIRDROP NPC AIMBOT + WALL CHECK + FOV CIRCLE //
local hasDrawing = false
if typeof(Drawing) == "table" or typeof(Drawing) == "userdata" then
    local okDraw = pcall(function()
        if typeof(Drawing.new) == "function" then
            local t = Drawing.new("Line")
            if t and t.Remove then
                t:Remove()
            end
            hasDrawing = true
        end
    end)
    if not okDraw then
        hasDrawing = false
    end
end

local fovCircle = nil
if hasDrawing then
    pcall(function()
        fovCircle = Drawing.new("Circle")
        fovCircle.Thickness = 1.6
        fovCircle.NumSides = 56
        fovCircle.Filled = false
        fovCircle.Color = Theme.Accent
        fovCircle.Visible = false
    end)
end

local function formatAimKeyName(bind)
    if typeof(bind) == "EnumItem" then
        if bind == Enum.UserInputType.MouseButton2 then
            return "RMB"
        elseif bind == Enum.UserInputType.MouseButton1 then
            return "LMB"
        end
        return bind.Name
    end
    return tostring(bind)
end

local function isHoldingAimKey()
    local bind = Config.AimbotKey
    if typeof(bind) ~= "EnumItem" then
        return false
    end
    if bind.EnumType == Enum.UserInputType then
        return UserInputService:IsMouseButtonPressed(bind)
    elseif bind.EnumType == Enum.KeyCode then
        return UserInputService:IsKeyDown(bind)
    end
    return false
end

local sharedRayParams = RaycastParams.new()
sharedRayParams.FilterType = Enum.RaycastFilterType.Exclude
sharedRayParams.IgnoreWater = true

local function hasLineOfSight(cam, targetPart, targetCharacter)
    if not Config.AimbotWallCheck then
        return true
    end

    local origin = cam.CFrame.Position
    local direction = targetPart.Position - origin
    local distance = direction.Magnitude
    if distance <= 0.01 then
        return true
    end

    local ignoreList = {}
    if LocalPlayer.Character then
        table.insert(ignoreList, LocalPlayer.Character)
    end
    if SpaceFolder then
        table.insert(ignoreList, SpaceFolder)
    end
    sharedRayParams.FilterDescendantsInstances = ignoreList

    local result = Workspace:Raycast(origin, direction.Unit * distance, sharedRayParams)
    if not result then
        return true
    end
    if targetCharacter and result.Instance:IsDescendantOf(targetCharacter) then
        return true
    end
    if not result.Instance.CanCollide and result.Instance.Transparency >= 0.85 then
        return true
    end
    return false
end

local function isNearAnyAirdrop(pos, radius)
    for _, drop in pairs(ActiveAirdrops) do
        if drop.Position and (pos - drop.Position).Magnitude <= radius then
            return true
        end
    end
    return false
end

local function getClosestTargetInFov()
    local cam = Workspace.CurrentCamera
    if not cam then
        return nil
    end

    local vp = cam.ViewportSize
    local centerX, centerY = vp.X * 0.5, vp.Y * 0.5
    local bestPart = nil
    local bestDistSq = Config.AimbotFov * Config.AimbotFov
    local playerChars = {}

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr.Character then
            playerChars[plr.Character] = true
        end
        if plr ~= LocalPlayer and plr.Character then
            local sameTeam = Config.AimbotTeamCheck and LocalPlayer.Team and plr.Team and (LocalPlayer.Team == plr.Team)
            if not sameTeam then
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                local part = plr.Character:FindFirstChild(Config.AimbotPart) or plr.Character:FindFirstChild("HumanoidRootPart")
                if hum and hum.Health > 0 and part then
                    local screenPos, onScreen = cam:WorldToViewportPoint(part.Position)
                    if onScreen and screenPos.Z > 0 then
                        local dx = screenPos.X - centerX
                        local dy = screenPos.Y - centerY
                        local dSq = dx * dx + dy * dy
                        if dSq <= bestDistSq and hasLineOfSight(cam, part, plr.Character) then
                            bestDistSq = dSq
                            bestPart = part
                        end
                    end
                end
            end
        end
    end

    if Config.AirdropNpcAimbot and next(ActiveAirdrops) ~= nil then
        for _, desc in ipairs(Workspace:GetDescendants()) do
            if desc:IsA("Humanoid") and desc.Health > 0 then
                local model = desc.Parent
                if model and model:IsA("Model") and not playerChars[model] then
                    local part = model:FindFirstChild(Config.AimbotPart)
                        or model:FindFirstChild("HumanoidRootPart")
                        or desc.RootPart
                    if part and part:IsA("BasePart") and not part.Anchored and isNearAnyAirdrop(part.Position, Config.AirdropNpcRadius) then
                        local screenPos, onScreen = cam:WorldToViewportPoint(part.Position)
                        if onScreen and screenPos.Z > 0 then
                            local dx = screenPos.X - centerX
                            local dy = screenPos.Y - centerY
                            local dSq = dx * dx + dy * dy
                            if dSq <= bestDistSq and hasLineOfSight(cam, part, model) then
                                bestDistSq = dSq
                                bestPart = part
                            end
                        end
                    end
                end
            end
        end
    end

    return bestPart
end

-- // AIRDROP 3D BILLBOARD ESP //
local AirdropBillboards = {}

local function clearAirdropBillboards()
    for dropInst, bb in pairs(AirdropBillboards) do
        if bb and bb.Parent then
            pcall(function()
                bb:Destroy()
            end)
        end
        AirdropBillboards[dropInst] = nil
    end
end

local function updateAirdropBillboards()
    if IsUnloaded or not Config.AirdropEspEnabled then
        clearAirdropBillboards()
        return
    end

    local aliveMap = {}
    for dropInst, data in pairs(ActiveAirdrops) do
        if dropInst and dropInst.Parent and data.Position then
            aliveMap[dropInst] = true
            local bb = AirdropBillboards[dropInst]
            local anchorPart = dropInst:IsA("BasePart") and dropInst
                or (dropInst:IsA("Model") and (dropInst.PrimaryPart or dropInst:FindFirstChildWhichIsA("BasePart", true)))
                or nil

            if anchorPart then
                if not bb or not bb.Parent then
                    bb = Instance.new("BillboardGui")
                    bb.Name = "Neptune_AirdropTag"
                    bb.Size = UDim2.fromOffset(176, 38)
                    bb.StudsOffset = Vector3.new(0, 5, 0)
                    bb.AlwaysOnTop = true
                    bb.MaxDistance = Config.AirdropScanRadius
                    bb.Adornee = anchorPart
                    bb.Parent = GUI_PARENT

                    local bg = Instance.new("Frame")
                    bg.Size = UDim2.fromScale(1, 1)
                    bg.BackgroundColor3 = Theme.BgPanel
                    bg.BackgroundTransparency = 0.16
                    bg.BorderSizePixel = 0
                    bg.Parent = bb
                    Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 8)

                    local st = Instance.new("UIStroke")
                    st.Color = Theme.Warning
                    st.Thickness = 1.25
                    st.Parent = bg

                    local lbl = Instance.new("TextLabel")
                    lbl.Name = "TagText"
                    lbl.BackgroundTransparency = 1
                    lbl.Size = UDim2.fromScale(1, 1)
                    lbl.Font = Enum.Font.GothamBold
                    lbl.TextColor3 = Theme.Warning
                    lbl.TextSize = 11
                    lbl.Parent = bg

                    AirdropBillboards[dropInst] = bb
                end

                local lbl = bb:FindFirstChildWhichIsA("Frame", true)
                lbl = lbl and lbl:FindFirstChild("TagText")
                if lbl then
                    local dist = getDistanceFromPlayer(data.Position)
                    local dStr = dist and (" [" .. tostring(dist) .. "m]") or ""
                    lbl.Text = "AIRDROP" .. dStr
                end
            end
        end
    end

    for dropInst, bb in pairs(AirdropBillboards) do
        if not aliveMap[dropInst] then
            if bb and bb.Parent then
                pcall(function()
                    bb:Destroy()
                end)
            end
            AirdropBillboards[dropInst] = nil
        end
    end
end

local lastDropScan = 0
trackConn(RunService.Heartbeat:Connect(function()
    if IsUnloaded then
        return
    end
    local now = os.clock()
    if now - lastDropScan >= 1.5 then
        lastDropScan = now
        refreshAirdrops()
        updateAirdropBillboards()
    end
end))

-- // CUSTOMIZABLE ESP SYSTEM //
local EspObjects = {}

local function removeEsp(player)
    local entry = EspObjects[player]
    if not entry then
        return
    end
    for _, obj in pairs(entry) do
        if typeof(obj) == "Instance" then
            pcall(function()
                obj:Destroy()
            end)
        elseif obj and typeof(obj.Remove) == "function" then
            pcall(function()
                obj:Remove()
            end)
        end
    end
    EspObjects[player] = nil
end

local function createEsp(player)
    removeEsp(player)
    if not hasDrawing then
        local hl = Instance.new("Highlight")
        hl.Name = "Neptune_ESP"
        hl.FillTransparency = 0.65
        hl.OutlineTransparency = 0
        hl.FillColor = Config.EspColor
        hl.OutlineColor = Config.EspColor
        EspObjects[player] = { Highlight = hl }
        return
    end

    local okBox, box = pcall(function() return Drawing.new("Square") end)
    local okName, nameTag = pcall(function() return Drawing.new("Text") end)
    local okHBg, healthBg = pcall(function() return Drawing.new("Line") end)
    local okHBar, healthBar = pcall(function() return Drawing.new("Line") end)
    local okTracer, tracer = pcall(function() return Drawing.new("Line") end)

    if not (okBox and okName and okHBg and okHBar and okTracer and box and nameTag and healthBg and healthBar and tracer) then
        hasDrawing = false
        createEsp(player)
        return
    end

    box.Thickness = 1.6
    box.Filled = false
    box.Visible = false

    nameTag.Size = 14
    nameTag.Center = true
    nameTag.Outline = true
    nameTag.Font = 2
    nameTag.Visible = false

    healthBg.Thickness = 3
    healthBg.Color = Color3.fromRGB(10, 15, 25)
    healthBg.Visible = false

    healthBar.Thickness = 1.8
    healthBar.Visible = false

    tracer.Thickness = 1.2
    tracer.Visible = false

    EspObjects[player] = {
        Box = box,
        Name = nameTag,
        HealthBg = healthBg,
        HealthBar = healthBar,
        Tracer = tracer,
    }
end

trackConn(Players.PlayerRemoving:Connect(removeEsp))

trackConn(RunService.RenderStepped:Connect(function()
    if IsUnloaded then
        return
    end
    local cam = Workspace.CurrentCamera
    if not cam then
        return
    end

    local vp = cam.ViewportSize
    local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)

    if fovCircle then
        pcall(function()
            fovCircle.Visible = Config.AimbotEnabled and Config.ShowFovCircle
            fovCircle.Radius = Config.AimbotFov
            fovCircle.Position = center
        end)
    end

    if Config.AimbotEnabled and isHoldingAimKey() then
        local targetPart = getClosestTargetInFov()
        if targetPart then
            local desiredCf = CFrame.new(cam.CFrame.Position, targetPart.Position)
            cam.CFrame = cam.CFrame:Lerp(desiredCf, math.clamp(Config.AimbotSmoothness, 0.02, 1))
        end
    end

    if not Config.EspEnabled then
        for _, entry in pairs(EspObjects) do
            if entry.Highlight then
                entry.Highlight.Parent = nil
            else
                entry.Box.Visible = false
                entry.Name.Visible = false
                entry.HealthBg.Visible = false
                entry.HealthBar.Visible = false
                entry.Tracer.Visible = false
            end
        end
        return
    end

    local camPos = cam.CFrame.Position
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            if not EspObjects[plr] then
                createEsp(plr)
            end
            local entry = EspObjects[plr]
            local char = plr.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local sameTeam = Config.EspTeamCheck and LocalPlayer.Team and plr.Team and (LocalPlayer.Team == plr.Team)

            local valid = char and hrp and hum and hum.Health > 0 and not sameTeam
            local dist = valid and (hrp.Position - camPos).Magnitude or math.huge
            if dist > Config.EspMaxDist then
                valid = false
            end

            if not hasDrawing then
                local hl = entry and entry.Highlight
                if hl then
                    if valid then
                        hl.Adornee = char
                        hl.FillColor = Config.EspColor
                        hl.OutlineColor = Config.EspColor
                        hl.Parent = GUI_PARENT
                    else
                        hl.Parent = nil
                    end
                end
            else
                if not valid then
                    entry.Box.Visible = false
                    entry.Name.Visible = false
                    entry.HealthBg.Visible = false
                    entry.HealthBar.Visible = false
                    entry.Tracer.Visible = false
                else
                    local rootPos, onScreen = cam:WorldToViewportPoint(hrp.Position)
                    if not onScreen then
                        entry.Box.Visible = false
                        entry.Name.Visible = false
                        entry.HealthBg.Visible = false
                        entry.HealthBar.Visible = false
                        entry.Tracer.Visible = false
                    else
                        local topPos = cam:WorldToViewportPoint(hrp.Position + Vector3.new(0, 3, 0))
                        local botPos = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.2, 0))
                        local height = math.abs(botPos.Y - topPos.Y)
                        local width = height * 0.58
                        local x = rootPos.X - width * 0.5
                        local y = topPos.Y

                        entry.Box.Visible = Config.EspBoxes
                        entry.Box.Size = Vector2.new(width, height)
                        entry.Box.Position = Vector2.new(x, y)
                        entry.Box.Color = Config.EspColor

                        entry.Name.Visible = Config.EspNames or Config.EspDistance
                        local labelParts = {}
                        if Config.EspNames then
                            table.insert(labelParts, plr.DisplayName)
                        end
                        if Config.EspDistance then
                            table.insert(labelParts, string.format("[%dm]", math.floor(dist)))
                        end
                        entry.Name.Text = table.concat(labelParts, " ")
                        entry.Name.Position = Vector2.new(rootPos.X, y - 16)
                        entry.Name.Color = Config.EspColor

                        local hpFrac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                        entry.HealthBg.Visible = Config.EspHealth
                        entry.HealthBar.Visible = Config.EspHealth
                        entry.HealthBg.From = Vector2.new(x - 5, y + height)
                        entry.HealthBg.To = Vector2.new(x - 5, y)
                        entry.HealthBar.From = Vector2.new(x - 5, y + height)
                        entry.HealthBar.To = Vector2.new(x - 5, y + height - (height * hpFrac))
                        entry.HealthBar.Color = Color3.fromRGB(
                            math.floor(255 * (1 - hpFrac)),
                            math.floor(235 * hpFrac),
                            110
                        )

                        entry.Tracer.Visible = Config.EspTracers
                        entry.Tracer.From = Vector2.new(center.X, vp.Y)
                        entry.Tracer.To = Vector2.new(rootPos.X, botPos.Y)
                        entry.Tracer.Color = Config.EspColor
                    end
                end
            end
        end
    end
end))

-- // £1000 CLASS NEPTUNE UI CONSTRUCTION (LARGER 770x520 LAYOUT) //
local UI_WIDTH = 770
local UI_HEIGHT = 520

local DropShadow = Instance.new("ImageLabel")
DropShadow.Name = "OuterGlow"
DropShadow.BackgroundTransparency = 1
DropShadow.AnchorPoint = Vector2.new(0.5, 0.5)
DropShadow.Position = UDim2.fromScale(0.5, 0.5)
DropShadow.Size = UDim2.fromOffset(UI_WIDTH + 36, UI_HEIGHT + 36)
DropShadow.Image = "rbxassetid://6014261993"
DropShadow.ImageColor3 = Color3.fromRGB(14, 116, 224)
DropShadow.ImageTransparency = 0.55
DropShadow.ScaleType = Enum.ScaleType.Slice
DropShadow.SliceCenter = Rect.new(49, 49, 450, 450)
DropShadow.Parent = ScreenGui

local Main = Instance.new("Frame")
Main.Name = "MainFrame"
Main.AnchorPoint = Vector2.new(0.5, 0.5)
Main.Position = UDim2.fromScale(0.5, 0.5)
Main.Size = UDim2.fromOffset(UI_WIDTH, UI_HEIGHT)
Main.BackgroundColor3 = Theme.BgDark
Main.BorderSizePixel = 0
Main.Parent = ScreenGui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 18)

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Theme.Border
MainStroke.Thickness = 1.65
MainStroke.Transparency = 0.1
MainStroke.Parent = Main

local MainStrokeGrad = Instance.new("UIGradient")
MainStrokeGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Theme.AccentSoft),
    ColorSequenceKeypoint.new(0.45, Theme.Border),
    ColorSequenceKeypoint.new(1, Theme.AccentDeep),
})
MainStrokeGrad.Rotation = 35
MainStrokeGrad.Parent = MainStroke

local MainGrad = Instance.new("UIGradient")
MainGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(14, 29, 62)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(8, 16, 34)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(4, 9, 20)),
})
MainGrad.Rotation = 135
MainGrad.Parent = Main

local function syncOuterShadow()
    DropShadow.Visible = Main.Visible
    DropShadow.Position = Main.Position
end

trackConn(Main:GetPropertyChangedSignal("Visible"):Connect(syncOuterShadow))
trackConn(Main:GetPropertyChangedSignal("Position"):Connect(syncOuterShadow))

local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 68)
Header.BackgroundColor3 = Theme.BgPanel
Header.BackgroundTransparency = 0.14
Header.BorderSizePixel = 0
Header.Parent = Main
Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 18)

local HeaderFix = Instance.new("Frame")
HeaderFix.Position = UDim2.new(0, 0, 1, -16)
HeaderFix.Size = UDim2.new(1, 0, 0, 16)
HeaderFix.BackgroundColor3 = Theme.BgPanel
HeaderFix.BackgroundTransparency = 0.14
HeaderFix.BorderSizePixel = 0
HeaderFix.Parent = Header

local AccentBar = Instance.new("Frame")
AccentBar.Position = UDim2.new(0, 18, 1, -2)
AccentBar.Size = UDim2.new(1, -36, 0, 2)
AccentBar.BackgroundColor3 = Theme.Accent
AccentBar.BorderSizePixel = 0
AccentBar.Parent = Header

local AccentGrad = Instance.new("UIGradient")
AccentGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Theme.AccentDeep),
    ColorSequenceKeypoint.new(0.5, Theme.Accent),
    ColorSequenceKeypoint.new(1, Theme.AccentBright),
})
AccentGrad.Parent = AccentBar

local EmblemBox = Instance.new("Frame")
EmblemBox.Position = UDim2.fromOffset(18, 15)
EmblemBox.Size = UDim2.fromOffset(38, 38)
EmblemBox.BackgroundColor3 = Theme.BgCardAlt
EmblemBox.BorderSizePixel = 0
EmblemBox.Parent = Header
Instance.new("UICorner", EmblemBox).CornerRadius = UDim.new(0, 10)

local EmblemStroke = Instance.new("UIStroke")
EmblemStroke.Color = Theme.Accent
EmblemStroke.Thickness = 1.2
EmblemStroke.Transparency = 0.3
EmblemStroke.Parent = EmblemBox

local EmblemTxt = Instance.new("TextLabel")
EmblemTxt.BackgroundTransparency = 1
EmblemTxt.Size = UDim2.fromScale(1, 1)
EmblemTxt.Font = Enum.Font.GothamBlack
EmblemTxt.Text = "N3"
EmblemTxt.TextColor3 = Theme.AccentBright
EmblemTxt.TextSize = 15
EmblemTxt.Parent = EmblemBox

local TitleLbl = Instance.new("TextLabel")
TitleLbl.BackgroundTransparency = 1
TitleLbl.Position = UDim2.fromOffset(66, 12)
TitleLbl.Size = UDim2.fromOffset(250, 25)
TitleLbl.Font = Enum.Font.GothamBlack
TitleLbl.Text = "NEPTUNE HUB"
TitleLbl.TextColor3 = Theme.TextPrimary
TitleLbl.TextSize = 21
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.Parent = Header

local SubLbl = Instance.new("TextLabel")
SubLbl.BackgroundTransparency = 1
SubLbl.Position = UDim2.fromOffset(66, 38)
SubLbl.Size = UDim2.fromOffset(310, 18)
SubLbl.Font = Enum.Font.GothamMedium
SubLbl.Text = "KEYBIND: [K]  •  DRAG HEADER  •  770x520"
SubLbl.TextColor3 = Theme.TextMuted
SubLbl.TextSize = 11
SubLbl.TextXAlignment = Enum.TextXAlignment.Left
SubLbl.Parent = Header

local NowPlayingBadge = Instance.new("Frame")
NowPlayingBadge.Position = UDim2.new(1, -278, 0.5, -16)
NowPlayingBadge.Size = UDim2.fromOffset(224, 32)
NowPlayingBadge.BackgroundColor3 = Theme.BgCard
NowPlayingBadge.BorderSizePixel = 0
NowPlayingBadge.Parent = Header
Instance.new("UICorner", NowPlayingBadge).CornerRadius = UDim.new(0, 9)

local BadgeStroke = Instance.new("UIStroke")
BadgeStroke.Color = Theme.Border
BadgeStroke.Thickness = 1
BadgeStroke.Transparency = 0.35
BadgeStroke.Parent = NowPlayingBadge

local NowPlayingTxt = Instance.new("TextLabel")
NowPlayingTxt.BackgroundTransparency = 1
NowPlayingTxt.Size = UDim2.fromScale(1, 1)
NowPlayingTxt.Font = Enum.Font.GothamMedium
NowPlayingTxt.Text = "♪  i n j u r y - Cight"
NowPlayingTxt.TextColor3 = Theme.AccentSoft
NowPlayingTxt.TextSize = 11
NowPlayingTxt.Parent = NowPlayingBadge
attachHoverHighlight(NowPlayingBadge, BadgeStroke, Theme.BgCard, Theme.BgHover, Theme.Border, Theme.Accent, 0, 0)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Position = UDim2.new(1, -46, 0.5, -16)
CloseBtn.Size = UDim2.fromOffset(32, 32)
CloseBtn.BackgroundColor3 = Theme.BgCard
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.Text = "—"
CloseBtn.TextColor3 = Theme.TextPrimary
CloseBtn.TextSize = 14
CloseBtn.Parent = Header
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 9)

local CloseStroke = Instance.new("UIStroke")
CloseStroke.Color = Theme.Border
CloseStroke.Thickness = 1
CloseStroke.Transparency = 0.35
CloseStroke.Parent = CloseBtn
attachHoverHighlight(CloseBtn, CloseStroke, Theme.BgCard, Theme.BgHover, Theme.Border, Theme.Accent, 0, 0)

do
    local dragging, dragInput, dragStart, startPos
    trackConn(Header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = Main.Position
            trackConn(input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end))
        end
    end))
    trackConn(Header.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement then
            dragInput = input
        end
    end))
    trackConn(UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
end

local Sidebar = Instance.new("Frame")
Sidebar.Position = UDim2.fromOffset(18, 84)
Sidebar.Size = UDim2.new(0, 192, 1, -102)
Sidebar.BackgroundColor3 = Theme.BgPanel
Sidebar.BackgroundTransparency = 0.2
Sidebar.BorderSizePixel = 0
Sidebar.Parent = Main
Instance.new("UICorner", Sidebar).CornerRadius = UDim.new(0, 14)

local SideStroke = Instance.new("UIStroke")
SideStroke.Color = Theme.BorderSubtle
SideStroke.Thickness = 1
SideStroke.Transparency = 0.25
SideStroke.Parent = Sidebar

local SideLayout = Instance.new("UIListLayout")
SideLayout.Padding = UDim.new(0, 7)
SideLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
SideLayout.Parent = Sidebar

local SidePad = Instance.new("UIPadding")
SidePad.PaddingTop = UDim.new(0, 12)
SidePad.PaddingLeft = UDim.new(0, 10)
SidePad.PaddingRight = UDim.new(0, 10)
SidePad.Parent = Sidebar

-- Right Side: Quick Navigation Search Bar + Page Holder
local NavBar = Instance.new("Frame")
NavBar.Position = UDim2.fromOffset(222, 84)
NavBar.Size = UDim2.new(1, -240, 0, 38)
NavBar.BackgroundColor3 = Theme.BgPanel
NavBar.BackgroundTransparency = 0.18
NavBar.BorderSizePixel = 0
NavBar.Parent = Main
Instance.new("UICorner", NavBar).CornerRadius = UDim.new(0, 11)

local NavStroke = Instance.new("UIStroke")
NavStroke.Color = Theme.BorderSubtle
NavStroke.Thickness = 1
NavStroke.Transparency = 0.3
NavStroke.Parent = NavBar

local SearchIcon = Instance.new("TextLabel")
SearchIcon.BackgroundTransparency = 1
SearchIcon.Position = UDim2.fromOffset(12, 0)
SearchIcon.Size = UDim2.fromOffset(22, 38)
SearchIcon.Font = Enum.Font.GothamBold
SearchIcon.Text = "/"
SearchIcon.TextColor3 = Theme.Accent
SearchIcon.TextSize = 15
SearchIcon.Parent = NavBar

local SearchBox = Instance.new("TextBox")
SearchBox.BackgroundTransparency = 1
SearchBox.Position = UDim2.fromOffset(36, 0)
SearchBox.Size = UDim2.new(1, -96, 1, 0)
SearchBox.Font = Enum.Font.GothamMedium
SearchBox.PlaceholderText = "Quick filter hacks or settings in current tab..."
SearchBox.PlaceholderColor3 = Theme.TextDim
SearchBox.Text = ""
SearchBox.TextColor3 = Theme.TextPrimary
SearchBox.TextSize = 12
SearchBox.TextXAlignment = Enum.TextXAlignment.Left
SearchBox.ClearTextOnFocus = false
SearchBox.Parent = NavBar

local ClearSearchBtn = Instance.new("TextButton")
ClearSearchBtn.Position = UDim2.new(1, -56, 0.5, -11)
ClearSearchBtn.Size = UDim2.fromOffset(46, 22)
ClearSearchBtn.BackgroundColor3 = Theme.BgCard
ClearSearchBtn.Font = Enum.Font.GothamBold
ClearSearchBtn.Text = "Clear"
ClearSearchBtn.TextColor3 = Theme.TextMuted
ClearSearchBtn.TextSize = 10
ClearSearchBtn.Parent = NavBar
Instance.new("UICorner", ClearSearchBtn).CornerRadius = UDim.new(0, 6)

local PageHolder = Instance.new("Frame")
PageHolder.Position = UDim2.fromOffset(222, 130)
PageHolder.Size = UDim2.new(1, -240, 1, -148)
PageHolder.BackgroundColor3 = Theme.BgPanel
PageHolder.BackgroundTransparency = 0.2
PageHolder.BorderSizePixel = 0
PageHolder.Parent = Main
Instance.new("UICorner", PageHolder).CornerRadius = UDim.new(0, 14)

local HolderStroke = Instance.new("UIStroke")
HolderStroke.Color = Theme.BorderSubtle
HolderStroke.Thickness = 1
HolderStroke.Transparency = 0.25
HolderStroke.Parent = PageHolder

local Tabs = {}
local TabPillIndicators = {}
local TabStrokes = {}
local Pages = {}
local PageSearchables = {} -- [page] = { { Frame = frame, Keywords = lowerStr } }
local ActiveTabName = "Combat"

local function applySearchFilterToPage(page, query)
    local entries = PageSearchables[page]
    if not entries then
        return
    end
    local q = string.lower(string.match(query or "", "^%s*(.-)%s*$") or "")
    for _, item in ipairs(entries) do
        if item.Frame and item.Frame.Parent then
            if q == "" then
                item.Frame.Visible = true
            else
                item.Frame.Visible = string.find(item.Keywords, q, 1, true) ~= nil
            end
        end
    end
end

local function registerSearchable(parent, frame, keywords)
    if not PageSearchables[parent] then
        PageSearchables[parent] = {}
    end
    table.insert(PageSearchables[parent], {
        Frame = frame,
        Keywords = string.lower(keywords or ""),
    })
end

SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
    local activePage = Pages[ActiveTabName]
    if activePage then
        applySearchFilterToPage(activePage, SearchBox.Text)
    end
end)

ClearSearchBtn.Activated:Connect(function()
    SearchBox.Text = ""
    local activePage = Pages[ActiveTabName]
    if activePage then
        applySearchFilterToPage(activePage, "")
    end
end)

local function selectTab(name)
    ActiveTabName = name
    for tName, tBtn in pairs(Tabs) do
        local active = (tName == name)
        local p = Pages[tName]
        p.Visible = active
        if active then
            applySearchFilterToPage(p, SearchBox.Text)
        end
        TweenService:Create(tBtn, TweenInfo.new(0.16), {
            BackgroundColor3 = active and Theme.BgCardAlt or Theme.BgCard,
            BackgroundTransparency = active and 0.06 or 0.62,
            TextColor3 = active and Theme.TextPrimary or Theme.TextMuted,
        }):Play()
        TweenService:Create(TabPillIndicators[tName], TweenInfo.new(0.16), {
            BackgroundTransparency = active and 0 or 1,
            Size = active and UDim2.fromOffset(4, 26) or UDim2.fromOffset(3, 18),
        }):Play()
        if TabStrokes[tName] then
            TweenService:Create(TabStrokes[tName], TweenInfo.new(0.16), {
                Color = active and Theme.Accent or Theme.BorderSubtle,
                Transparency = active and 0.25 or 0.65,
            }):Play()
        end
    end
end

local function createTab(name, tagText)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 44)
    btn.BackgroundColor3 = Theme.BgCard
    btn.BackgroundTransparency = 0.62
    btn.Font = Enum.Font.GothamBold
    btn.Text = "    " .. tagText .. "   " .. name
    btn.TextColor3 = Theme.TextMuted
    btn.TextSize = 13
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.AutoButtonColor = false
    btn.Parent = Sidebar
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)

    local tStroke = Instance.new("UIStroke")
    tStroke.Color = Theme.BorderSubtle
    tStroke.Thickness = 1
    tStroke.Transparency = 0.65
    tStroke.Parent = btn
    TabStrokes[name] = tStroke

    local indicator = Instance.new("Frame")
    indicator.Position = UDim2.fromOffset(6, 9)
    indicator.Size = UDim2.fromOffset(3, 18)
    indicator.BackgroundColor3 = Theme.Accent
    indicator.BackgroundTransparency = 1
    indicator.BorderSizePixel = 0
    indicator.Parent = btn
    Instance.new("UICorner", indicator).CornerRadius = UDim.new(1, 0)

    local page = Instance.new("ScrollingFrame")
    page.Name = name .. "Page"
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 5
    page.ScrollBarImageColor3 = Theme.Accent
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.Visible = false
    page.Parent = PageHolder

    local pLayout = Instance.new("UIListLayout")
    pLayout.Padding = UDim.new(0, 9)
    pLayout.Parent = page

    local pPad = Instance.new("UIPadding")
    pPad.PaddingTop = UDim.new(0, 12)
    pPad.PaddingBottom = UDim.new(0, 14)
    pPad.PaddingLeft = UDim.new(0, 12)
    pPad.PaddingRight = UDim.new(0, 12)
    pPad.Parent = page

    Tabs[name] = btn
    TabPillIndicators[name] = indicator
    Pages[name] = page

    trackConn(btn.MouseEnter:Connect(function()
        if IsUnloaded then
            return
        end
        local isSelected = (ActiveTabName == name)
        TweenService:Create(btn, TweenInfo.new(0.14), {
            BackgroundColor3 = isSelected and Theme.BgHover or Theme.BgCardAlt,
            BackgroundTransparency = 0.08,
            TextColor3 = Theme.TextPrimary,
        }):Play()
        TweenService:Create(tStroke, TweenInfo.new(0.14), {
            Color = Theme.Accent,
            Transparency = 0.12,
        }):Play()
        if not isSelected then
            TweenService:Create(indicator, TweenInfo.new(0.14), {
                BackgroundTransparency = 0.45,
                Size = UDim2.fromOffset(3, 22),
            }):Play()
        end
    end))

    trackConn(btn.MouseLeave:Connect(function()
        if IsUnloaded then
            return
        end
        local isSelected = (ActiveTabName == name)
        TweenService:Create(btn, TweenInfo.new(0.16), {
            BackgroundColor3 = isSelected and Theme.BgCardAlt or Theme.BgCard,
            BackgroundTransparency = isSelected and 0.06 or 0.62,
            TextColor3 = isSelected and Theme.TextPrimary or Theme.TextMuted,
        }):Play()
        TweenService:Create(tStroke, TweenInfo.new(0.16), {
            Color = isSelected and Theme.Accent or Theme.BorderSubtle,
            Transparency = isSelected and 0.25 or 0.65,
        }):Play()
        if not isSelected then
            TweenService:Create(indicator, TweenInfo.new(0.16), {
                BackgroundTransparency = 1,
                Size = UDim2.fromOffset(3, 18),
            }):Play()
        end
    end))

    btn.Activated:Connect(function()
        playUiSfx(1.06)
        selectTab(name)
    end)

    return page
end

-- // NEPTUNE CLASS UI COMPONENT BUILDERS //
local function addSection(parent, title)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 24)
    row.BackgroundTransparency = 1
    row.Parent = parent

    local dot = Instance.new("Frame")
    dot.Position = UDim2.fromOffset(2, 9)
    dot.Size = UDim2.fromOffset(6, 6)
    dot.BackgroundColor3 = Theme.Accent
    dot.BorderSizePixel = 0
    dot.Parent = row
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

    local lbl = Instance.new("TextLabel")
    lbl.Position = UDim2.fromOffset(14, 2)
    lbl.Size = UDim2.new(1, -14, 0, 20)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.GothamBold
    lbl.Text = string.upper(title)
    lbl.TextColor3 = Theme.AccentSoft
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    registerSearchable(parent, row, title)
end

local function addInfoBanner(parent, initialText)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 44)
    card.BackgroundColor3 = Theme.BgCardAlt
    card.BackgroundTransparency = 0.18
    card.BorderSizePixel = 0
    card.Parent = parent
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)

    local stroke = Instance.new("UIStroke")
    stroke.Color = Theme.Accent
    stroke.Thickness = 1
    stroke.Transparency = 0.5
    stroke.Parent = card

    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.fromOffset(14, 0)
    lbl.Size = UDim2.new(1, -28, 1, 0)
    lbl.Font = Enum.Font.GothamMedium
    lbl.Text = initialText
    lbl.TextColor3 = Theme.AccentBright
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = card

    attachHoverHighlight(card, stroke, Theme.BgCardAlt, Theme.BgHover, Theme.Accent, Theme.AccentBright, 0.18, 0.08)
    registerSearchable(parent, card, initialText .. " status radar airdrop")

    return function(newTxt)
        if lbl and lbl.Parent then
            lbl.Text = newTxt
        end
    end
end

local function addToggle(parent, title, desc, defaultVal, callback)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 56)
    card.BackgroundColor3 = Theme.BgCard
    card.BackgroundTransparency = 0.14
    card.BorderSizePixel = 0
    card.Parent = parent
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 11)

    local stroke = Instance.new("UIStroke")
    stroke.Color = defaultVal and Theme.Accent or Theme.BorderSubtle
    stroke.Thickness = 1
    stroke.Transparency = defaultVal and 0.25 or 0.35
    stroke.Parent = card

    local tLbl = Instance.new("TextLabel")
    tLbl.BackgroundTransparency = 1
    tLbl.Position = UDim2.fromOffset(14, 9)
    tLbl.Size = UDim2.new(1, -86, 0, 18)
    tLbl.Font = Enum.Font.GothamBold
    tLbl.Text = title
    tLbl.TextColor3 = Theme.TextPrimary
    tLbl.TextSize = 13
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.Parent = card

    local dLbl = Instance.new("TextLabel")
    dLbl.BackgroundTransparency = 1
    dLbl.Position = UDim2.fromOffset(14, 29)
    dLbl.Size = UDim2.new(1, -86, 0, 17)
    dLbl.Font = Enum.Font.Gotham
    dLbl.Text = desc
    dLbl.TextColor3 = Theme.TextMuted
    dLbl.TextSize = 11
    dLbl.TextXAlignment = Enum.TextXAlignment.Left
    dLbl.Parent = card

    local pill = Instance.new("TextButton")
    pill.Position = UDim2.new(1, -60, 0.5, -13)
    pill.Size = UDim2.fromOffset(46, 26)
    pill.BackgroundColor3 = defaultVal and Theme.AccentDeep or Theme.BgVoid
    pill.Text = ""
    pill.AutoButtonColor = false
    pill.Parent = card
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.fromOffset(20, 20)
    knob.Position = defaultVal and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
    knob.BackgroundColor3 = defaultVal and Theme.AccentBright or Theme.TextPrimary
    knob.Parent = pill
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local state = defaultVal
    attachHoverHighlight(card, stroke, Theme.BgCard, Theme.BgHover, state and Theme.Accent or Theme.BorderSubtle, Theme.Accent, 0.14, 0.06)
    registerSearchable(parent, card, title .. " " .. desc)

    pill.Activated:Connect(function()
        state = not state
        playUiSfx(state and 1.15 or 0.92)
        TweenService:Create(pill, TweenInfo.new(0.16), {
            BackgroundColor3 = state and Theme.AccentDeep or Theme.BgVoid
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.16), {
            Position = state and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3),
            BackgroundColor3 = state and Theme.AccentBright or Theme.TextPrimary
        }):Play()
        TweenService:Create(stroke, TweenInfo.new(0.16), {
            Color = state and Theme.Accent or Theme.BorderSubtle,
            Transparency = state and 0.2 or 0.35
        }):Play()
        callback(state)
    end)
end

local function addSlider(parent, title, minVal, maxVal, defaultVal, decimals, suffix, callback)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 62)
    card.BackgroundColor3 = Theme.BgCard
    card.BackgroundTransparency = 0.14
    card.BorderSizePixel = 0
    card.Parent = parent
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 11)

    local stroke = Instance.new("UIStroke")
    stroke.Color = Theme.BorderSubtle
    stroke.Thickness = 1
    stroke.Transparency = 0.35
    stroke.Parent = card

    local tLbl = Instance.new("TextLabel")
    tLbl.BackgroundTransparency = 1
    tLbl.Position = UDim2.fromOffset(14, 9)
    tLbl.Size = UDim2.new(1, -104, 0, 18)
    tLbl.Font = Enum.Font.GothamBold
    tLbl.Text = title
    tLbl.TextColor3 = Theme.TextPrimary
    tLbl.TextSize = 13
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.Parent = card

    local vLbl = Instance.new("TextLabel")
    vLbl.BackgroundTransparency = 1
    vLbl.Position = UDim2.new(1, -98, 0, 9)
    vLbl.Size = UDim2.fromOffset(84, 18)
    vLbl.Font = Enum.Font.GothamBold
    vLbl.TextColor3 = Theme.Accent
    vLbl.TextSize = 12
    vLbl.TextXAlignment = Enum.TextXAlignment.Right
    vLbl.Parent = card

    local track = Instance.new("TextButton")
    track.Position = UDim2.fromOffset(14, 39)
    track.Size = UDim2.new(1, -28, 0, 11)
    track.BackgroundColor3 = Theme.BgVoid
    track.Text = ""
    track.AutoButtonColor = false
    track.Parent = card
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.fromScale((defaultVal - minVal) / (maxVal - minVal), 1)
    fill.BackgroundColor3 = Theme.Accent
    fill.BorderSizePixel = 0
    fill.Parent = track
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local function formatVal(v)
        if decimals == 0 then
            return tostring(math.floor(v + 0.5)) .. (suffix or "")
        end
        return string.format("%." .. decimals .. "f", v) .. (suffix or "")
    end
    vLbl.Text = formatVal(defaultVal)

    attachHoverHighlight(card, stroke, Theme.BgCard, Theme.BgHover, Theme.BorderSubtle, Theme.Accent, 0.14, 0.06)
    registerSearchable(parent, card, title .. " slider")

    local sliding = false
    local function updateFromInput(input)
        local rel = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        local raw = minVal + (maxVal - minVal) * rel
        local mult = 10 ^ decimals
        local val = math.floor(raw * mult + 0.5) / mult
        fill.Size = UDim2.fromScale(rel, 1)
        vLbl.Text = formatVal(val)
        callback(val)
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            sliding = true
            updateFromInput(input)
        end
    end)
    trackConn(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            sliding = false
        end
    end))
    trackConn(UserInputService.InputChanged:Connect(function(input)
        if sliding and input.UserInputType == Enum.UserInputType.MouseMovement then
            updateFromInput(input)
        end
    end))
end

local function addColorPicker(parent, title, colors, callback)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 56)
    card.BackgroundColor3 = Theme.BgCard
    card.BackgroundTransparency = 0.14
    card.BorderSizePixel = 0
    card.Parent = parent
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 11)

    local stroke = Instance.new("UIStroke")
    stroke.Color = Theme.BorderSubtle
    stroke.Thickness