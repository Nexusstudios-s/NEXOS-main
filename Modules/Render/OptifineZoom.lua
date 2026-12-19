local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local UserInputService = Services.UserInputService
local ContextActionService = game:GetService("ContextActionService")
local RunService = Services.RunService
local Workspace = Services.Workspace
local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local addDropdownOption = UI.addDropdownOption
local addKeybindOption = UI.addKeybindOption
local saveConfig = VH.Config and VH.Config.saveConfig
local notify = Utils.notify

S.OptifineZoomEnabled = (S.OptifineZoomEnabled == true)
S.OptifineZoomMode = S.OptifineZoomMode or "Hold Key" -- "Hold Key" | "Toggle Key" | "Direct On/Off"
S.OptifineZoomKey = (typeof(S.OptifineZoomKey) == "EnumItem" and S.OptifineZoomKey) or Enum.KeyCode.C
S.OptifineZoomFOV = math.clamp(tonumber(S.OptifineZoomFOV) or 18, 1, 65)
S.OptifineZoomSmoothness = math.clamp(tonumber(S.OptifineZoomSmoothness) or 14, 4, 30)
S.OptifineZoomSmoothCam = (S.OptifineZoomSmoothCam ~= false)
S.OptifineZoomScroll = (S.OptifineZoomScroll ~= false)
S.OptifineZoomReach = math.clamp(tonumber(S.OptifineZoomReach) or 0, 0, 172)

local RENDER_BIND_NAME = "NexOs_OptifineZoom"
local SCROLL_ACTION_NAME = "NexOs_OptifineZoomScroll"
local renderBound = false
local scrollBound = false
local isKeyDownZooming = false
local isToggleZoomed = false
local mobileHoldOverride = false
local zoomWanted = false
State.optifineZoomWanted = false
local curFov = 70
local curReach = 0
local savedBaseFov = 70
local savedMouseSens = nil
local fovSliderRef = nil
local conns = {}

local function getCurrentCamera()
    return Workspace.CurrentCamera or Services.Camera
end

local function getBaseFov()
    if S.CameraFOV and S.CameraFOV ~= 70 then
        return math.clamp(S.CameraFOV, 10, 120)
    end
    return savedBaseFov or 70
end

local function unbindScrollCapture()
    if scrollBound then
        pcall(function() ContextActionService:UnbindAction(SCROLL_ACTION_NAME) end)
        scrollBound = false
    end
end

local function bindScrollCapture()
    if scrollBound or not S.OptifineZoomScroll then return end
    scrollBound = true
    pcall(function()
        ContextActionService:BindActionAtPriority(SCROLL_ACTION_NAME, function(_, _, inputObj)
            if (not S.OptifineZoomEnabled and not mobileHoldOverride) or not zoomWanted or not S.OptifineZoomScroll then
                return Enum.ContextActionResult.Pass
            end
            if inputObj and inputObj.UserInputType == Enum.UserInputType.MouseWheel then
                local step = (inputObj.Position.Z > 0) and -3 or 3
                S.OptifineZoomFOV = math.clamp((S.OptifineZoomFOV or 18) + step, 1, 65)
                if fovSliderRef and fovSliderRef.Set then
                    pcall(fovSliderRef.Set, S.OptifineZoomFOV)
                end
                return Enum.ContextActionResult.Sink
            end
            return Enum.ContextActionResult.Pass
        end, false, Enum.ContextActionPriority.High.Value + 500, Enum.UserInputType.MouseWheel)
    end)
end

local function restoreSensitivity()
    if savedMouseSens ~= nil and UserInputService then
        pcall(function()
            UserInputService.MouseDeltaSensitivity = savedMouseSens
        end)
        savedMouseSens = nil
    end
end

local function stopRenderStep(restoreCam)
    unbindScrollCapture()
    restoreSensitivity()
    if renderBound then
        pcall(function() RunService:UnbindFromRenderStep(RENDER_BIND_NAME) end)
        renderBound = false
    end
    State.optifineZoomActive = false
    if restoreCam then
        local cam = getCurrentCamera()
        if cam then
            pcall(function()
                cam.FieldOfView = getBaseFov()
            end)
        end
    end
    curReach = 0
end

