--[[
    POTATO HUB
    click potato inject -> instant kentang mode (max performance)
    page 1: kentang optimizer
    page 2: shader (ported from Evade Shader)

    loadstring(game:HttpGet("https://raw.githubusercontent.com/Zdevlops/POTATO-HUB/main/potato-hub.lua"))()

    RightShift = show / hide
]]

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Stats = game:GetService("Stats")

local plr = Players.LocalPlayer
local pg = plr:WaitForChild("PlayerGui")
local cam = workspace.CurrentCamera

-- palette (same direction as Evade Shader, plus spud accents)
local C = {
    bg = Color3.fromRGB(20, 20, 23),
    panel = Color3.fromRGB(17, 17, 20),
    card = Color3.fromRGB(26, 26, 31),
    raise = Color3.fromRGB(32, 32, 39),
    line = Color3.fromRGB(41, 41, 48),
    t1 = Color3.fromRGB(233, 233, 236),
    t2 = Color3.fromRGB(154, 154, 163),
    t3 = Color3.fromRGB(107, 107, 117),
    accent = Color3.fromRGB(224, 122, 63),
    track = Color3.fromRGB(43, 43, 51),
    fill = Color3.fromRGB(90, 90, 101),
}
local SPUD = Color3.fromRGB(196, 150, 86)
local SPUD_D = Color3.fromRGB(122, 84, 44)

local DESIGN_W, DESIGN_H = 640, 400
local SIDE_W = 88
local MINI = 56
local SL_H, TG_H, SEC_H = 23, 22, 16

-- helpers ---------------------------------------------------------------
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do
        o[k] = v
    end
    if parent then
        o.Parent = parent
    end
    return o
end

local function corner(obj, r)
    new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, obj)
end

local function border(obj, color, thickness)
    new("UIStroke", {
        Color = color or C.line,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        LineJoinMode = Enum.LineJoinMode.Round,
    }, obj)
end

local function label(parent, text, size, color, font, xAlign)
    return new("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = text or "",
        TextSize = size or 11,
        TextColor3 = color or C.t2,
        Font = font or Enum.Font.GothamMedium,
        TextXAlignment = xAlign or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        RichText = false,
    }, parent)
end

