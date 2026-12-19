local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local UserInputService = Services.UserInputService
local getHRP = Utils.getHRP
local getHum = Utils.getHum
local notify = Utils.notify
local registerModule = UI.registerModule
local addSliderOption = UI.addSliderOption
local addKeybindOption = UI.addKeybindOption
local addButtonOption = UI.addButtonOption
local saveConfig = VH.Config.saveConfig

local dashConn = nil
local dashReadyAt = 0

local function triggerDash()
    local now = os.clock()
    if now < dashReadyAt then return end
    local hum = getHum()
    local root = getHRP()
    if not hum or not root or hum.Health <= 0 then return end

    dashReadyAt = now + 0.6
    local p = math.clamp(S.DashPower or 1.0, 0.2, 5.0)
    local dir = (hum.MoveDirection.Magnitude > 0.1) and hum.MoveDirection or root.CFrame.LookVector
    local flat = Vector3.new(dir.X, 0, dir.Z)
    if flat.Magnitude < 0.01 then
        flat = root.CFrame.LookVector * Vector3.new(1, 0, 1)
    end
    if flat.Magnitude > 0.01 then
        root.AssemblyLinearVelocity = flat.Unit * (110 * p) + Vector3.new(0, 6, 0)
    end
end

State.triggerDashNow = triggerDash

local function stopDash()
    if dashConn then
        pcall(function() dashConn:Disconnect() end)
        dashConn = nil
    end
end

local function startDash()
    stopDash()
    dashConn = UserInputService.InputBegan:Connect(function(inp, gpe)
        if State.isBindingKey or gpe or not S.DashActive or not State.uiRunning then return end
        if UserInputService:GetFocusedTextBox() then return end
        local key = S.DashKey or Enum.KeyCode.X
        if key ~= Enum.KeyCode.Unknown and inp.KeyCode == key then
            triggerDash()
        end
    end)
end

Utils.registerCleanup("Dash", stopDash)

registerModule("Movement", "Dash", 300, 50, true, S.DashActive, function(v)
    S.DashActive = v
    if v then
        startDash()
        local kName = (S.DashKey and S.DashKey.Name) or "X"
        notify("Dash enabled! Press [" .. kName .. "] to dash forward.", Color3.fromRGB(50, 195, 75))
    else
        stopDash()
    end
    saveConfig()
end, function(drawer)
    addSliderOption(drawer, "Dash Power (x10)", 2, 50, math.round((S.DashPower or 1.0) * 10), function(v)
        S.DashPower = v / 10
        saveConfig()
    end)
    addKeybindOption(drawer, "Dash Keybind", S.DashKey or Enum.KeyCode.X, function(k)
        S.DashKey = k
        saveConfig()
    end)
    addButtonOption(drawer, "Dash Now", triggerDash)
end, false)
