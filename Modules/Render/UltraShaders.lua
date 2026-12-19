local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Lighting = Services.Lighting
local Players = Services.Players
local RunService = Services.RunService
local Workspace = Services.Workspace
local LP = Services.LP

local notify = Utils.notify
local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local saveConfig = VH.Config.saveConfig

local TIME_KEYFRAMES = {
    {
        Hour = 0.0, Brightness = 0.65,
        Ambient = Color3.fromRGB(16, 20, 34), OutdoorAmbient = Color3.fromRGB(34, 42, 68),
        ColorShift_Top = Color3.fromRGB(120, 150, 225), ColorShift_Bottom = Color3.fromRGB(18, 24, 44),
        AtmoDensity = 0.28, AtmoColor = Color3.fromRGB(36, 48, 82), AtmoDecay = Color3.fromRGB(16, 22, 42),
        AtmoGlare = 0.25, AtmoHaze = 1.45, CloudColor = Color3.fromRGB(58, 70, 108),
        FilmicTint = Color3.fromRGB(214, 228, 255), BaseExposure = 0.22
    },
    {
        Hour = 5.2, Brightness = 1.15,
        Ambient = Color3.fromRGB(24, 28, 46), OutdoorAmbient = Color3.fromRGB(54, 64, 96),
        ColorShift_Top = Color3.fromRGB(185, 175, 225), ColorShift_Bottom = Color3.fromRGB(28, 36, 62),
        AtmoDensity = 0.34, AtmoColor = Color3.fromRGB(92, 104, 152), AtmoDecay = Color3.fromRGB(48, 52, 88),
        AtmoGlare = 0.42, AtmoHaze = 1.85, CloudColor = Color3.fromRGB(145, 138, 178),
        FilmicTint = Color3.fromRGB(232, 234, 255), BaseExposure = 0.16
    },
    {
        Hour = 6.6, Brightness = 2.95,
        Ambient = Color3.fromRGB(34, 34, 46), OutdoorAmbient = Color3.fromRGB(86, 92, 114),
        ColorShift_Top = Color3.fromRGB(255, 205, 165), ColorShift_Bottom = Color3.fromRGB(48, 58, 86),
        AtmoDensity = 0.35, AtmoColor = Color3.fromRGB(235, 188, 162), AtmoDecay = Color3.fromRGB(128, 114, 146),
        AtmoGlare = 0.56, AtmoHaze = 1.90, CloudColor = Color3.fromRGB(255, 214, 188),
        FilmicTint = Color3.fromRGB(255, 232, 214), BaseExposure = 0.10
    },
    {
        Hour = 12.5, Brightness = 4.10,
        Ambient = Color3.fromRGB(30, 36, 48), OutdoorAmbient = Color3.fromRGB(88, 104, 132),
        ColorShift_Top = Color3.fromRGB(255, 246, 232), ColorShift_Bottom = Color3.fromRGB(46, 64, 94),
        AtmoDensity = 0.27, AtmoColor = Color3.fromRGB(194, 216, 244), AtmoDecay = Color3.fromRGB(98, 126, 168),
        AtmoGlare = 0.36, AtmoHaze = 1.45, CloudColor = Color3.fromRGB(255, 253, 248),
        FilmicTint = Color3.fromRGB(255, 250, 246), BaseExposure = 0.04
    },
    {
        Hour = 16.5, Brightness = 3.85,
        Ambient = Color3.fromRGB(26, 31, 42), OutdoorAmbient = Color3.fromRGB(78, 92, 118),
        ColorShift_Top = Color3.fromRGB(255, 226, 190), ColorShift_Bottom = Color3.fromRGB(42, 56, 84),
        AtmoDensity = 0.33, AtmoColor = Color3.fromRGB(204, 216, 236), AtmoDecay = Color3.fromRGB(102, 122, 156),
        AtmoGlare = 0.48, AtmoHaze = 1.75, CloudColor = Color3.fromRGB(255, 242, 228),
        FilmicTint = Color3.fromRGB(255, 246, 238), BaseExposure = 0.08
    },
    {
        Hour = 17.8, Brightness = 2.85,
        Ambient = Color3.fromRGB(32, 28, 42), OutdoorAmbient = Color3.fromRGB(82, 78, 104),
        ColorShift_Top = Color3.fromRGB(255, 182, 132), ColorShift_Bottom = Color3.fromRGB(44, 52, 82),
        AtmoDensity = 0.37, AtmoColor = Color3.fromRGB(242, 174, 138), AtmoDecay = Color3.fromRGB(124, 96, 132),
        AtmoGlare = 0.62, AtmoHaze = 2.05, CloudColor = Color3.fromRGB(255, 194, 162),
        FilmicTint = Color3.fromRGB(255, 222, 196), BaseExposure = 0.12
    },
    {
        Hour = 19.2, Brightness = 1.05,
        Ambient = Color3.fromRGB(20, 24, 40), OutdoorAmbient = Color3.fromRGB(44, 52, 82),
        ColorShift_Top = Color3.fromRGB(152, 168, 228), ColorShift_Bottom = Color3.fromRGB(22, 28, 52),
        AtmoDensity = 0.31, AtmoColor = Color3.fromRGB(62, 74, 118), AtmoDecay = Color3.fromRGB(28, 34, 64),
        AtmoGlare = 0.32, AtmoHaze = 1.65, CloudColor = Color3.fromRGB(88, 96, 138),
        FilmicTint = Color3.fromRGB(218, 230, 255), BaseExposure = 0.19
    },
    {
        Hour = 24.0, Brightness = 0.65,
        Ambient = Color3.fromRGB(16, 20, 34), OutdoorAmbient = Color3.fromRGB(34, 42, 68),
        ColorShift_Top = Color3.fromRGB(120, 150, 225), ColorShift_Bottom = Color3.fromRGB(18, 24, 44),
        AtmoDensity = 0.28, AtmoColor = Color3.fromRGB(36, 48, 82), AtmoDecay = Color3.fromRGB(16, 22, 42),
        AtmoGlare = 0.25, AtmoHaze = 1.45, CloudColor = Color3.fromRGB(58, 70, 108),
        FilmicTint = Color3.fromRGB(214, 228, 255), BaseExposure = 0.22
    }
}

