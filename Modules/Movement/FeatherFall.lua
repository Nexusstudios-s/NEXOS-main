local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local RunService = Services.RunService
local LP = Services.LP

local getHRP = Utils.getHRP
local getHum = Utils.getHum
local registerModule = UI.registerModule
local addSliderOption = UI.addSliderOption
local addInfoRowOption = UI.addInfoRowOption
local saveConfig = VH.Config.saveConfig

-- Caida de pluma: mientras estas en caida libre, si vas cayendo mas rapido de lo
-- normal, se frena solo la velocidad vertical (la horizontal no se toca) para que
-- llegues al suelo despacio y no te "rompas la mandarina". Es 100% tuyo: solo
-- cambia la fisica de TU personaje en TU pantalla, nadie mas lo nota.
local function default(key, value) if S[key] == nil then S[key] = value end end
default("FeatherFallActive", false)
default("FeatherFallMaxSpeed", 50) -- velocidad de caida maxima permitida, en studs/seg

local conn = nil
local lastHum = nil
local landCushionUntil = 0

local function onHeartbeat()
    if not S.FeatherFallActive then return end
    local hrp = getHRP()
    local hum = getHum()
    if not hrp or not hum or hum.Health <= 0 then return end

    local state = hum:GetState()
    local falling = state == Enum.HumanoidStateType.Freefall

    if falling then
        local vel = hrp.AssemblyLinearVelocity
        local maxSpeed = math.max(5, tonumber(S.FeatherFallMaxSpeed) or 50)
        if vel.Y < -maxSpeed then
            hrp.AssemblyLinearVelocity = Vector3.new(vel.X, -maxSpeed, vel.Z)
        end
        landCushionUntil = os.clock() + 0.25 -- un instante de colchon justo al aterrizar
    elseif os.clock() < landCushionUntil then
        local vel = hrp.AssemblyLinearVelocity
        if vel.Y < -8 then
            hrp.AssemblyLinearVelocity = Vector3.new(vel.X, -8, vel.Z)
        end
    end
end

local function start()
    if conn then return end
    conn = RunService.Heartbeat:Connect(onHeartbeat)
end

local function stop()
    if conn then
        pcall(function() conn:Disconnect() end)
        conn = nil
    end
    landCushionUntil = 0
end
Utils.registerCleanup("FeatherFall", stop)

registerModule("Movement", "Caida de Pluma", 300, 50, true, S.FeatherFallActive, function(v)
    S.FeatherFallActive = v
    if v then start() else stop() end
    saveConfig()
end, function(drawer)
    addInfoRowOption(drawer, "Que hace", "Frena tu caida para que no te hagas dano al aterrizar")
    addSliderOption(drawer, "Velocidad maxima de caida", 15, 100, S.FeatherFallMaxSpeed or 50, function(v)
        S.FeatherFallMaxSpeed = v
        saveConfig()
    end)
end, false)

if S.FeatherFallActive then start() end
