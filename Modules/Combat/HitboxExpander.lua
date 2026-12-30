-- NexOs Hitbox Expander: agranda el hitbox (HumanoidRootPart o Head) de los demas jugadores EN TU
-- CLIENTE para que los golpes, raycasts y toques hechos por tu cliente les peguen mas facil.
-- (Si el juego valida los golpes en el servidor con tamanos reales, no habra efecto.)
local VH = _G.VoidHub
local Services, State, S, UI, Utils = VH.Services, VH.State, VH.State.S, VH.UI, VH.Utils
local Players = game:GetService("Players")
local RunService = Services.RunService
local LP = Services.LP
local saveConfig = VH.Config.saveConfig

local function default(k, v) if S[k] == nil then S[k] = v end end
default("HitboxSize", 8); default("HitboxTransparency", 0.7); default("HitboxPart", "HumanoidRootPart")
default("HitboxTeamCheck", true); default("HitboxActive", false)

local PARTS = { "HumanoidRootPart", "Head", "Torso" }
local touched = setmetatable({}, { __mode = "k" })   -- [part] = valores originales
local conn

local function restore(part)
    local o = touched[part]
    touched[part] = nil
    if o and part.Parent then
        pcall(function()
            part.Size = o.Size; part.Transparency = o.Transparency
            part.CanCollide = o.CanCollide; part.Massless = o.Massless
        end)
    end
end

local function restoreAll()
    local list = {}
    for part in pairs(touched) do list[#list + 1] = part end
    for _, part in ipairs(list) do restore(part) end
end

local function partOf(char)
    local want = S.HitboxPart
    if want == "Torso" then return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") end
    return char:FindFirstChild(want) or char:FindFirstChild("HumanoidRootPart")
end

local function apply()
    local s = math.clamp(tonumber(S.HitboxSize) or 8, 2, 40)
    local size = Vector3.new(s, s, s)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local char = plr.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local part = char and partOf(char)
            local skip = (not hum) or hum.Health <= 0 or (S.HitboxTeamCheck and Utils.isAlly(plr))
            if part and not skip then
                if not touched[part] then
                    touched[part] = { Size = part.Size, Transparency = part.Transparency, CanCollide = part.CanCollide, Massless = part.Massless }
                end
                part.Size = size
                part.Transparency = tonumber(S.HitboxTransparency) or 0.7
                part.CanCollide = false
                part.Massless = true
            elseif part and touched[part] then
                restore(part)
            end
        end
    end
end

local function start()
    if conn then conn:Disconnect() end
    local acc = 0
    conn = RunService.Heartbeat:Connect(function(dt)
        acc = acc + dt
        if acc < 0.2 then return end
        acc = 0
        pcall(apply)
    end)
end

local function stop()
    if conn then conn:Disconnect(); conn = nil end
    restoreAll()
end

UI.registerModule("Combat", "Hitbox Expander", 20, 300, true, S.HitboxActive == true, function(v)
    S.HitboxActive = v
    if v then start() else stop() end
    saveConfig()
end, function(drawer)
    UI.addSliderOption(drawer, "Tamano del hitbox (studs)", 2, 40, math.clamp(tonumber(S.HitboxSize) or 8, 2, 40), function(v)
        S.HitboxSize = v; saveConfig()
    end)
    UI.addSliderOption(drawer, "Transparencia (%)", 0, 100, math.floor((tonumber(S.HitboxTransparency) or 0.7) * 100), function(v)
        S.HitboxTransparency = v / 100; saveConfig()
    end)
    local idx = table.find(PARTS, S.HitboxPart) or 1
    UI.addDropdownOption(drawer, "Parte a agrandar", PARTS, idx, function(_, opt)
        restoreAll(); S.HitboxPart = opt; saveConfig()
    end)
    UI.addToggleOption(drawer, "Ignorar companeros de equipo", S.HitboxTeamCheck ~= false, function(v)
        S.HitboxTeamCheck = v; restoreAll(); saveConfig()
    end)
    UI.addInfoRowOption(drawer, "Nota", "solo en tu cliente")
end)

Utils.registerCleanup("HitboxExpander", stop)
if S.HitboxActive == true then task.defer(start) end
