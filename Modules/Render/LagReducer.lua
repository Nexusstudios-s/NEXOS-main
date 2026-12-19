local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local toggleGraphicsReducer = Utils.toggleGraphicsReducer

local registerModule = UI.registerModule

local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption

local saveConfig = VH.Config.saveConfig
local capRevision = 0

registerModule("Render", "Lag Reducer", 440, 50, true, S.GraphicsReducer, function(v)
    capRevision += 1
    toggleGraphicsReducer(v)
    saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "Performance")
    addSliderOption(drawer, "FPS limit", 15, 360, S.FPSCap or 60, function(v)
        S.FPSCap = v
        capRevision += 1
        local current = capRevision
        task.delay(0.12, function()
            if current ~= capRevision or not State.uiRunning then return end
            if S.GraphicsReducer then Utils.syncLagCap(true) end
            saveConfig()
        end)
    end)
    UI.addSectionHeader(drawer, "Map detail")
    addToggleOption(drawer, "Simplify materials", S.LagReducePotatoMode, function(v)
        S.LagReducePotatoMode = v
        if S.GraphicsReducer then toggleGraphicsReducer(true) end
        saveConfig()
    end)
    addToggleOption(drawer, "Disable Game Shadows", S.LagReduceShadows, function(v)
        S.LagReduceShadows = v
        if S.GraphicsReducer then toggleGraphicsReducer(true) end
        saveConfig()
    end)
    addToggleOption(drawer, "Disable Decals & Textures", S.LagReduceDecals, function(v)
        S.LagReduceDecals = v
        if S.GraphicsReducer then toggleGraphicsReducer(true) end
        saveConfig()
    end)
    addToggleOption(drawer, "Simplify water", S.LagReduceWater ~= false, function(v)
        S.LagReduceWater = v
        if S.GraphicsReducer then Utils.syncLagWater(true) end
        saveConfig()
    end)
    UI.addSectionHeader(drawer, "Effects")
    addToggleOption(drawer, "Disable Particles & Sparks", S.LagReduceParticles, function(v)
        S.LagReduceParticles = v
        Utils.syncParticles()
        saveConfig()
    end)
    addToggleOption(drawer, "Disable Lighting Post-FX", S.LagReduceEffects, function(v)
        S.LagReduceEffects = v
        if S.GraphicsReducer then toggleGraphicsReducer(true) end
        saveConfig()
    end)
end, false)

if S.GraphicsReducer then
    toggleGraphicsReducer(true)
end

registerModule("Render", "No Particles", 440, 50, true, S.NoParticles == true, function(enabled)
    S.NoParticles = enabled
    Utils.syncParticles()
    saveConfig()
end)
Utils.syncParticles()