local function ensureRenderStep()
    if renderBound then return end
    renderBound = true
    local cam = getCurrentCamera()
    if cam and not State.optifineZoomActive then
        savedBaseFov = cam.FieldOfView or 70
        curFov = savedBaseFov
    end
    State.optifineZoomActive = true

    RunService:BindToRenderStep(RENDER_BIND_NAME, Enum.RenderPriority.Camera.Value + 10, function(dt)
        local c = getCurrentCamera()
        if not c then return end

        if not State.uiRunning then
            stopRenderStep(true)
            return
        end

        local base = getBaseFov()
        local targetFov = zoomWanted and math.clamp(tonumber(S.OptifineZoomFOV) or 18, 1, 65) or base
        local speed = math.clamp(tonumber(S.OptifineZoomSmoothness) or 14, 4, 30)
        local alpha = 1 - math.exp(-speed * math.clamp(dt or 0.016, 0.001, 0.1))

        curFov = curFov + (targetFov - curFov) * alpha
        c.FieldOfView = curFov

        local targetReach = zoomWanted and math.clamp(tonumber(S.OptifineZoomReach) or 0, 0, 172) or 0
        curReach = curReach + (targetReach - curReach) * alpha
        if curReach > 0.05 then
            local look = c.CFrame.LookVector
            local safeDist = curReach
            local okRay, res = pcall(function()
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Exclude
                local excl = {}
                if Services.LP and Services.LP.Character then
                    table.insert(excl, Services.LP.Character)
                end
                params.FilterDescendantsInstances = excl
                return Workspace:Raycast(c.CFrame.Position, look * curReach, params)
            end)
            if okRay and res and res.Distance then
                safeDist = math.max(0, res.Distance - 0.8)
            end
            if safeDist > 0.05 then
                c.CFrame = c.CFrame + (look * safeDist)
            end
        end

        if S.OptifineZoomSmoothCam and UserInputService then
            if zoomWanted then
                if savedMouseSens == nil then
                    pcall(function() savedMouseSens = UserInputService.MouseDeltaSensitivity end)
                end
                local ratio = math.clamp(curFov / math.max(base, 1), 0.08, 1.0)
                pcall(function()
                    UserInputService.MouseDeltaSensitivity = (savedMouseSens or 1) * ratio
                end)
            else
                restoreSensitivity()
            end
        else
            restoreSensitivity()
        end

        if (not zoomWanted) and math.abs(curFov - base) < 0.08 and curReach < 0.05 then
            c.FieldOfView = base
            stopRenderStep(false)
        end
    end)
end

local function updateZoomDesired()
    local shouldZoom = false
    if mobileHoldOverride then
        shouldZoom = true
    elseif S.OptifineZoomEnabled then
        if S.OptifineZoomMode == "Direct On/Off" then
            shouldZoom = true
        elseif S.OptifineZoomMode == "Toggle Key" then
            shouldZoom = isToggleZoomed
        else
            shouldZoom = isKeyDownZooming
        end
    end
    State.optifineZoomWanted = shouldZoom

    if shouldZoom == zoomWanted then return end
    zoomWanted = shouldZoom

    if zoomWanted then
        local c = getCurrentCamera()
        if c and not State.optifineZoomActive then
            savedBaseFov = (S.CameraFOV and S.CameraFOV ~= 70) and S.CameraFOV or (c.FieldOfView or 70)
            curFov = savedBaseFov
        end
        bindScrollCapture()
        ensureRenderStep()
    else
        unbindScrollCapture()
        restoreSensitivity()
        if renderBound then
            ensureRenderStep()
        end
    end
end

table.insert(conns, UserInputService.InputBegan:Connect(function(inp, gpe)
    if gpe or not State.uiRunning or not S.OptifineZoomEnabled then return end
    if UserInputService:GetFocusedTextBox() then return end
    if State.isBindingKey then return end
    if inp.UserInputType == Enum.UserInputType.Keyboard then
        local zKey = S.OptifineZoomKey
        if zKey and zKey ~= Enum.KeyCode.Unknown and inp.KeyCode == zKey then
            if S.OptifineZoomMode == "Toggle Key" then
                isToggleZoomed = not isToggleZoomed
            else
                isKeyDownZooming = true
            end
            updateZoomDesired()
        end
    end
end))

table.insert(conns, UserInputService.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.Keyboard then
        local zKey = S.OptifineZoomKey
        if zKey and zKey ~= Enum.KeyCode.Unknown and inp.KeyCode == zKey then
            if S.OptifineZoomMode ~= "Toggle Key" and isKeyDownZooming then
                isKeyDownZooming = false
                updateZoomDesired()
            end
        end
    end
end))

