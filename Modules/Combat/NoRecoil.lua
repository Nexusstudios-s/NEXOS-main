-- No Recoil (compensacion de camara).
-- Idea: cuando NO hay input de mirada del jugador (mouse / toque en la zona de camara / stick
-- derecho), cualquier giro que haga el juego a la camara es retroceso. Se calcula el giro de cada
-- frame del juego y solo se aplica a la camara final cuando viene de tu input. Va al final del
-- render (RenderPriority.Last), asi pisa lo que haga el script de camara del juego.
local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local registerModule = UI.registerModule
local addInfoRowOption = UI.addInfoRowOption
local addToggleOption = UI.addToggleOption
local saveConfig = VH.Config.saveConfig

local BIND_NAME = "NexOs_NoRecoil"
local conns = {}
local bound = false
local lastLook = 0
local outRot, prevRaw

local function markLook() lastLook = os.clock() end

local function step()
    if not S.NoRecoil then return end
    local cam = workspace.CurrentCamera
    if not cam then return end

    local raw = cam.CFrame
    local rawRot = raw - raw.Position
    if not outRot or not prevRaw then
        outRot, prevRaw = rawRot, rawRot
        return
    end

    local delta = prevRaw:Inverse() * rawRot   -- giro de este frame (espacio local de la camara)
    prevRaw = rawRot

    -- giros enormes = corte de camara / teletransporte: seguir al juego
    local _, angle = delta:ToAxisAngle()
    if math.abs(angle) > math.rad(35) then
        outRot = rawRot
        return
    end

    local char = LP.Character
    local holding = char and char:FindFirstChildOfClass("Tool") ~= nil
    local gate = (S.NoRecoilToolOnly == false) or holding
    local looking = (os.clock() - lastLook) < 0.15

    if not gate then
        outRot = rawRot                 -- sin herramienta: la camara del juego queda intacta
        return
    end
    if looking then
        outRot = outRot * delta         -- tu input (mas el retroceso de ese instante)
    end
    -- sin input: se ignora el giro del juego (retroceso) y la camara se queda donde estaba

    local pos = raw.Position
    local head = char and char:FindFirstChild("Head")
    if head then
        local dist = (raw.Position - head.Position).Magnitude
        if dist > 1.5 and dist < 60 then        -- tercera persona: reorbitar con la rotacion corregida
            local focus = raw.Position + raw.LookVector * dist
            pos = focus - outRot.LookVector * dist
        end
    end
    cam.CFrame = CFrame.new(pos) * outRot
end

local function stop()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
    if bound then
        pcall(function() RunService:UnbindFromRenderStep(BIND_NAME) end)
        bound = false
    end
    outRot, prevRaw = nil, nil
end

local function start()
    stop()
    table.insert(conns, UserInputService.InputChanged:Connect(function(input, processed)
        local t = input.UserInputType
        if t == Enum.UserInputType.MouseMovement then
            if input.Delta.Magnitude > 0 then markLook() end
        elseif t == Enum.UserInputType.Touch then
            if not processed then markLook() end          -- el stick/botones de la GUI llegan como processed
        elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
            if input.Position.Magnitude > 0.1 then markLook() end
        end
    end))
    pcall(function() RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Last.Value, step) end)
    bound = true
end

Utils.registerCleanup("NoRecoil", function()
    S.NoRecoil = false
    stop()
end)

registerModule("Combat", "No Recoil", 20, 50, true, S.NoRecoil, function(v)
    S.NoRecoil = v
    if v then start() else stop() end
    saveConfig()
end, function(drawer)
    local status = addInfoRowOption(drawer, "Status", "CAMERA COMPENSATION")
    status:SetColor(Color3.fromRGB(255, 190, 60))
    addToggleOption(drawer, "Only with Tool Equipped", S.NoRecoilToolOnly ~= false, function(v)
        S.NoRecoilToolOnly = v
        saveConfig()
    end)
end, false)

if S.NoRecoil then start() end