local function sampleTimeProfile(clockTime)
    local hour = clockTime % 24
    for i = 1, #TIME_KEYFRAMES - 1 do
        local a = TIME_KEYFRAMES[i]
        local b = TIME_KEYFRAMES[i + 1]
        if hour >= a.Hour and hour <= b.Hour then
            local rawAlpha = (hour - a.Hour) / math.max(b.Hour - a.Hour, 0.0001)
            local alpha = rawAlpha * rawAlpha * (3 - 2 * rawAlpha)
            return {
                Brightness = a.Brightness + (b.Brightness - a.Brightness) * alpha,
                Ambient = a.Ambient:Lerp(b.Ambient, alpha),
                OutdoorAmbient = a.OutdoorAmbient:Lerp(b.OutdoorAmbient, alpha),
                ColorShift_Top = a.ColorShift_Top:Lerp(b.ColorShift_Top, alpha),
                ColorShift_Bottom = a.ColorShift_Bottom:Lerp(b.ColorShift_Bottom, alpha),
                AtmoDensity = a.AtmoDensity + (b.AtmoDensity - a.AtmoDensity) * alpha,
                AtmoColor = a.AtmoColor:Lerp(b.AtmoColor, alpha),
                AtmoDecay = a.AtmoDecay:Lerp(b.AtmoDecay, alpha),
                AtmoGlare = a.AtmoGlare + (b.AtmoGlare - a.AtmoGlare) * alpha,
                AtmoHaze = a.AtmoHaze + (b.AtmoHaze - a.AtmoHaze) * alpha,
                CloudColor = a.CloudColor:Lerp(b.CloudColor, alpha),
                FilmicTint = a.FilmicTint:Lerp(b.FilmicTint, alpha),
                BaseExposure = a.BaseExposure + (b.BaseExposure - a.BaseExposure) * alpha
            }
        end
    end
    return TIME_KEYFRAMES[1]