local function tw(o, props, d)
    local t = TweenService:Create(o, TweenInfo.new(d or 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
    t:Play()
    return t
end

local function lerpColor(a, b, t)
    return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
end

-- shader effects (Evade Shader core) ------------------------------------
local created = {}
local function grab(className, name, extra)
    local found
    for _, v in ipairs(Lighting:GetChildren()) do
        if v.ClassName == className and v.Name == name then
            found = v
            break
        end
    end
    if not found then
        for _, v in ipairs(Lighting:GetChildren()) do
            if v.ClassName == className then
                found = v
                break
            end
        end
    end
    if not found then
        found = Instance.new(className)
        found.Name = name
        found.Parent = Lighting
        created[className] = found
    end
    if extra then
        for k, v in pairs(extra) do
            pcall(function()
                found[k] = v
            end)
        end
    end
    return found
end

local CC = grab("ColorCorrectionEffect", "PotatoHub_CC")
local BLOOM = grab("BloomEffect", "PotatoHub_Bloom")
local SUN = grab("SunRaysEffect", "PotatoHub_Sun")
local ATM = grab("Atmosphere", "PotatoHub_Atmosphere")

-- snapshot BEFORE neutralising, otherwise restore would write our own 0s back
local ORIG = {
    CC = { Enabled = CC.Enabled, Brightness = CC.Brightness, Contrast = CC.Contrast, Saturation = CC.Saturation, TintColor = CC.TintColor },
    Bloom = { Enabled = BLOOM.Enabled, Intensity = BLOOM.Intensity, Size = BLOOM.Size, Threshold = BLOOM.Threshold },
    Sun = { Enabled = SUN.Enabled, Intensity = SUN.Intensity, Spread = SUN.Spread },
    Atmos = { Density = ATM.Density, Offset = ATM.Offset, Glare = ATM.Glare, Haze = ATM.Haze, Color = ATM.Color },
}

ORIG.FOV = cam and cam.FieldOfView or 70

local COOL = Color3.fromRGB(196, 214, 255)
local NEUTRAL = Color3.fromRGB(255, 250, 246)
local WARM = Color3.fromRGB(255, 214, 170)

local function tintFromWarmth(w)
    if w >= 0 then
        return lerpColor(NEUTRAL, WARM, math.clamp(w, 0, 1))
    end
    return lerpColor(NEUTRAL, COOL, math.clamp(-w, 0, 1))
end

-- shader state ----------------------------------------------------------
local S = {
    Brightness = 0.06,
    Contrast = 0.16,
    Saturation = 0.20,
    Warmth = 0.25,
    BloomIntensity = 0.65,
    BloomSize = 26,
    BloomThreshold = 0.92,
    SunIntensity = 0.10,
    SunSpread = 0.16,
    Density = 0.34,
    Offset = 0.24,
    Glare = 0.12,
    Haze = 1.6,
    BloomOn = true,
    SunOn = true,
    AtmosOn = true,
    activePreset = 1,
}

local PRESETS = {
    {
        name = "Joevan HD",
        sky1 = Color3.fromRGB(47, 55, 70), sky2 = Color3.fromRGB(110, 118, 136), sky3 = Color3.fromRGB(169, 156, 140),
        sun = Color3.fromRGB(255, 246, 226), far = Color3.fromRGB(39, 44, 54), near = Color3.fromRGB(18, 21, 27), road = Color3.fromRGB(42, 46, 55),
        v = { 0.06, 0.18, 0.22, 0.28, 0.70, 28, 0.90, 0.12, 0.17, 0.34, 0.24, 0.14, 1.8 },
    },
    {
        name = "Pink Circus",
        sky1 = Color3.fromRGB(36, 22, 54), sky2 = Color3.fromRGB(113, 59, 108), sky3 = Color3.fromRGB(201, 124, 156),
        sun = Color3.fromRGB(255, 214, 236), far = Color3.fromRGB(44, 26, 58), near = Color3.fromRGB(22, 12, 30), road = Color3.fromRGB(52, 32, 64),
        v = { 0.12, 0.10, 0.42, -0.10, 1.10, 40, 0.80, 0.20, 0.22, 0.46, 0.30, 0.24, 2.6 },
    },
    {
        name = "Sunset Amber",
        sky1 = Color3.fromRGB(59, 36, 24), sky2 = Color3.fromRGB(141, 87, 49), sky3 = Color3.fromRGB(235, 164, 92),
        sun = Color3.fromRGB(255, 224, 170), far = Color3.fromRGB(52, 33, 24), near = Color3.fromRGB(24, 15, 11), road = Color3.fromRGB(58, 40, 30),
        v = { 0.10, 0.22, 0.30, 0.85, 0.95, 34, 0.85, 0.24, 0.26, 0.30, 0.20, 0.20, 2.2 },
    },
    {
        name = "Tokyo Dusk",
        sky1 = Color3.fromRGB(24, 27, 50), sky2 = Color3.fromRGB(60, 55, 100), sky3 = Color3.fromRGB(126, 109, 162),
        sun = Color3.fromRGB(240, 228, 255), far = Color3.fromRGB(28, 30, 52), near = Color3.fromRGB(14, 15, 26), road = Color3.fromRGB(32, 34, 56),
        v = { 0.04, 0.20, 0.16, 0.05, 0.80, 32, 0.88, 0.08, 0.14, 0.40, 0.36, 0.10, 2.9 },
    },
    {
        name = "Aurora Night",
        sky1 = Color3.fromRGB(10, 26, 34), sky2 = Color3.fromRGB(19, 67, 76), sky3 = Color3.fromRGB(48, 127, 124),
        sun = Color3.fromRGB(198, 255, 238), far = Color3.fromRGB(10, 30, 36), near = Color3.fromRGB(5, 15, 18), road = Color3.fromRGB(12, 34, 40),
        v = { -0.04, 0.14, 0.10, -0.65, 0.60, 24, 1.00, 0.05, 0.12, 0.28, 0.18, 0.08, 1.2 },
    },
    {
        name = "Neon Green",
        sky1 = Color3.fromRGB(16, 27, 13), sky2 = Color3.fromRGB(44, 76, 24), sky3 = Color3.fromRGB(114, 158, 48),
        sun = Color3.fromRGB(226, 255, 190), far = Color3.fromRGB(16, 28, 14), near = Color3.fromRGB(8, 14, 7), road = Color3.fromRGB(18, 30, 15),
        v = { 0.02, 0.26, 0.55, -0.25, 1.30, 44, 0.76, 0.16, 0.18, 0.44, 0.30, 0.26, 2.4 },
    },
}

-- preset v order:
-- brightness, contrast, saturation, warmth, bloomIntensity, bloomSize, bloomThreshold,
-- sunIntensity, sunSpread, density, offset, glare, haze
local POT = {
    active = false,
    saved = nil,
    opts = { Shadows = true, PostFx = true, Particles = true, Textures = true, Terrain = true },
    quality = nil,
}

-- true while our shader owns the lighting; false after "restore lighting".
-- potato mode only gates Enabled, it never throws the preset away.
local SHADER_LIVE = true

local function applyShader(t, dur)
    SHADER_LIVE = true
    CC.Enabled = not POT.active
    tw(CC, { Brightness = t.Brightness, Contrast = t.Contrast, Saturation = t.Saturation, TintColor = tintFromWarmth(t.Warmth) }, dur)
    BLOOM.Enabled = t.BloomOn and not POT.active
    SUN.Enabled = t.SunOn and not POT.active
    -- values are always kept in sync; only Enabled gates what renders, so a
    -- potato off/on cycle can never leave an effect stuck at zero
    tw(BLOOM, { Intensity = t.BloomIntensity, Size = t.BloomSize, Threshold = t.BloomThreshold }, dur)
    tw(SUN, { Intensity = t.SunIntensity, Spread = t.SunSpread }, dur)
    tw(ATM, {
        Density = (t.AtmosOn and not POT.active) and t.Density or 0,
        Offset = t.Offset,
        Glare = t.Glare,
        Haze = t.Haze,
        Color = tintFromWarmth(t.Warmth * 0.5),
    }, dur)
end

local function applyPreset(i)
    local p = PRESETS[i]
    if not p then
        return
    end
    local v = p.v
    S.Brightness = v[1]
    S.Contrast = v[2]
    S.Saturation = v[3]
    S.Warmth = v[4]
    S.BloomIntensity = v[5]
    S.BloomSize = v[6]
    S.BloomThreshold = v[7]
    S.SunIntensity = v[8]
    S.SunSpread = v[9]
    S.Density = v[10]
    S.Offset = v[11]
    S.Glare = v[12]
    S.Haze = v[13]
    S.activePreset = i
    applyShader(S, 0.4)
end

local function restoreShader()
    if POT.active then
        return
    end
    SHADER_LIVE = false
    CC.Enabled = ORIG.CC.Enabled
    BLOOM.Enabled = ORIG.Bloom.Enabled
    SUN.Enabled = ORIG.Sun.Enabled
    tw(CC, { Brightness = ORIG.CC.Brightness, Contrast = ORIG.CC.Contrast, Saturation = ORIG.CC.Saturation, TintColor = ORIG.CC.TintColor }, 0.3)
    tw(BLOOM, { Intensity = ORIG.Bloom.Intensity, Size = ORIG.Bloom.Size, Threshold = ORIG.Bloom.Threshold }, 0.3)
    tw(SUN, { Intensity = ORIG.Sun.Intensity, Spread = ORIG.Sun.Spread }, 0.3)
    tw(ATM, { Density = ORIG.Atmos.Density, Offset = ORIG.Atmos.Offset, Glare = ORIG.Atmos.Glare, Haze = ORIG.Atmos.Haze, Color = ORIG.Atmos.Color }, 0.3)

    -- effects we created ourselves must end up invisible, not at engine defaults
    if created.BloomEffect then
        BLOOM.Enabled = false
    end
    if created.SunRaysEffect then
        SUN.Enabled = false
    end
    if created.ColorCorrectionEffect then
        CC.Enabled = false
    end
    if created.Atmosphere then
        ATM.Density = 0
    end
end

-- potato engine ---------------------------------------------------------
local function saveProp(list, obj, prop)
    if not obj then
        return
    end
    local ok, value = pcall(function()
        return obj[prop]
    end)
    if ok then
        list[#list + 1] = { obj = obj, prop = prop, value = value }
    end
end

local function restoreList(list)
    for i = #list, 1, -1 do
        local e = list[i]
        pcall(function()
            e.obj[e.prop] = e.value
        end)
    end
end

local function snapshot()
    local list = {}

    saveProp(list, Lighting, "GlobalShadows")
    saveProp(list, Lighting, "ShadowSoftness")
    saveProp(list, Lighting, "EnvironmentDiffuseScale")
    saveProp(list, Lighting, "EnvironmentSpecularScale")

    for _, v in ipairs(Lighting:GetChildren()) do
        if v:IsA("PostEffect") then
            saveProp(list, v, "Enabled")
        end
    end
    if ATM then
        saveProp(list, ATM, "Density")
        saveProp(list, ATM, "Offset")
        saveProp(list, ATM, "Glare")
        saveProp(list, ATM, "Haze")
    end

    local terrain = workspace:FindFirstChildOfClass("Terrain")
    if terrain then
        saveProp(list, terrain, "QualityLevel")
        saveProp(list, terrain, "WaterWaveSize")
        saveProp(list, terrain, "WaterWaveHeight")
    end

    if cam then
        saveProp(list, cam, "FieldOfView")
    end

    local okq, q = pcall(function()
        return settings().Rendering.QualityLevel
    end)
    POT.quality = okq and q or nil

    local count = 0
    for _, v in ipairs(workspace:GetDescendants()) do
        if count >= 6000 then
            break
        end
        if v:IsA("ParticleEmitter") or v:IsA("Beam") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("Fire") or v:IsA("Sparkles") then
            saveProp(list, v, "Enabled")
            count = count + 1
        elseif v:IsA("Decal") or v:IsA("Texture") then
            saveProp(list, v, "Transparency")
            count = count + 1
        end
    end

    return list
end

local function setQuality(level)
    pcall(function()
        settings().Rendering.QualityLevel = level
    end)
end

local function potatoOn()
    if POT.active then
        return
    end
    POT.saved = snapshot()
    POT.active = true

    if POT.opts.Shadows then
        pcall(function()
            Lighting.GlobalShadows = false
            Lighting.ShadowSoftness = 0
            Lighting.EnvironmentDiffuseScale = 0
            Lighting.EnvironmentSpecularScale = 0
        end)
    end

    if POT.opts.PostFx then
        for _, v in ipairs(Lighting:GetChildren()) do
            if v:IsA("PostEffect") then
                pcall(function()
                    v.Enabled = false
                end)
            end
        end
        if ATM then
            pcall(function()
                ATM.Density = 0
            end)
        end
    end

    if POT.opts.Terrain then
        local terrain = workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            pcall(function()
                terrain.QualityLevel = 1
                terrain.WaterWaveSize = 0
                terrain.WaterWaveHeight = 0
            end)
        end
        setQuality(1)
    end

    -- only touch objects that were snapshotted, so restore is always complete
    if POT.opts.Particles or POT.opts.Textures then
        for _, e in ipairs(POT.saved) do
            local v = e.obj
            if POT.opts.Particles and (v:IsA("ParticleEmitter") or v:IsA("Beam") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("Fire") or v:IsA("Sparkles")) then
                pcall(function()
                    v.Enabled = false
                end)
            end
            if POT.opts.Textures and (v:IsA("Decal") or v:IsA("Texture")) then
                pcall(function()
                    v.Transparency = 1
                end)
            end
        end
    end

    if cam then
        pcall(function()
            cam.FieldOfView = 80
        end)
    end
end

local function potatoOff()
    if not POT.active then
        return
    end
    if POT.saved then
        restoreList(POT.saved)
    end
    if POT.quality ~= nil then
        setQuality(POT.quality)
    end
    POT.saved = nil
    POT.active = false

    -- the snapshot already restored Enabled flags; this re-asserts the exact
    -- preset values so a potato off never leaves a half-restored look
    if SHADER_LIVE then
        applyShader(S, 0.2)
    end
end

-- gui shell -------------------------------------------------------------
local prev = pg:FindFirstChild("PotatoHub")
if prev then
    prev:Destroy()
end

local gui = new("ScreenGui", {
    Name = "PotatoHub",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, pg)

local fit = new("Frame", {
    Size = UDim2.fromOffset(DESIGN_W, DESIGN_H),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundTransparency = 1,
}, gui)

local uiScale = new("UIScale", { Scale = 1 }, fit)

local main = new("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Active = true,
}, fit)
corner(main, 14)
border(main, C.line, 1)

local mini = new("Frame", {
    Size = UDim2.fromOffset(MINI, MINI),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
    Visible = false,
    Active = true,
}, fit)
corner(mini, 14)
border(mini, C.line, 1)
label(mini, "PH", 15, C.t1, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
new("Frame", {
    Size = UDim2.fromOffset(16, 2),
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 36),
    BackgroundColor3 = SPUD,
    BorderSizePixel = 0,
}, mini)

local side = new("Frame", {
    Size = UDim2.new(0, SIDE_W, 1, 0),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
}, main)

local mark = new("Frame", {
    Size = UDim2.fromOffset(26, 26),
    Position = UDim2.fromOffset(16, 16),
    BackgroundTransparency = 1,
}, side)
for i = 1, 3 do
    local h = 0.34 + (i - 1) * 0.33
    new("Frame", {
        Size = UDim2.new(0, 6, h, 0),
        Position = UDim2.new(0, (i - 1) * 9, 1, 0),
        AnchorPoint = Vector2.new(0, 1),
        BackgroundColor3 = SPUD,
        BackgroundTransparency = 1 - (0.4 + i * 0.2),
        BorderSizePixel = 0,
    }, side)
end

local hint = new("Frame", {
    Size = UDim2.fromOffset(SIDE_W - 28, 22),
    Position = UDim2.new(0, 14, 1, -34),
    BackgroundColor3 = C.panel,
}, side)
corner(hint, 5)
border(hint, C.line, 1)
label(hint, "RightShift", 9, C.t3, Enum.Font.Gotham, Enum.TextXAlignment.Center)

local content = new("Frame", {
    Size = UDim2.new(1, -SIDE_W, 1, 0),
    Position = UDim2.fromOffset(SIDE_W, 0),
    BackgroundTransparency = 1,
}, main)

local header = new("Frame", {
    Size = UDim2.new(1, 0, 0, 44),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0,
    Active = true,
}, content)
new("Frame", {
    Size = UDim2.new(1, 0, 0, 1),
    Position = UDim2.new(0, 0, 1, -1),
    BackgroundColor3 = C.line,
    BorderSizePixel = 0,
}, header)

local title = label(header, "POTATO HUB", 12, C.t1, Enum.Font.GothamBold)
title.Size = UDim2.new(1, -120, 0, 16)
title.Position = UDim2.fromOffset(16, 8)

local sub = label(header, "click potato inject", 10, C.t3, Enum.Font.Gotham)
sub.Size = UDim2.new(1, -120, 0, 12)
sub.Position = UDim2.fromOffset(16, 25)

local body = new("Frame", {
    Size = UDim2.new(1, 0, 1, -44),
    Position = UDim2.fromOffset(0, 44),
    BackgroundTransparency = 1,
    ClipsDescendants = true,
}, content)
new("UIPadding", {
    PaddingLeft = UDim.new(0, 16),
    PaddingRight = UDim.new(0, 16),
    PaddingTop = UDim.new(0, 10),
    PaddingBottom = UDim.new(0, 10),
}, body)

local function iconBtn(text, x, cb)
    local b = new("TextButton", {
        Size = UDim2.fromOffset(22, 22),
        Position = UDim2.new(1, x, 0, 11),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = text,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        TextColor3 = C.t3,
        ZIndex = 3,
    }, content)
    corner(b, 6)
    b.MouseEnter:Connect(function()
        tw(b, { TextColor3 = C.t1 }, 0.12)
    end)
    b.MouseLeave:Connect(function()
        tw(b, { TextColor3 = C.t3 }, 0.12)
    end)
    b.Activated:Connect(cb)
    return b
end

-- controls --------------------------------------------------------------
local function section(parent, text, y)
    local s = label(parent, text, 9.5, C.t3, Enum.Font.GothamBold)
    s.Size = UDim2.new(1, 0, 0, SEC_H)
    s.Position = UDim2.fromOffset(0, y)
    return s
end

local function sliderControl(parent, cfg, y, w)
    local wrap = new("Frame", {
        Size = UDim2.new(0, w, 0, SL_H),
        Position = UDim2.fromOffset(0, y),
        BackgroundTransparency = 1,
    }, parent)

    local head = new("Frame", {
        Size = UDim2.new(1, 0, 0, 12),
        BackgroundTransparency = 1,
    }, wrap)
    local name = label(head, cfg.label, 10.5, C.t2)
    name.Size = UDim2.new(1, -46, 1, 0)
    local val = label(head, "", 9.5, C.t3, Enum.Font.GothamMedium, Enum.TextXAlignment.Right)
    val.Position = UDim2.new(1, -46, 0, 0)
    val.Size = UDim2.new(0, 46, 1, 0)

    local hit = new("Frame", {
        Size = UDim2.new(1, 0, 0, 12),
        Position = UDim2.fromOffset(0, 10),
        BackgroundTransparency = 1,
    }, wrap)
    hit:SetAttribute("control", true)

    local track = new("Frame", {
        Size = UDim2.new(1, 0, 0, 3),
        Position = UDim2.new(0, 0, 0.5, -1.5),
        BackgroundColor3 = C.track,
        BorderSizePixel = 0,
    }, hit)
    corner(track, 99)
    local fill = new("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = C.fill,
        BorderSizePixel = 0,
    }, track)
    corner(fill, 99)
    local knob = new("Frame", {
        Size = UDim2.fromOffset(9, 9),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = C.t1,
        BorderSizePixel = 0,
        ZIndex = 2,
    }, hit)
    corner(knob, 99)

    local function paint(v)
        local a = 0
        if cfg.max > cfg.min then
            a = math.clamp((v - cfg.min) / (cfg.max - cfg.min), 0, 1)
        end
        fill.Size = UDim2.new(a, 0, 1, 0)
        knob.Position = UDim2.new(a, 0, 0.5, 0)
        val.Text = cfg.format and cfg.format(v) or string.format("%.2f", v)
    end

    local dragging = false
    local function fromX(x)
        local px = (x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1)
        local v = cfg.min + math.clamp(px, 0, 1) * (cfg.max - cfg.min)
        local step = cfg.step or 0.01
        v = math.floor(v / step + 0.5) * step
        v = math.clamp(v, cfg.min, cfg.max)
        paint(v)
        cfg.onchange(v)
    end

    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            fromX(input.Position.X)
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            fromX(input.Position.X)
        end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    paint(cfg.value())
    return { frame = wrap, paint = paint }
end

local function toggleControl(parent, cfg, x, y, w)
    local row = new("Frame", {
        Size = UDim2.new(0, w, 0, TG_H),
        Position = UDim2.fromOffset(x, y),
        BackgroundTransparency = 1,
    }, parent)

    local lbl = label(row, cfg.label, 10.5, C.t2)
    lbl.Size = UDim2.new(1, -34, 1, 0)

    local sw = new("Frame", {
        Size = UDim2.fromOffset(28, 15),
        Position = UDim2.new(1, -28, 0.5, -7.5),
        BackgroundColor3 = C.track,
        BorderSizePixel = 0,
    }, row)
    corner(sw, 99)
    sw:SetAttribute("control", true)

    local knob = new("Frame", {
        Size = UDim2.fromOffset(11, 11),
        Position = UDim2.new(0, 2, 0.5, -5.5),
        BackgroundColor3 = C.t1,
        BorderSizePixel = 0,
    }, sw)
    corner(knob, 99)

    local function paint(v)
        if v then
            tw(sw, { BackgroundColor3 = C.fill }, 0.14)
            tw(knob, { Position = UDim2.new(0, 15, 0.5, -5.5) }, 0.14)
        else
            tw(sw, { BackgroundColor3 = C.track }, 0.14)
            tw(knob, { Position = UDim2.new(0, 2, 0.5, -5.5) }, 0.14)
        end
    end

    sw.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            local v = not cfg.get()
            paint(v)
            cfg.set(v)
        end
    end)

    paint(cfg.get())
    return row
end

local function button(parent, text, style, x, y, w, h, cb)
    local b = new("TextButton", {
        Size = UDim2.new(0, w, 0, h),
        Position = UDim2.fromOffset(x, y),
        BackgroundColor3 = style == "solid" and C.t1 or C.raise,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = text,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        TextColor3 = style == "solid" and Color3.fromRGB(19, 19, 22) or C.t1,
    }, parent)
    corner(b, 7)
    if style ~= "solid" then
        border(b, C.line, 1)
    end
    b.MouseEnter:Connect(function()
        tw(b, { BackgroundTransparency = 0.1 }, 0.12)
    end)
    b.MouseLeave:Connect(function()
        tw(b, { BackgroundTransparency = 0 }, 0.12)
    end)
    b.Activated:Connect(cb)
    return b
end

-- pages -----------------------------------------------------------------
local pagePotato = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, body)
local pageShader = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, body)

