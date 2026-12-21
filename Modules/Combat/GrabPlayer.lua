-- Grab Player: con una tecla configurable agarras a un jugador cercano y lo llevas contigo.
-- Mientras lo llevas se coloca cada frame delante / encima / detras de ti, asi que si activas
-- Fly (o cualquier teletransporte) se mueve contigo. Pulsa la tecla otra vez para soltarlo.
-- AVISO: esto es del lado cliente. Los demas solo lo ven si el juego te da ownership de su
-- personaje; si no, solo lo ves tu (el modulo te avisa al agarrar).
local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players or game:GetService("Players")
local LP = Services.LP or Players.LocalPlayer
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local notify = Utils.notify
local registerModule = UI.registerModule
local addKeybindOption = UI.addKeybindOption
local addSliderOption = UI.addSliderOption
local addDropdownOption = UI.addDropdownOption
local addButtonOption = UI.addButtonOption
local addInfoRowOption = UI.addInfoRowOption
local saveConfig = VH.Config.saveConfig

local GREEN = Color3.fromRGB(50, 195, 75)
local RED = Color3.fromRGB(218, 38, 38)
local AMBER = Color3.fromRGB(255, 190, 60)

local MODES = {"In Front", "Above Head", "Behind"}
local TARGETS = {"Crosshair", "Nearest"}

local held            -- Player agarrado
local statusRow
local conns = {}        -- bucles (solo mientras el modulo esta encendido)
local keyConn           -- la tecla se escucha SIEMPRE, asi funciona aunque no hayas encendido el modulo
local warnedOwner = false

local function rootOf(p)
    local c = p and p.Character
    return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso") or c.PrimaryPart)
end

local function myRoot()
    local c = LP.Character
    return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso"))
end

local function setStatus(text, color)
    if statusRow then
        pcall(function()
            statusRow:SetValue(text)
            if color then statusRow:SetColor(color) end
        end)
    end
end

local function carryCFrame(mine)
    local dist = tonumber(S.GrabPlayerDist) or 4
    local mode = S.GrabPlayerMode or "In Front"
    if mode == "Above Head" then
        return mine.CFrame * CFrame.new(0, 5.5, 0)
    elseif mode == "Behind" then
        return mine.CFrame * CFrame.new(0, 0, dist)
    end
    return mine.CFrame * CFrame.new(0, 0, -dist)
end

local function release(reason)
    local p = held
    held = nil
    warnedOwner = false
    local r = rootOf(p)
    if r then
        pcall(function()
            r.AssemblyLinearVelocity = Vector3.zero
            r.AssemblyAngularVelocity = Vector3.zero
        end)
    end
    setStatus("Nobody", Color3.fromRGB(200, 200, 210))
    if p and reason then notify(reason, AMBER) end
end

local function carryStep()
    if not held then return end
    if not held.Parent then release("Grabbed player left the game") return end
    local tr = rootOf(held)
    local mine = myRoot()
    local myHum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if not mine or not myHum or myHum.Health <= 0 then release("Released (you have no character)") return end
    if not tr then release("Released (" .. held.DisplayName .. " has no character)") return end
    pcall(function()
        tr.CFrame = carryCFrame(mine)
        tr.AssemblyLinearVelocity = Vector3.zero
        tr.AssemblyAngularVelocity = Vector3.zero
    end)
end

local function screenAimPoint(cam)
    local vp = cam.ViewportSize
    local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then return center end
    if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then return center end
    local ok, loc = pcall(function() return UserInputService:GetMouseLocation() end)
    if not ok then return center end
    local inset = GuiService:GetGuiInset()
    return Vector2.new(loc.X - inset.X, loc.Y - inset.Y)
end

local function pickTarget()
    local mine = myRoot()
    local cam = workspace.CurrentCamera
    if not mine or not cam then return nil end
    local range = tonumber(S.GrabPlayerRange) or 30
    local byCrosshair = (S.GrabPlayerTarget or "Crosshair") == "Crosshair"
    local aim = byCrosshair and screenAimPoint(cam) or nil
    local best, bestScore
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local r = rootOf(p)
            local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
            if r and (not hum or hum.Health > 0) then
                local dist = (r.Position - mine.Position).Magnitude
                if dist <= range then
                    local score
                    if byCrosshair then
                        local sp, on = cam:WorldToViewportPoint(r.Position)
                        if on and sp.Z > 0 then score = (Vector2.new(sp.X, sp.Y) - aim).Magnitude end
                    else
                        score = dist
                    end
                    if score and (not bestScore or score < bestScore) then best, bestScore = p, score end
                end
            end
        end
    end
    -- sin nadie bajo la mira, cae al mas cercano
    if not best and byCrosshair then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local r = rootOf(p)
                if r then
                    local dist = (r.Position - mine.Position).Magnitude
                    if dist <= range and (not bestScore or dist < bestScore) then best, bestScore = p, dist end
                end
            end
        end
    end
    return best
