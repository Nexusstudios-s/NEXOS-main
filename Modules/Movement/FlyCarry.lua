-- NexOs Fly Carry
-- Mientras vuelas (Fly Mode / Fly Bypass), LLEVA contigo de verdad a otro jugador:
--   * el que tienes sentado/parado encima de ti (juegos que dejan subir jugadores a tu personaje),
--   * el jugador en cuya cabeza estas sentado con Head Sit,
--   * el que esta debajo de ti, o el jugador que elijas por nombre.
-- Mantiene la posicion relativa con la que lo enganchaste y copia tu velocidad cada frame.
-- Solo funciona si el juego te da control fisico sobre su personaje (te avisa si no).
local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players
local RunService = Services.RunService
local Workspace = Services.Workspace
local LP = Services.LP

local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addTextboxOption = UI.addTextboxOption
local addSliderOption = UI.addSliderOption
local saveConfig = VH.Config.saveConfig
local notify = Utils.notify

if S.FlyCarry == nil then S.FlyCarry = true end
if S.FlyCarryTarget == nil then S.FlyCarryTarget = "" end
if S.FlyCarryUpright == nil then S.FlyCarryUpright = true end
if S.FlyCarrySnapUnder == nil then S.FlyCarrySnapUnder = false end
if S.FlyCarryUnderOffset == nil then S.FlyCarryUnderOffset = 3.4 end

local carry = { player = nil, rel = nil, since = 0, warned = false, lastPick = 0 }
VH.FlyCarry = carry

local function char() return LP.Character end
local function hrpOf(c) return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso")) end
local function humOf(c) return c and c:FindFirstChildOfClass("Humanoid") end
local function alive(p)
    local c = p and p.Character
    local h = humOf(c)
    return c and h and h.Health > 0 and hrpOf(c) ~= nil
end

local function findPlayer(q)
    q = string.lower(tostring(q or ""))
    if q == "" then return nil end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and (string.lower(p.Name):find(q, 1, true) or string.lower(p.DisplayName):find(q, 1, true)) then return p end
    end
end

local function pickTarget(myChar, myHRP, myHum)
    local named = findPlayer(S.FlyCarryTarget)
    if named and alive(named) then return named, "elegido" end

    if S.HeadSitActive and typeof(S.HeadSitTargetPlayer) == "Instance" and alive(S.HeadSitTargetPlayer) then
        return S.HeadSitTargetPlayer, "head sit"
    end

    -- pasajeros encima de ti
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and alive(p) then
            local h, r = humOf(p.Character), hrpOf(p.Character)
            local seat = h.SeatPart
            if seat and seat:IsDescendantOf(myChar) then return p, "pasajero (asiento)" end
            local d = r.Position - myHRP.Position
            if d.Y > 1.2 and d.Y < 7 and Vector3.new(d.X, 0, d.Z).Magnitude < 3.5 and h.FloorMaterial ~= Enum.Material.Air then
                return p, "pasajero (encima)"
            end
        end
    end

    -- tu estas sentado en alguien / alguien debajo
    local seat = myHum and myHum.SeatPart
    if seat then
        local p = Players:GetPlayerFromCharacter(seat:FindFirstAncestorOfClass("Model"))
        if p and p ~= LP and alive(p) then return p, "asiento" end
    end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { myChar }
    local hit = Workspace:Raycast(myHRP.Position, Vector3.new(0, -12, 0), params)
    if hit and hit.Instance then
        local p = Players:GetPlayerFromCharacter(hit.Instance:FindFirstAncestorOfClass("Model"))
        if p and p ~= LP and alive(p) then return p, "debajo" end
    end
    return nil
end

local function release(reason)
    if carry.player and reason then notify("Fly Carry: soltado (" .. reason .. ")", Color3.fromRGB(160, 160, 165)) end
    carry.player, carry.rel, carry.warned = nil, nil, false
end

local function flying() return S.Fly or S.FlyBypass end

local function step()
    if not S.FlyCarry then
        if carry.player then release() end
        return
    end
    if not flying() then
        if carry.player then release() end
        return
    end
    local myChar = char()
    local myHRP = hrpOf(myChar)
    local myHum = humOf(myChar)
    if not myChar or not myHRP or not myHum then return end
    local now = os.clock()

    if carry.player and not alive(carry.player) then release("murio o salio") end

    if not carry.player then
        if now - carry.lastPick < 0.25 then return end
        carry.lastPick = now
        local p, why = pickTarget(myChar, myHRP, myHum)
        if not p then return end
        carry.player, carry.since = p, now
        local hisHRP = hrpOf(p.Character)
        if S.FlyCarrySnapUnder then
            carry.rel = CFrame.new(0, -(tonumber(S.FlyCarryUnderOffset) or 3.4), 0)
        else
            carry.rel = myHRP.CFrame:ToObjectSpace(hisHRP.CFrame)
        end
        notify("Fly Carry: llevando a " .. p.DisplayName .. " (" .. why .. ")", Color3.fromRGB(50, 195, 75))
        pcall(function() if sethiddenproperty then sethiddenproperty(LP, "SimulationRadius", 1e9) end end)
        pcall(function() LP.MaximumSimulationRadius = 1e9 end)
    end

    local p = carry.player
    local hisHRP = hrpOf(p.Character)
    if not hisHRP then return end

    local cf = myHRP.CFrame * carry.rel
    if S.FlyCarryUpright then
        cf = CFrame.new(cf.Position) * hisHRP.CFrame.Rotation
    end
    hisHRP.CFrame = cf
    hisHRP.AssemblyLinearVelocity = myHRP.AssemblyLinearVelocity
    hisHRP.AssemblyAngularVelocity = Vector3.zero

    if not carry.warned and now - carry.since > 0.8 then
        carry.warned = true
        if type(isnetworkowner) == "function" then
            local ok, own = pcall(isnetworkowner, hisHRP)
            if ok and not own then
                notify("Fly Carry: no tienes control fisico de " .. p.DisplayName .. ". Solo funciona si el juego te deja cargarlo.", Color3.fromRGB(241, 196, 15))
            end
        end
    end
end

local conns = {
    RunService.Stepped:Connect(function() pcall(step) end),
    RunService.Heartbeat:Connect(function() pcall(step) end),
}
Utils.registerCleanup("FlyCarry", function()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    release()
    VH.FlyCarry = nil
end)

registerModule("Movement", "Fly Carry", 300, 80, true, S.FlyCarry, function(v)
    S.FlyCarry = v
    if not v then release() end
    saveConfig()
end, function(drawer)
    addTextboxOption(drawer, "Jugador a cargar (vacio = automatico)", "nombre...", function(txt)
        S.FlyCarryTarget = txt or ""
        release()
        saveConfig()
        if txt and txt ~= "" and not findPlayer(txt) then notify("Jugador no encontrado: " .. txt, Color3.fromRGB(218, 38, 38)) end
    end)
    addToggleOption(drawer, "Mantenerlo derecho (upright)", S.FlyCarryUpright, function(v) S.FlyCarryUpright = v; saveConfig() end)
    addToggleOption(drawer, "Ponerlo siempre debajo de mi", S.FlyCarrySnapUnder, function(v) S.FlyCarrySnapUnder = v; release(); saveConfig() end)
    addSliderOption(drawer, "Distancia debajo (studs)", 2, 8, S.FlyCarryUnderOffset, function(v) S.FlyCarryUnderOffset = v; saveConfig() end)
end, false)
