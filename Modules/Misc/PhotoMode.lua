local VH = _G.VoidHub
local Services, State, S, UI = VH.Services, VH.State, VH.State.S, VH.UI
local UIS = Services.UserInputService
local saveConfig = VH.Config.saveConfig
local key = Enum.KeyCode.P
local active = false
local previousContainer, previousScreen

local function setPhoto(value)
    active = value == true
    local container = UI.GetMainContainer and UI.GetMainContainer()
    local screen = _G.NexOs_ScreenGui
    if active then
        if container then previousContainer = container.Visible; container.Visible = false end
        if screen then previousScreen = screen.Enabled; screen.Enabled = false end
        pcall(function() if UI.updateHUDArrayList then UI.updateHUDArrayList() end end)
        if VH.Utils.notify then VH.Utils.notify("Photo mode enabled · press key again to restore", Color3.fromRGB(80, 190, 150)) end
    else
        if container and previousContainer ~= nil then container.Visible = previousContainer end
        if screen and previousScreen ~= nil then screen.Enabled = previousScreen end
        previousContainer, previousScreen = nil, nil
        if VH.Utils.notify then VH.Utils.notify("Photo mode disabled", Color3.fromRGB(80, 190, 150)) end
    end
    S.PhotoMode = active
end

local module
module = UI.registerModule("Render", "Photo Mode", 480, 50, true, false, function(v)
    setPhoto(v)
    saveConfig()
end, function(drawer)
    UI.addKeybindOption(drawer, "Photo Mode toggle", key, function(newKey)
        key = newKey or Enum.KeyCode.Unknown
        S.PhotoModeKey = key.Name
        saveConfig()
    end)
    UI.addInfoRowOption(drawer, "Hides the NexOS interface; flight and camera controls remain available.")
end)

if type(S.PhotoModeKey) == "string" then
    pcall(function() key = Enum.KeyCode[S.PhotoModeKey] or key end)
end

local connection
connection = UIS.InputBegan:Connect(function(input, processed)
    if processed or UIS:GetFocusedTextBox() then return end
    if key ~= Enum.KeyCode.Unknown and input.KeyCode == key then
        local button = UI.moduleButtons and UI.moduleButtons["Photo Mode"]
        if button and button.SetActive then
            button.SetActive(not active)
        else
            setPhoto(not active)
        end
    end
end)
if VH.Cleanup and VH.Cleanup.add then
    pcall(function() VH.Cleanup.add(function() if connection then connection:Disconnect() end; if active then setPhoto(false) end end) end)
end