-- page 1: kentang optimizer --------------------------------------------
local paintMode

local hero = new("TextButton", {
    Size = UDim2.new(1, 0, 0, 104),
    Position = UDim2.fromOffset(0, 0),
    BackgroundColor3 = SPUD,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Text = "",
    ClipsDescendants = true,
}, pagePotato)
corner(hero, 10)
border(hero, C.line, 1)
new("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, SPUD),
        ColorSequenceKeypoint.new(1, SPUD_D),
    }),
    Rotation = 90,
}, hero)

local heroTitle = label(hero, "CLICK POTATO INJECT", 19, Color3.fromRGB(28, 20, 10), Enum.Font.GothamBlack, Enum.TextXAlignment.Center)
heroTitle.Size = UDim2.new(1, 0, 0, 26)
heroTitle.Position = UDim2.fromOffset(0, 34)

local heroSub = label(hero, "grafik jadi kentang, fps naik", 10, Color3.fromRGB(58, 42, 20), Enum.Font.GothamMedium, Enum.TextXAlignment.Center)
heroSub.Size = UDim2.new(1, 0, 0, 14)
heroSub.Position = UDim2.fromOffset(0, 62)

local statusBar = new("Frame", {
    Size = UDim2.new(1, 0, 0, 28),
    Position = UDim2.fromOffset(0, 112),
    BackgroundColor3 = C.card,
    BorderSizePixel = 0,
}, pagePotato)
corner(statusBar, 7)
border(statusBar, C.line, 1)