table.insert(conns, UserInputService.WindowFocusReleased:Connect(function()
    if isKeyDownZooming then
        isKeyDownZooming = false
        updateZoomDesired()
    end
end))

Utils.registerCleanup("OptifineZoom", function()
    zoomWanted = false
    isKeyDownZooming = false
    isToggleZoomed = false
    mobileHoldOverride = false
    State.optifineZoomWanted = false
    stopRenderStep(true)
    for _, c in ipairs(conns) do
        pcall(function() c:Disconnect() end)
    end
    conns = {}
end)

State.triggerOptifineZoomHold = function(active)
    if active == true then
        mobileHoldOverride = true
        isKeyDownZooming = true
    else
        mobileHoldOverride = false
        isKeyDownZooming = false
        isToggleZoomed = false
    end
    updateZoomDesired()
end

registerModule("Render", "Scroll Zooming", 440, 50, true, S.OptifineZoomEnabled, function(v)
    S.OptifineZoomEnabled = v
    if not v then
        mobileHoldOverride = false
        isKeyDownZooming = false
        isToggleZoomed = false
        State.optifineZoomWanted = false
    end
    updateZoomDesired()
    if saveConfig then pcall(saveConfig) end
    if notify then
        if v then
            local kName = (S.OptifineZoomKey and S.OptifineZoomKey ~= Enum.KeyCode.Unknown) and S.OptifineZoomKey.Name or "C"
            if S.OptifineZoomMode == "Direct On/Off" then
                notify("Scroll Zooming active!", Color3.fromRGB(50, 195, 75))
            else
                notify("Scroll Zooming ready! Hold [" .. kName .. "] to zoom.", Color3.fromRGB(50, 195, 75))
            end
        else
            notify("Scroll Zooming disabled.", Color3.fromRGB(218, 170, 42))
        end
    end
end, function(drawer)
    local modes = {"Hold Key", "Toggle Key", "Direct On/Off"}
    addDropdownOption(drawer, "Zoom Mode", modes, table.find(modes, S.OptifineZoomMode or "Hold Key") or 1, function(_, opt)
        S.OptifineZoomMode = opt
        isToggleZoomed = false
        isKeyDownZooming = false
        updateZoomDesired()
        if saveConfig then pcall(saveConfig) end
    end)
    addKeybindOption(drawer, "Zoom Key", S.OptifineZoomKey or Enum.KeyCode.C, function(k)
        S.OptifineZoomKey = (k and k ~= Enum.KeyCode.Unknown) and k or Enum.KeyCode.C
        if saveConfig then pcall(saveConfig) end
    end)
    fovSliderRef = addSliderOption(drawer, "Zoom FOV (Lower = Closer)", 1, 65, S.OptifineZoomFOV or 18, function(v)
        S.OptifineZoomFOV = math.clamp(v, 1, 65)
        if saveConfig then pcall(saveConfig) end
    end, 18)
    addSliderOption(drawer, "Forward Reach (Studs)", 0, 172, S.OptifineZoomReach or 0, function(v)
        S.OptifineZoomReach = math.clamp(v, 0, 172)
        if saveConfig then pcall(saveConfig) end
    end, 0)
    addSliderOption(drawer, "Zoom Smoothness", 4, 30, S.OptifineZoomSmoothness or 14, function(v)
        S.OptifineZoomSmoothness = math.clamp(v, 4, 30)
        if saveConfig then pcall(saveConfig) end
    end, 14)
    addToggleOption(drawer, "Cinematic Mouse Sensitivity", S.OptifineZoomSmoothCam ~= false, function(v)
        S.OptifineZoomSmoothCam = v
        if not v then restoreSensitivity() end
        if saveConfig then pcall(saveConfig) end
    end)
    addToggleOption(drawer, "Scroll Wheel Adjusts Zoom", S.OptifineZoomScroll ~= false, function(v)
        S.OptifineZoomScroll = v
        if not v then unbindScrollCapture() elseif zoomWanted then bindScrollCapture() end
        if saveConfig then pcall(saveConfig) end
    end)
end, false)

if S.OptifineZoomEnabled and S.OptifineZoomMode == "Direct On/Off" then
    updateZoomDesired()
end