end

local savedSnapshot = nil
local createdInstances = {}
local shaderConns = {}
local modifiedParts = setmetatable({}, { __mode = "k" })
local filmicColorRef = nil
local lensDofRef = nil
local sunRaysRef = nil
local atmosphereRef = nil
local cloudsRef = nil

local function trackCreated(inst)
    createdInstances[#createdInstances + 1] = inst
    return inst
end

local shaderGeneration = 0
local function restoreOriginalEnvironment()
    shaderGeneration = shaderGeneration + 1
    for _, c in ipairs(shaderConns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(shaderConns)

    for _, inst in ipairs(createdInstances) do
        pcall(function()
            if inst and inst.Parent then inst:Destroy() end
        end)
    end
    table.clear(createdInstances)

    filmicColorRef = nil
    lensDofRef = nil
    sunRaysRef = nil
    atmosphereRef = nil
    cloudsRef = nil

    for part, orig in pairs(modifiedParts) do
        pcall(function()
            if part and part.Parent then
                if orig.applied and part.Reflectance == orig.applied then part.Reflectance = orig.Reflectance end
                Utils.renderLayer(part, "CastShadow", "shader", nil)
            end
        end)
    end
    table.clear(modifiedParts)

    if savedSnapshot then
        pcall(function()
            Lighting.Brightness = savedSnapshot.Brightness
            Lighting.Ambient = savedSnapshot.Ambient
            Lighting.OutdoorAmbient = savedSnapshot.OutdoorAmbient
            Lighting.ColorShift_Top = savedSnapshot.ColorShift_Top
            Lighting.ColorShift_Bottom = savedSnapshot.ColorShift_Bottom
            Lighting.ExposureCompensation = savedSnapshot.ExposureCompensation
            Lighting.EnvironmentDiffuseScale = savedSnapshot.EnvironmentDiffuseScale
            Lighting.EnvironmentSpecularScale = savedSnapshot.EnvironmentSpecularScale
            Utils.renderLayer(Lighting, "GlobalShadows", "shader", nil)
            Lighting.ShadowSoftness = savedSnapshot.ShadowSoftness
            if savedSnapshot.Technology then
                Lighting.Technology = savedSnapshot.Technology
            end
        end)

        for _, entry in ipairs(savedSnapshot.HiddenEffects) do
            pcall(function()
                if entry.obj then
                    if entry.obj:IsA("PostEffect") then
                        Utils.renderLayer(entry.obj, "Enabled", "shader", nil)
                    elseif entry.obj:IsA("Clouds") then
                        entry.obj.Enabled = entry.wasEnabled
                    elseif entry.parent then
                        entry.obj.Parent = entry.parent
                    end
                end
            end)
        end

        if savedSnapshot.Terrain then
            local terrain = savedSnapshot.Terrain.object
            if terrain then
                pcall(function()
                    terrain.WaterColor = savedSnapshot.Terrain.WaterColor
                    Utils.renderLayer(terrain, "WaterReflectance", "shader", nil)
                    terrain.WaterTransparency = savedSnapshot.Terrain.WaterTransparency
                    Utils.renderLayer(terrain, "WaterWaveSize", "shader", nil)
                    Utils.renderLayer(terrain, "WaterWaveSpeed", "shader", nil)
                end)
            end
        end

        savedSnapshot = nil
    end
end

local looks = {"Classic", "Golden hour", "Blue hour", "Soft film", "Silver print", "Sea glass", "Dusk"}
local grades = {
    {20, 14}, {14, 22, Color3.fromRGB(255, 222, 185)},
    {18, 4, Color3.fromRGB(182, 210, 255)}, {7, -8, Color3.fromRGB(255, 238, 226)},
    {26, -100, Color3.fromRGB(241, 247, 255)},
    {9, 6, Color3.fromRGB(233, 255, 245)}, {22, -12, Color3.fromRGB(225, 215, 255)}
}
local function currentLook()
    return table.find(looks, S.ShaderLook) or 1
end

local function applyShaders()
    restoreOriginalEnvironment()

    local snap = {
        Brightness = Lighting.Brightness,
        Ambient = Lighting.Ambient,
        OutdoorAmbient = Lighting.OutdoorAmbient,
        ColorShift_Top = Lighting.ColorShift_Top,
        ColorShift_Bottom = Lighting.ColorShift_Bottom,
        ExposureCompensation = Lighting.ExposureCompensation,
        EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
        EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
        ShadowSoftness = Lighting.ShadowSoftness,
        HiddenEffects = {},
        Terrain = nil
    }
    savedSnapshot = snap
    pcall(function() snap.Technology = Lighting.Technology end)

    for _, child in ipairs(Lighting:GetChildren()) do
        if child:IsA("PostEffect") then
            table.insert(snap.HiddenEffects, { obj = child, wasEnabled = child.Enabled })
            Utils.renderLayer(child, "Enabled", "shader", false)
        elseif child:IsA("Atmosphere") then
            table.insert(snap.HiddenEffects, { obj = child, parent = child.Parent })
            child.Parent = nil
        elseif child:IsA("Sky") and S.ShaderOverrideSky ~= false and not S.SkyboxChangerActive then
            table.insert(snap.HiddenEffects, { obj = child, parent = child.Parent })
            child.Parent = nil
        end
    end

    local Terrain = Workspace:FindFirstChildOfClass("Terrain")
    if Terrain then
        snap.Terrain = {
            object = Terrain,
            WaterColor = Terrain.WaterColor,
            WaterReflectance = Terrain.WaterReflectance,
            WaterTransparency = Terrain.WaterTransparency,
            WaterWaveSize = Terrain.WaterWaveSize,
            WaterWaveSpeed = Terrain.WaterWaveSpeed
        }
        for _, child in ipairs(Terrain:GetChildren()) do
            if child:IsA("Clouds") then
                table.insert(snap.HiddenEffects, { obj = child, wasEnabled = child.Enabled })
                child.Enabled = false
            end
        end
    end

    pcall(function() Lighting.Technology = Enum.Technology.Future end)
    Lighting.EnvironmentDiffuseScale = 1.0
    Lighting.EnvironmentSpecularScale = 1.0
    Utils.renderLayer(Lighting, "GlobalShadows", "shader", true)
    Lighting.ShadowSoftness = 0.14

    if S.ShaderOverrideSky ~= false and not S.SkyboxChangerActive then
        local sky = trackCreated(Instance.new("Sky"))
        sky.Name = "Mizu_UltraSky"
        sky.SkyboxBk = "rbxassetid://6444884337"
        sky.SkyboxDn = "rbxassetid://6444884785"
        sky.SkyboxFt = "rbxassetid://6444884337"
        sky.SkyboxLf = "rbxassetid://6444884337"
        sky.SkyboxRt = "rbxassetid://6444884337"
        sky.SkyboxUp = "rbxassetid://6412503613"
        sky.SunTextureId = "rbxassetid://6196665106"
        sky.MoonTextureId = "rbxassetid://6444320592"
        sky.SunAngularSize = 13
        sky.MoonAngularSize = 11
        sky.StarCount = 4500
        sky.CelestialBodiesShown = true
        sky.Parent = Lighting
    end

    if Terrain then
        local clouds = trackCreated(Instance.new("Clouds"))
        clouds.Name = "Mizu_VolumetricClouds"
        clouds.Cover = 0.56
        clouds.Density = 0.68
        clouds.Color = Color3.fromRGB(255, 242, 228)
        clouds.Enabled = true
        clouds.Parent = Terrain
        cloudsRef = clouds

        Terrain.WaterColor = Color3.fromRGB(18, 56, 74)
        Utils.renderLayer(Terrain, "WaterReflectance", "shader", 1.0)
        Terrain.WaterTransparency = 0.86
        Utils.renderLayer(Terrain, "WaterWaveSize", "shader", 0.16)
        Utils.renderLayer(Terrain, "WaterWaveSpeed", "shader", 11)
    end

    local atmo = trackCreated(Instance.new("Atmosphere"))
    atmo.Name = "Mizu_RealisticAtmosphere"
    atmo.Offset = 0.22
    atmo.Parent = Lighting
    atmosphereRef = atmo

    local filmic = trackCreated(Instance.new("ColorCorrectionEffect"))
    filmic.Name = "Mizu_FilmicGrade"
    filmic.Brightness = 0.015
    filmic.Contrast = (S.ShaderContrast or 20) / 100
    filmic.Saturation = (S.ShaderSaturation or 14) / 100
    filmic.Parent = Lighting
    filmicColorRef = filmic

    local shadowDepth = trackCreated(Instance.new("ColorCorrectionEffect"))
    shadowDepth.Name = "Mizu_ShadowDepth"
    shadowDepth.Brightness = -0.02
    shadowDepth.Contrast = 0.11
    shadowDepth.Saturation = -0.03
    shadowDepth.TintColor = Color3.fromRGB(242, 248, 255)
    shadowDepth.Parent = Lighting

    local warmHighlights = trackCreated(Instance.new("ColorCorrectionEffect"))
    warmHighlights.Name = "Mizu_WarmHighlights"
    warmHighlights.Brightness = 0.01
    warmHighlights.Contrast = 0.06
    warmHighlights.Saturation = 0.05
    warmHighlights.TintColor = Color3.fromRGB(255, 249, 242)
    warmHighlights.Parent = Lighting

    local softBloom = trackCreated(Instance.new("BloomEffect"))
    softBloom.Name = "Mizu_SpecularBloom"
    softBloom.Intensity = 0.56
    softBloom.Size = 26
    softBloom.Threshold = 1.28
    softBloom.Parent = Lighting

    local halation = trackCreated(Instance.new("BloomEffect"))
    halation.Name = "Mizu_HalationGlow"
    halation.Intensity = 0.22
    halation.Size = 56
    halation.Threshold = 2.05
    halation.Parent = Lighting

    local sunRays = trackCreated(Instance.new("SunRaysEffect"))
    sunRays.Name = "Mizu_GodRays"
    sunRays.Intensity = 0.16
    sunRays.Spread = 0.82
    sunRays.Enabled = (S.ShaderSunRays ~= false)
    sunRays.Parent = Lighting
    sunRaysRef = sunRays

    local dof = trackCreated(Instance.new("DepthOfFieldEffect"))
    dof.Name = "Mizu_LensDOF"
    dof.FarIntensity = 0.10
    dof.FocusDistance = 45
    dof.InFocusRadius = 40
    dof.NearIntensity = 0.12
    dof.Enabled = (S.ShaderDOF ~= false)
    dof.Parent = Lighting
    lensDofRef = dof

    local microBlur = trackCreated(Instance.new("BlurEffect"))
    microBlur.Name = "Mizu_AntiAliasSoftness"
    microBlur.Size = 1.0
    microBlur.Parent = Lighting

    local initialProfile = sampleTimeProfile(S.ShaderFollowMapTime ~= false and Lighting.ClockTime or 16.5)
    Lighting.Brightness = initialProfile.Brightness
    Lighting.Ambient = initialProfile.Ambient
    Lighting.OutdoorAmbient = initialProfile.OutdoorAmbient
    Lighting.ColorShift_Top = initialProfile.ColorShift_Top
    Lighting.ColorShift_Bottom = initialProfile.ColorShift_Bottom
    Lighting.ExposureCompensation = initialProfile.BaseExposure
    atmo.Density = (S.ShaderAtmoHaze ~= false) and initialProfile.AtmoDensity or 0.15
    atmo.Color = initialProfile.AtmoColor
    atmo.Decay = initialProfile.AtmoDecay
    atmo.Glare = (S.ShaderAtmoHaze ~= false) and initialProfile.AtmoGlare or 0
    atmo.Haze = (S.ShaderAtmoHaze ~= false) and initialProfile.AtmoHaze or 0
    filmic.TintColor = initialProfile.FilmicTint
    if cloudsRef then cloudsRef.Color = initialProfile.CloudColor end

    local function enhancePartSurface(obj)
        if S.ShaderMaterialEnhance == false then return end
        if obj:IsA("BasePart") then
            if not modifiedParts[obj] then
                modifiedParts[obj] = { Reflectance = obj.Reflectance }
            end
            if obj.Transparency < 0.75 and obj.Size.Magnitude > 1.2 then
                local lag = State.lagReducerOriginals
                if S.GraphicsReducer and S.LagReduceShadows and lag then
                    local entry = lag.instances[obj] or {}
                    if entry.CastShadow == nil then entry.CastShadow = obj.CastShadow end
                    lag.instances[obj] = entry
                    Utils.renderLayer(obj, "CastShadow", "reducer", false)
                end
                Utils.renderLayer(obj, "CastShadow", "shader", true)
            end
            if obj.Material == Enum.Material.SmoothPlastic and obj.Reflectance == 0 then
                obj.Reflectance = 0.045
            elseif obj.Material == Enum.Material.Metal and obj.Reflectance < 0.28 then
                obj.Reflectance = 0.28
            elseif obj.Material == Enum.Material.Glass then
                obj.Reflectance = math.max(obj.Reflectance, 0.38)
            end
            modifiedParts[obj].applied = obj.Reflectance
        end
    end

    if S.ShaderMaterialEnhance ~= false then
        local version = shaderGeneration
        table.insert(shaderConns, Workspace.DescendantAdded:Connect(function(obj)
            if version == shaderGeneration then enhancePartSurface(obj) end
        end))
        Utils.visitScene(Workspace, function()
            return version == shaderGeneration and State.uiRunning
        end, enhancePartSurface)
    end

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    rayParams.IgnoreWater = true

    local function updateFilter()
        local f = {}
        if LP and LP.Character then table.insert(f, LP.Character) end
        rayParams.FilterDescendantsInstances = f
    end
    if LP then
        table.insert(shaderConns, LP.CharacterAdded:Connect(updateFilter))
    end
    updateFilter()

    local currentExposure = initialProfile.BaseExposure
    local currentSunRayIntensity = 0.16
    local currentFocusDist = 45
    local rayTimer = 0
    local overheadHit = nil
    local sunBlockedHit = nil
    local cachedFocusDist = 85

    table.insert(shaderConns, RunService.RenderStepped:Connect(function(dt)
        if not S.UltraShadersActive or not State.uiRunning then return end
        local cam = Workspace.CurrentCamera
        if not cam then return end

        local camPos = cam.CFrame.Position
        local camLook = cam.CFrame.LookVector
        local profile = sampleTimeProfile(S.ShaderFollowMapTime ~= false and Lighting.ClockTime or 16.5)

        local clock = (S.ShaderFollowMapTime ~= false and Lighting.ClockTime or 16.5) % 24
        local isNight = (clock >= 19.2 or clock < 5.4)
        local lightDir = isNight and Lighting:GetMoonDirection() or Lighting:GetSunDirection()

        rayTimer = rayTimer + dt
        if rayTimer >= 0.065 then
            rayTimer = 0
            overheadHit = Workspace:Raycast(camPos, Vector3.new(0, 65, 0), rayParams)
            sunBlockedHit = Workspace:Raycast(camPos, lightDir * 120, rayParams)
            if S.ShaderDOF ~= false then
                local centerRay = Workspace:Raycast(camPos, camLook * 250, rayParams)
                cachedFocusDist = centerRay and centerRay.Distance or 85
            end
        end

        local lightDot = math.clamp(camLook:Dot(lightDir), -1, 1)
        local lightAlignment = math.max(0, lightDot) ^ 2.4

        if sunRaysRef then
            sunRaysRef.Enabled = S.ShaderSunRays ~= false and not (S.GraphicsReducer and S.LagReduceEffects)
            if sunRaysRef.Enabled then
                local maxRayBoost = isNight and 0.14 or 0.30
                local targetSunRays = 0.07 + (lightAlignment * maxRayBoost)
                currentSunRayIntensity = currentSunRayIntensity + (targetSunRays - currentSunRayIntensity) * math.clamp(dt * 5, 0, 1)
                sunRaysRef.Intensity = currentSunRayIntensity
            end
        end

        if atmosphereRef and S.ShaderAtmoHaze ~= false then
            atmosphereRef.Glare = profile.AtmoGlare + (lightAlignment * (isNight and 0.20 or 0.42))
        end

        local lerpSpeed = S.UIAnimations == false and 1 or 1 - math.exp(-3.5 * dt)
        Lighting.Brightness = Lighting.Brightness + (profile.Brightness - Lighting.Brightness) * lerpSpeed
        Lighting.ColorShift_Top = Lighting.ColorShift_Top:Lerp(profile.ColorShift_Top, lerpSpeed)
        Lighting.ColorShift_Bottom = Lighting.ColorShift_Bottom:Lerp(profile.ColorShift_Bottom, lerpSpeed)

        if S.ShaderDynamicAmbience ~= false and overheadHit then
            local indoorAmb = profile.Ambient:Lerp(Color3.fromRGB(42, 46, 58), 0.45)
            local indoorOutAmb = profile.OutdoorAmbient:Lerp(Color3.fromRGB(56, 62, 76), 0.5)
            Lighting.Ambient = Lighting.Ambient:Lerp(indoorAmb, lerpSpeed)
            Lighting.OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(indoorOutAmb, lerpSpeed)
        else
            Lighting.Ambient = Lighting.Ambient:Lerp(profile.Ambient, lerpSpeed)
            Lighting.OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(profile.OutdoorAmbient, lerpSpeed)
        end

        if atmosphereRef then
            if S.ShaderAtmoHaze ~= false then
                atmosphereRef.Density = atmosphereRef.Density + (profile.AtmoDensity - atmosphereRef.Density) * lerpSpeed
                atmosphereRef.Haze = atmosphereRef.Haze + (profile.AtmoHaze - atmosphereRef.Haze) * lerpSpeed
                atmosphereRef.Color = atmosphereRef.Color:Lerp(profile.AtmoColor, lerpSpeed)
                atmosphereRef.Decay = atmosphereRef.Decay:Lerp(profile.AtmoDecay, lerpSpeed)
            else
                atmosphereRef.Density = 0.15
                atmosphereRef.Haze = 0
                atmosphereRef.Glare = 0
            end
        end

        if cloudsRef then
            cloudsRef.Color = cloudsRef.Color:Lerp(profile.CloudColor, lerpSpeed)
        end

        if filmicColorRef then
            local grade = grades[currentLook()]
            local tint = grade[3] and profile.FilmicTint:Lerp(grade[3], 0.48) or profile.FilmicTint
            filmicColorRef.TintColor = filmicColorRef.TintColor:Lerp(tint, lerpSpeed)
            filmicColorRef.Contrast = (S.ShaderContrast or 20) / 100
            filmicColorRef.Saturation = (S.ShaderSaturation or 14) / 100
        end

        if S.ShaderDynamicExposure ~= false then
            local targetExposure = profile.BaseExposure
            if overheadHit then
                targetExposure = 0.52
            elseif sunBlockedHit and not isNight then
                targetExposure = profile.BaseExposure + 0.15
            else
                targetExposure = profile.BaseExposure - (lightAlignment * (profile.BaseExposure - (-0.45)))
            end
            currentExposure = currentExposure + (targetExposure - currentExposure) * math.clamp(dt * 4.0, 0, 1)
        else
            currentExposure = initialProfile.BaseExposure
        end
        Lighting.ExposureCompensation = currentExposure + (S.ShaderExposureOffset or 0) / 100

        if lensDofRef then
            lensDofRef.Enabled = S.ShaderDOF ~= false and not S.NoBlur and not (S.GraphicsReducer and S.LagReduceEffects)
            if lensDofRef.Enabled then
                local clampedTarget = math.clamp(cachedFocusDist, 12, 180)
                currentFocusDist = currentFocusDist + (clampedTarget - currentFocusDist) * math.clamp(dt * 6, 0, 1)
                lensDofRef.FocusDistance = currentFocusDist
                lensDofRef.InFocusRadius = math.clamp(currentFocusDist * 0.68, 22, 95)
            end
        end
    end))
end

Utils.registerCleanup("UltraShaders", restoreOriginalEnvironment)

registerModule("Render", "Ultra Shaders", 440, 50, true, S.UltraShadersActive, function(v)
    S.UltraShadersActive = v
    if v then
        applyShaders()
        notify("Ultra Shaders V5.2 enabled!", Color3.fromRGB(50, 195, 75))
    else
        restoreOriginalEnvironment()
        notify("Ultra Shaders disabled & lighting restored.", Color3.fromRGB(241, 196, 15))
    end
    saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "Color grading")
    local contrast, saturation
    UI.addDropdownOption(drawer, "Film stock", looks, currentLook(), function(i)
        S.ShaderLook = looks[i]
        S.ShaderContrast, S.ShaderSaturation = grades[i][1], grades[i][2]
        contrast.Set(S.ShaderContrast)
        saturation.Set(S.ShaderSaturation)
        saveConfig()
    end)
    contrast = addSliderOption(drawer, "Contrast (%)", 0, 60, S.ShaderContrast or 20, function(v)
        S.ShaderContrast = v
        saveConfig()
    end)
    saturation = addSliderOption(drawer, "Saturation (%)", -100, 60, S.ShaderSaturation or 14, function(v)
        S.ShaderSaturation = v
        saveConfig()
    end)
    addSliderOption(drawer, "Exposure bias (%)", -100, 100, S.ShaderExposureOffset or 0, function(v)
        S.ShaderExposureOffset = v
        saveConfig()
    end, 0)
    UI.addSectionHeader(drawer, "Sky & lighting")
    addToggleOption(drawer, "Follow Map ClockTime", S.ShaderFollowMapTime ~= false, function(v) S.ShaderFollowMapTime = v; saveConfig() end)
    addToggleOption(drawer, "Override Skybox", S.ShaderOverrideSky ~= false, function(v)
        S.ShaderOverrideSky = v
        saveConfig()
        if S.UltraShadersActive then applyShaders() end
    end)
    addToggleOption(drawer, "Dynamic Auto-Exposure", S.ShaderDynamicExposure ~= false, function(v) S.ShaderDynamicExposure = v; saveConfig() end)
    addToggleOption(drawer, "Dynamic Indoor Ambience", S.ShaderDynamicAmbience ~= false, function(v) S.ShaderDynamicAmbience = v; saveConfig() end)
    UI.addSectionHeader(drawer, "Lens & surfaces")
    addToggleOption(drawer, "Volumetric God-Rays", S.ShaderSunRays ~= false, function(v) S.ShaderSunRays = v; saveConfig() end)
    addToggleOption(drawer, "Camera Depth of Field", S.ShaderDOF ~= false, function(v) S.ShaderDOF = v; saveConfig() end)
    addToggleOption(drawer, "Enhance PBR Reflections", S.ShaderMaterialEnhance ~= false, function(v)
        S.ShaderMaterialEnhance = v
        if S.UltraShadersActive then applyShaders() end
        saveConfig()
    end)
    addToggleOption(drawer, "Atmospheric Haze", S.ShaderAtmoHaze ~= false, function(v) S.ShaderAtmoHaze = v; saveConfig() end)
end, false)