local modeDot = new("Frame", {
    Size = UDim2.fromOffset(7, 7),
    Position = UDim2.fromOffset(10, 10),
    BackgroundColor3 = C.fill,
    BorderSizePixel = 0,
}, statusBar)
corner(modeDot, 99)

local modeLabel = label(statusBar, "NORMAL", 9.5, C.t2, Enum.Font.GothamBold)
modeLabel.Size = UDim2.new(0, 120, 1, 0)
modeLabel.Position = UDim2.fromOffset(24, 0)

local fpsLabel = label(statusBar, "FPS --", 9.5, C.t3, Enum.Font.GothamMedium, Enum.TextXAlignment.Right)
fpsLabel.Size = UDim2.new(0, 90, 1, 0)
fpsLabel.Position = UDim2.new(1, -190, 0, 0)

local pingLabel = label(statusBar, "PING --", 9.5, C.t3, Enum.Font.GothamMedium, Enum.TextXAlignment.Right)
pingLabel.Size = UDim2.new(0, 90, 1, 0)
pingLabel.Position = UDim2.new(1, -100, 0, 0)

-- left column: kill switches
local potColL = new("Frame", {
    Size = UDim2.new(0, 248, 0, 186),
    Position = UDim2.fromOffset(0, 150),
    BackgroundTransparency = 1,
}, pagePotato)
section(potColL, "KILL SWITCH", 0)

