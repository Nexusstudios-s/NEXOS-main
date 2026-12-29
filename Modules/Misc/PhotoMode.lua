local VH = _G.VoidHub
local Services, State, S, UI = VH.Services, VH.State, VH.State.S, VH.UI
local UIS = Services.UserInputService
local saveConfig = VH.Config.saveConfig
local key = Enum.KeyCode.P
local active = false
local ownsFreecam = false
local previousContainer
local restoreGui

-- Este pequeño control vive en un ScreenGui independiente: permanece visible
-- aunque el menú principal de NexOs esté oculto.
local function destroyRestoreButton()
    if restoreGui then
        pcall(function() restoreGui:Destroy() end)
        restoreGui = nil
    end
end

local function createRestoreButton()
    destroyRestoreButton()

    local parent
    pcall(function()
        if type(gethui) == "function" then
            parent = gethui()
        end
    end)
    if not parent then
        pcall(function() parent = Services.CoreGui or game:GetService("CoreGui") end)
    end
    if not parent then
        pcall(function()
            local players = Services.Players or game:GetService("Players")
            parent = players.LocalPlayer:WaitForChild("PlayerGui")
        end)
    end
    if not parent then return end

    local gui = Instance.new("ScreenGui")
    gui.Name = "NexOsPhotoModeRestore"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 100000
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = parent
    restoreGui = gui

    local button = Instance.new("TextButton")
    button.Name = "RestoreNexOs"
    button.AnchorPoint = Vector2.new(1, 0.5)
    button.Position = UDim2.new(1, -18, 0.5, 0)
    button.Size = UDim2.fromOffset(142, 42)
    button.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
    button.BackgroundTransparency = 0.08
    button.BorderSizePixel = 0
    button.Text = "◈  Mostrar NexOs"
    button.TextColor3 = Color3.fromRGB(235, 240, 255)
    button.TextSize = 14
    button.Font = Enum.Font.GothamSemibold
    button.AutoButtonColor = true
    button.ZIndex = 100001
    button.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = button

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(95, 135, 255)
    stroke.Transparency = 0.25
    stroke.Thickness = 1
    stroke.Parent = button

    button.Activated:Connect(function()
        local moduleButton = UI.moduleButtons and UI.moduleButtons["Photo Mode"]
        if moduleButton and moduleButton.SetActive then
            pcall(function() moduleButton.SetActive(false) end)
        else
            setPhoto(false)
        end
    end)
end

function setPhoto(value)
    active = value == true
    local container = UI.GetMainContainer and UI.GetMainContainer()

    if active then
        -- Reuse NexOs' existing Scriptable Freecam so the character stays in place
        -- while the camera can move independently. Do not take ownership if the
        -- user already had Freecam enabled before entering Photo Mode.
        ownsFreecam = not State.isFreecam
        if ownsFreecam and VH.Utils and VH.Utils.enableFreecam then
            local ok = pcall(VH.Utils.enableFreecam)
            if not ok then ownsFreecam = false end
        end
        if container then
            previousContainer = container.Visible
            container.Visible = false
        end
        -- No desactivar NexOs_ScreenGui: el botón de recuperación necesita
        -- seguir funcionando y otros elementos pueden compartir ese ScreenGui.
        createRestoreButton()
        pcall(function() if UI.updateHUDArrayList then UI.updateHUDArrayList() end end)
        if VH.Utils.notify then
            VH.Utils.notify("Modo foto activado · toca «Mostrar NexOs» para volver", Color3.fromRGB(80, 190, 150))
        end
    else
        if ownsFreecam and State.isFreecam and VH.Utils and VH.Utils.disableFreecam then
            pcall(VH.Utils.disableFreecam)
        end
        ownsFreecam = false
        if container then
            container.Visible = previousContainer ~= false
        end
        previousContainer = nil
        destroyRestoreButton()
        if VH.Utils.notify then
            VH.Utils.notify("Modo foto desactivado", Color3.fromRGB(80, 190, 150))
        end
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
    UI.addInfoRowOption(drawer, "Activa la Freecam Scriptable: WASD para moverte, Space/Ctrl para altura, RMB para mirar y Shift para acelerar.")
    UI.addInfoRowOption(drawer, "El personaje queda anclado mientras la Freecam está activa. Al salir se restaura la cámara y el estado anterior.")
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
    pcall(function()
        VH.Cleanup.add(function()
            if connection then connection:Disconnect() end
            if active then setPhoto(false) else destroyRestoreButton() end
        end)
    end)
end
