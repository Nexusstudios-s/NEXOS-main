local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local toggleMapXray = Utils.toggleMapXray
local registerModule = UI.registerModule
local addSliderOption = UI.addSliderOption
local saveConfig = VH.Config.saveConfig

local pending = 0
Utils.registerCleanup("MapXRay", function()
    pending += 1
    if S.MapXray or State.mapXrayAddedConn then toggleMapXray(false) end
end)

registerModule("Render", "Map X-Ray", 440, 50, true, S.MapXray, function(v)
    pending += 1
    toggleMapXray(v)
    saveConfig()
end, function(drawer)
    local slider
    local swatches = {}
    local strip = UI.addCustomFrameOption(drawer, 22)
    local function show(percent)
        strip.BackgroundColor3 = UI.PALETTE.BgElevated
        strip.BackgroundTransparency = 0.1
        for i, swatch in ipairs(swatches) do
            swatch.BackgroundColor3 = State.currentThemeColor or UI.PALETTE.TextPrimary
            swatch.BackgroundTransparency = math.max((i - 1) / #swatches, percent / 100)
        end
    end
    for i = 1, 10 do
        local swatch = Instance.new("Frame")
        swatch.BorderSizePixel = 0
        swatch.Size = UDim2.new(0.1, -3, 1, -8)
        swatch.Position = UDim2.new((i - 1) / 10, 2, 0, 4)
        swatch.Parent = strip
        swatches[i] = swatch
    end
    local function change(percent)
        S.MapXrayTransparency = percent
        show(percent)
        pending += 1
        local revision = pending
        task.delay(0.13, function()
            if revision ~= pending or not State.uiRunning then return end
            if S.MapXray then Utils.updateMapXrayTransparency(percent) end
            saveConfig()
        end)
    end
    show(S.MapXrayTransparency or 50)
    slider = addSliderOption(drawer, "Transparency (%)", 1, 100, S.MapXrayTransparency or 50, change, 50)
    local row = UI.addCustomFrameOption(drawer, VH.Services.UserInputService.TouchEnabled and 38 or 24)
    for i, name in ipairs({"Soft", "Classic", "Clear"}) do
        local preset = ({25, 50, 80})[i]
        local action = UI.addButtonOption(row, name, function()
            slider.Set(preset)
            change(preset)
        end)
        action.Row.Size = UDim2.new(1/3, -2, 1, 0)
        action.Row.Position = UDim2.new((i-1)/3, 1, 0, 0)
    end
end, false)