local potToggles = {
    { key = "Shadows", label = "Matikan shadow" },
    { key = "PostFx", label = "Matikan post fx" },
    { key = "Particles", label = "Matikan partikel" },
    { key = "Textures", label = "Matikan tekstur" },
    { key = "Terrain", label = "Terrain low" },
}
for i, t in ipairs(potToggles) do
    toggleControl(potColL, {
        label = t.label,
        get = function()
            return POT.opts[t.key]
        end,
        set = function(v)
            POT.opts[t.key] = v
            if POT.active then
                potatoOff()
                potatoOn()
            end
        end,
    }, 0, SEC_H + (i - 1) * TG_H, 248)
end

-- right column: sliders + actions
local potColR = new("Frame", {
    Size = UDim2.new(0, 248, 0, 200),
    Position = UDim2.fromOffset(272, 150),
    BackgroundTransparency = 1,
}, pagePotato)
section(potColR, "TUNING", 0)

local fovSlider = sliderControl(potColR, {
    label = "Field of view",
    min = 50, max = 100, step = 1,
    format = function(v) return string.format("%d", v) end,
    value = function() return cam and math.floor(cam.FieldOfView + 0.5) or 70 end,
    onchange = function(v)
        if cam then
            pcall(function() cam.FieldOfView = v end)
        end
    end,
}, SEC_H, 248)

