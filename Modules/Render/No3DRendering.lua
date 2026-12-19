local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addTextboxOption = UI.addTextboxOption
local addSliderOption = UI.addSliderOption
local saveConfig = VH.Config.saveConfig

registerModule("Render", "No 3D Rendering", 440, 50, true, S.No3DRender, function(v)
    S.No3DRender = v
    if Utils.toggleNo3DRenderCover then
        Utils.toggleNo3DRenderCover(v)
    else
        pcall(function() Services.RunService:Set3dRenderingEnabled(not v) end)
    end
    saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "Pause screen")
    addToggleOption(drawer, "Disable Cover", S.No3DRenderDisableCover or false, function(v)
        S.No3DRenderDisableCover = v
        if S.No3DRender and Utils.toggleNo3DRenderCover then
            Utils.toggleNo3DRenderCover(true)
        end
        saveConfig()
    end)

    addTextboxOption(drawer, "Custom Cover ID (e.g. 6723684726)", "6723684726", function(txt)
        S.No3DRenderCustomCover = txt
        if S.No3DRender and Utils.toggleNo3DRenderCover then
            Utils.toggleNo3DRenderCover(true)
        end
        saveConfig()
    end, S.No3DRenderCustomCover or "")
    UI.addSectionHeader(drawer, "Power saving")
    if not getfpscap or not setfpscap then UI.addInfoRowOption(drawer, "FPS cap", "Unavailable") end
    addToggleOption(drawer, "Ultra Low Power (Cap FPS)", S.No3DRenderCapFPS ~= false, function(v)
        S.No3DRenderCapFPS = v
        if S.No3DRender then Utils.syncIdleQuality(S) end
        saveConfig()
    end)

    if addSliderOption then
        addSliderOption(drawer, "Target Idle FPS", 5, 60, S.No3DRenderTargetFPS or 15, function(val)
            S.No3DRenderTargetFPS = val
            if S.No3DRender then Utils.syncIdleQuality(S) end
            saveConfig()
        end)
    end

    addToggleOption(drawer, "Reduce Quality to Min", S.No3DRenderReduceQuality ~= false, function(v)
        S.No3DRenderReduceQuality = v
        if S.No3DRender then Utils.syncIdleQuality(S) end
        saveConfig()
    end)


end, false)