end

local start

-- Si pulsas la tecla (o el boton) con el modulo apagado, se enciende solo.
local function ensureEnabled()
    if S.GrabPlayer and #conns > 0 then return end
    S.GrabPlayer = true
    start()
    local b = UI.moduleButtons and UI.moduleButtons["Grab Player"]
    if b and b.SetActive and b.IsActive and not b.IsActive() then pcall(b.SetActive, true) end
    saveConfig()
end

local function grabOrRelease()
    ensureEnabled()
    if held then
        release("Released " .. held.DisplayName)
        return
    end
    local target = pickTarget()
    if not target then
        notify("No player in range (" .. tostring(S.GrabPlayerRange or 30) .. " studs)", RED)
        return
    end
    held = target
    setStatus(target.DisplayName, GREEN)
    local owned = true
    local tr = rootOf(target)
    if type(isnetworkowner) == "function" and tr then
        local ok, res = pcall(isnetworkowner, tr)
        owned = ok and res == true
    end
    if owned then
        notify("Grabbed " .. target.DisplayName, GREEN)
    else
        notify("Grabbed " .. target.DisplayName .. " (client-side: others may not see it)", AMBER)
    end
    carryStep()
end

local function disconnectLoops()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
end

local function stop()
    disconnectLoops()
    if held then release() end
end

local function listenKey()
    if keyConn then pcall(function() keyConn:Disconnect() end) end
    keyConn = UserInputService.InputBegan:Connect(function(input)
        if State.isBindingKey or UserInputService:GetFocusedTextBox() then return end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local key = S.GrabPlayerKey
        if key and key ~= Enum.KeyCode.Unknown and input.KeyCode == key then
            grabOrRelease()
        end
    end)
end

start = function()
    disconnectLoops()
    -- Se recoloca en tres momentos del frame para que el jugador no "tiemble" mientras vuelas.
    table.insert(conns, RunService.Stepped:Connect(carryStep))
    table.insert(conns, RunService.Heartbeat:Connect(carryStep))
    table.insert(conns, RunService.RenderStepped:Connect(carryStep))
    table.insert(conns, Players.PlayerRemoving:Connect(function(p)
        if p == held then release("Grabbed player left the game") end
    end))
    table.insert(conns, LP.CharacterAdded:Connect(function()
        if held then release() end
    end))
end

Utils.registerCleanup("GrabPlayer", function()
    S.GrabPlayer = false
    stop()
    if keyConn then pcall(function() keyConn:Disconnect() end); keyConn = nil end
end)

registerModule("Combat", "Grab Player", 20, 50, true, S.GrabPlayer, function(v)
    S.GrabPlayer = v
    if v then start() else stop() end
    saveConfig()
end, function(drawer)
    addKeybindOption(drawer, "Grab / Release Key", S.GrabPlayerKey or Enum.KeyCode.G, function(k)
        S.GrabPlayerKey = k
        saveConfig()
    end)
    addButtonOption(drawer, "Grab / Release (button)", function()
        grabOrRelease()
    end)
    addDropdownOption(drawer, "Target", TARGETS, table.find(TARGETS, S.GrabPlayerTarget or "Crosshair") or 1, function(_, opt)
        S.GrabPlayerTarget = opt
        saveConfig()
    end)
    addDropdownOption(drawer, "Carry Position", MODES, table.find(MODES, S.GrabPlayerMode or "In Front") or 1, function(_, opt)
        S.GrabPlayerMode = opt
        saveConfig()
    end)
    addSliderOption(drawer, "Grab Range", 5, 100, tonumber(S.GrabPlayerRange) or 30, function(v)
        S.GrabPlayerRange = v
        saveConfig()
    end)
    addSliderOption(drawer, "Carry Distance", 2, 15, tonumber(S.GrabPlayerDist) or 4, function(v)
        S.GrabPlayerDist = v
        saveConfig()
    end)
    statusRow = addInfoRowOption(drawer, "Holding", held and held.DisplayName or "Nobody")
    addInfoRowOption(drawer, "Visible to others", "Only with ownership")
end, false)

listenKey()
if S.GrabPlayer then start() end