button(potColR, "Restore semua", "ghost", 0, SEC_H + SL_H + 10, 248, 26, function()
    potatoOff()
    restoreShader()
    if cam and ORIG.FOV then
        pcall(function() cam.FieldOfView = ORIG.FOV end)
    end
    fovSlider.paint(cam and cam.FieldOfView or 70)
    paintMode()
end)

local potatoBtn = button(potColR, "KENTANG ON", "solid", 0, SEC_H + SL_H + 44, 118, 26, function() end)
local normalBtn = button(potColR, "NORMAL", "ghost", 130, SEC_H + SL_H + 44, 118, 26, function() end)

function paintMode()
    if POT.active then
        modeLabel.Text = "KENTANG MODE"
        modeLabel.TextColor3 = SPUD
        tw(modeDot, { BackgroundColor3 = SPUD }, 0.15)
        potatoBtn.Text = "ON"
        potatoBtn.BackgroundColor3 = C.fill
    else
        modeLabel.Text = "NORMAL"
        modeLabel.TextColor3 = C.t2
        tw(modeDot, { BackgroundColor3 = C.fill }, 0.15)
        potatoBtn.Text = "KENTANG ON"
        potatoBtn.BackgroundColor3 = C.t1
    end
end

potatoBtn.Activated:Connect(function()
    potatoOn()
    paintMode()
end)
normalBtn.Activated:Connect(function()
    potatoOff()
    paintMode()
end)

hero.Activated:Connect(function()
    if POT.active then
        potatoOff()
    else
        potatoOn()
    end
    paintMode()
end)

-- page 2: shader --------------------------------------------------------
local CARD_W, CARD_H, CARD_GAP = 168, 110, 8

local function skyline(parent, p, w, h)
    local box = new("Frame", {
        Size = UDim2.fromOffset(w, h),
        Position = UDim2.fromOffset(0, 0),
        BackgroundColor3 = p.sky2,
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, parent)
    corner(box, 8)
    new("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, p.sky1),
            ColorSequenceKeypoint.new(0.58, p.sky2),
            ColorSequenceKeypoint.new(0.79, p.sky3),
            ColorSequenceKeypoint.new(1, p.road),
        }),
        Rotation = 90,
    }, box)

    new("Frame", {
        Size = UDim2.fromScale(0.62, 0.62),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.30, 0.58),
        BackgroundColor3 = p.sun,
        BackgroundTransparency = 0.86,
        BorderSizePixel = 0,
    }, box)

    new("Frame", {
        Size = UDim2.fromScale(0.30, 0.30),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.30, 0.58),
        BackgroundColor3 = p.sun,
        BackgroundTransparency = 0.62,
        BorderSizePixel = 0,
    }, box)

    new("Frame", {
        Size = UDim2.fromScale(0.055, 0.10),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.30, 0.58),
        BackgroundColor3 = p.sun,
        BackgroundTransparency = 0.02,
        BorderSizePixel = 0,
    }, box)

    for i = 1, 11 do
        local hh = 0.10 + ((i * 7) % 9) * 0.018
        new("Frame", {
            Size = UDim2.new(0.055, 0, hh, 0),
            Position = UDim2.new(0.02 + (i - 1) * 0.088, 0, 0.80, 0),
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = p.far,
            BackgroundTransparency = 0.05 + (i % 3) * 0.06,
            BorderSizePixel = 0,
        }, box)
    end

    for i = 1, 2 do
        new("Frame", {
            Size = UDim2.new(0.16, 0, 0.22 + i * 0.04, 0),
            Position = UDim2.new(i == 1 and 0.02 or 0.80, 0, 0.86, 0),
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = p.near,
            BorderSizePixel = 0,
        }, box)
    end

    new("Frame", {
        Size = UDim2.new(1, 0, 0.30, 0),
        Position = UDim2.new(0, 0, 0.70, 0),
        BackgroundColor3 = p.road,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
    }, box)
end

local cards = {}
local syncShaderSliders = function() end
local function paintSelection()
    for i, card in ipairs(cards) do
        local on = (i == S.activePreset)
        card.stroke.Color = on and C.accent or C.line
        card.stroke.Transparency = on and 0.35 or 0.1
        card.sub.Text = on and "Applied" or "Tap to apply"
        card.sub.TextColor3 = on and C.accent or C.t3
    end
end

for i, p in ipairs(PRESETS) do
    local col = (i - 1) % 3
    local row = math.floor((i - 1) / 3)
    local card = new("TextButton", {
        Size = UDim2.fromOffset(CARD_W, CARD_H),
        Position = UDim2.fromOffset(col * (CARD_W + CARD_GAP), 20 + row * (CARD_H + CARD_GAP)),
        BackgroundColor3 = C.card,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
        ClipsDescendants = true,
    }, pageShader)
    corner(card, 9)
    local stroke = new("UIStroke", {
        Color = C.line,
        Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        LineJoinMode = Enum.LineJoinMode.Round,
    }, card)

    skyline(card, p, CARD_W - 16, 70)

    local nm = label(card, p.name, 11, C.t1, Enum.Font.GothamBold)
    nm.Size = UDim2.new(1, -16, 0, 14)
    nm.Position = UDim2.fromOffset(8, 76)

    local sb = label(card, "Tap to apply", 9, C.t3, Enum.Font.Gotham)
    sb.Size = UDim2.new(1, -16, 0, 12)
    sb.Position = UDim2.fromOffset(8, 91)

    card.MouseEnter:Connect(function()
        tw(card, { BackgroundColor3 = C.raise }, 0.14)
    end)
    card.MouseLeave:Connect(function()
        tw(card, { BackgroundColor3 = C.card }, 0.14)
    end)
    card.Activated:Connect(function()
        applyPreset(i)
        paintSelection()
        syncShaderSliders()
    end)

    cards[i] = { frame = card, stroke = stroke, sub = sb }
end

section(pageShader, "FINE TUNE", 262)

local shaderSliders = {}
local function shaderSlider(parent, x, cfg)
    local s = sliderControl(parent, cfg, 280, 168)
    s.frame.Position = UDim2.fromOffset(x, 280)
    s.frame.Parent = parent
    s.cfg = cfg
    shaderSliders[#shaderSliders + 1] = s
    return s
end

shaderSlider(pageShader, 0, {
    label = "Brightness",
    min = -0.2, max = 0.4, step = 0.01,
    value = function() return S.Brightness end,
    onchange = function(v)
        S.Brightness = v
        applyShader(S, 0.08)
    end,
})

shaderSlider(pageShader, 176, {
    label = "Saturation",
    min = -0.5, max = 1, step = 0.02,
    value = function() return S.Saturation end,
    onchange = function(v)
        S.Saturation = v
        applyShader(S, 0.08)
    end,
})

shaderSlider(pageShader, 352, {
    label = "Warmth",
    min = -1, max = 1, step = 0.02,
    format = function(v) return string.format("%+.2f", v) end,
    value = function() return S.Warmth end,
    onchange = function(v)
        S.Warmth = v
        applyShader(S, 0.08)
    end,
})

syncShaderSliders = function()
    for _, s in ipairs(shaderSliders) do
        s.paint(s.cfg.value())
    end
end

button(pageShader, "Restore lighting", "ghost", 0, 312, 168, 22, function()
    restoreShader()
end)
button(pageShader, "Reset preset", "ghost", 176, 312, 168, 22, function()
    applyPreset(1)
    paintSelection()
    for _, s in ipairs(shaderSliders) do
        s.paint(s.cfg.value())
    end
end)

paintSelection()

-- tabs ------------------------------------------------------------------
local tabs = {}
local currentTab = nil

local function setTab(name)
    if currentTab == name then
        return
    end
    currentTab = name
    pagePotato.Visible = name == "Kentang"
    pageShader.Visible = name == "Shader"
    for n, t in pairs(tabs) do
        local on = n == name
        t.label.TextColor3 = on and C.t1 or C.t3
        t.btn.BackgroundColor3 = on and C.card or C.panel
        t.bar.Visible = on
        for _, icon in ipairs(t.icons) do
            icon.BackgroundColor3 = on and C.t1 or C.t3
        end
    end
end

local function makeTab(name, y, kind)
    local btn = new("TextButton", {
        Size = UDim2.new(0, SIDE_W - 20, 0, 36),
        Position = UDim2.fromOffset(10, y),
        BackgroundColor3 = C.panel,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
    }, side)
    corner(btn, 8)

    local bar = new("Frame", {
        Size = UDim2.fromOffset(2, 16),
        Position = UDim2.fromOffset(0, 10),
        BackgroundColor3 = SPUD,
        BorderSizePixel = 0,
        Visible = false,
    }, btn)
    corner(bar, 99)

    local icons = {}
    if kind == "grid" then
        for i = 1, 4 do
            icons[#icons + 1] = new("Frame", {
                Size = UDim2.fromOffset(6, 6),
                Position = UDim2.fromOffset(14 + ((i - 1) % 2) * 8, 11 + math.floor((i - 1) / 2) * 8),
                BackgroundColor3 = C.t3,
                BorderSizePixel = 0,
            }, btn)
        end
    else
        for i = 1, 3 do
            icons[#icons + 1] = new("Frame", {
                Size = UDim2.fromOffset(14, 1),
                Position = UDim2.fromOffset(14, 11 + (i - 1) * 6),
                BackgroundColor3 = C.t3,
                BorderSizePixel = 0,
            }, btn)
        end
    end

    local lbl = label(btn, name, 10.5, C.t3, Enum.Font.GothamBold)
    lbl.Size = UDim2.new(1, -30, 1, 0)
    lbl.Position = UDim2.fromOffset(34, 0)

    btn.Activated:Connect(function()
        setTab(name)
    end)

    tabs[name] = { btn = btn, bar = bar, label = lbl, icons = icons }
end

makeTab("Kentang", 58, "grid")
makeTab("Shader", 98, "list")

-- readouts --------------------------------------------------------------
task.spawn(function()
    local frames, acc = 0, 0
    RunService.RenderStepped:Connect(function(dt)
        frames = frames + 1
        acc = acc + dt
        if acc >= 0.5 then
            fpsLabel.Text = string.format("FPS %d", math.floor(frames / acc + 0.5))
            frames, acc = 0, 0
        end
    end)

    while gui.Parent do
        local ping = nil
        pcall(function()
            ping = plr:GetNetworkPing()
        end)
        if not ping then
            pcall(function()
                ping = Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
            end)
        end
        if ping then
            pingLabel.Text = string.format("PING %dms", math.floor(ping * 1000 + 0.5))
        else
            pingLabel.Text = "PING --"
        end
        task.wait(1)
    end
end)

-- drag ------------------------------------------------------------------
local setMinimized
local NO_DRAG = { TextButton = true, ScrollingFrame = true }

local function isControl(obj)
    local node = obj
    while node and node ~= gui do
        if node:GetAttribute("control") then
            return true
        end
        if NO_DRAG[node.ClassName] then
            return true
        end
        node = node.Parent
    end
    return false
end

local function overWindow(x, y)
    local target = main.Visible and main or mini
    local pos = target.AbsolutePosition
    local size = target.AbsoluteSize
    return x >= pos.X and x <= pos.X + size.X and y >= pos.Y and y <= pos.Y + size.Y
end

local dragging = false
local dragMoved = false
local dragMini = false
local startPos = nil
local startInput = nil

UIS.InputBegan:Connect(function(input)
    if not gui.Enabled then
        return
    end
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
        return
    end
    local x, y = input.Position.X, input.Position.Y
    if not overWindow(x, y) then
        return
    end
    if isControl(input.Target) then
        return
    end
    dragging = true
    dragMoved = false
    dragMini = mini.Visible
    startPos = fit.Position
    startInput = Vector2.new(x, y)
end)

UIS.InputChanged:Connect(function(input)
    if not dragging then
        return
    end
    if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
        return
    end
    local d = Vector2.new(input.Position.X, input.Position.Y) - startInput
    if not dragMoved and d.Magnitude > 4 then
        dragMoved = true
    end
    if dragMoved then
        local s = math.max(uiScale.Scale, 0.01)
        fit.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X / s, startPos.Y.Scale, startPos.Y.Offset + d.Y / s)
    end
end)

UIS.InputEnded:Connect(function(input)
    if not dragging then
        return
    end
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
        return
    end
    dragging = false
    if not dragMoved and dragMini then
        setMinimized(false)
    end
end)

-- viewport --------------------------------------------------------------
local function refit()
    local w = mini.Visible and MINI or DESIGN_W
    local h = mini.Visible and MINI or DESIGN_H
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local s = math.min(1, (vp.X - 32) / w, (vp.Y - 32) / h)
    uiScale.Scale = math.max(0.35, s)
end

setMinimized = function(v)
    mini.Visible = v
    main.Visible = not v
    fit.Size = v and UDim2.fromOffset(MINI, MINI) or UDim2.fromOffset(DESIGN_W, DESIGN_H)
    refit()
end

iconBtn("−", -64, function()
    setMinimized(true)
end)
iconBtn("×", -38, function()
    gui.Enabled = false
end)

if cam then
    cam:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    cam = workspace.CurrentCamera
    refit()
end)

UIS.InputBegan:Connect(function(input, gpe)
    if gpe then
        return
    end
    if input.KeyCode == Enum.KeyCode.RightShift then
        gui.Enabled = not gui.Enabled
    end
end)

refit()
setTab("Kentang")
paintMode()
applyShader(S, 0.5)

print("[Potato Hub] loaded - RightShift to toggle")
