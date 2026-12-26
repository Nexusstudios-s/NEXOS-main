local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Workspace = Services.Workspace
local UserInputService = Services.UserInputService
local Mouse = Services.Mouse

local getHRP = Utils.getHRP
local notify = Utils.notify
local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local addButtonOption = UI.addButtonOption
local addDropdownOption = UI.addDropdownOption
local addInfoRowOption = UI.addInfoRowOption

local saveConfig = VH.Config.saveConfig

-- Spawnea objetos SOLO EN TU PANTALLA. Igual que todo lo demas de este menu, esto
-- corre en tu cliente: los objetos nunca se mandan al servidor, asi que nadie mas
-- en la partida los ve ni los nota. No reemplaza nada del juego ni afecta a otros.
local function default(key, value) if S[key] == nil then S[key] = value end end
default("PropSpawnerActive", false)
default("PropSpawnerKind", "Carro")
default("PropSpawnerScale", 1)
default("PropSpawnerAnchored", true)
default("PropSpawnerCollide", true)

local KIND_ORDER = { "Carro", "Caja", "Plataforma", "Esfera", "Cilindro", "Rampa" }

local spawnFolder = nil
local spawnedList = {} -- en orden, para poder borrar "el ultimo"

local function ensureFolder()
    if spawnFolder and spawnFolder.Parent then return spawnFolder end
    spawnFolder = Instance.new("Folder")
    spawnFolder.Name = "NexOs_PropSpawner"
    spawnFolder.Parent = Workspace
    return spawnFolder
end

local function weldTo(part0, part1)
    local w = Instance.new("WeldConstraint")
    w.Part0 = part0
    w.Part1 = part1
    w.Parent = part0
end

local function newPart(size, color, material)
    local p = Instance.new("Part")
    p.Size = size
    p.Color = color
    p.Material = material or Enum.Material.SmoothPlastic
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.CanCollide = S.PropSpawnerCollide ~= false
    p.Anchored = false -- solo se ancla la parte principal; el resto queda soldado a ella
    return p
end

-- Cada constructor arma el modelo y devuelve: el modelo, su parte principal
-- (la que se ancla y se usa para moverlo) y cuanto baja el punto mas bajo
-- respecto al centro de esa parte, para apoyarlo bien sobre el suelo.
local BUILDERS = {}

BUILDERS["Carro"] = function(scale)
    local model = Instance.new("Model")
    model.Name = "Carro"

    local body = newPart(Vector3.new(8, 2.2, 4) * scale, Color3.fromRGB(196, 46, 46))
    body.Name = "Body"
    body.Parent = model

    local cabin = newPart(Vector3.new(4.2, 1.6, 3.6) * scale, Color3.fromRGB(230, 236, 245), Enum.Material.Glass)
    cabin.Name = "Cabin"
    cabin.Transparency = 0.25
    cabin.Parent = model
    cabin.CFrame = body.CFrame * CFrame.new(-0.6 * scale, 1.6 * scale, 0)
    weldTo(body, cabin)

    local seat = Instance.new("Seat")
    seat.Name = "Seat"
    seat.Size = Vector3.new(2.4, 0.6, 2) * scale
    seat.Color = Color3.fromRGB(35, 35, 40)
    seat.CanCollide = false
    seat.Anchored = false
    seat.Parent = model
    seat.CFrame = body.CFrame * CFrame.new(-0.6 * scale, 1.5 * scale, 0)
    weldTo(body, seat)

    local wheelOffsets = {
        Vector3.new(2.6, -1.3, 1.9), Vector3.new(2.6, -1.3, -1.9),
        Vector3.new(-2.6, -1.3, 1.9), Vector3.new(-2.6, -1.3, -1.9),
    }
    for i, offset in ipairs(wheelOffsets) do
        local wheel = newPart(Vector3.new(0.9, 1.7, 1.7) * scale, Color3.fromRGB(25, 25, 28), Enum.Material.Metal)
        wheel.Name = "Wheel" .. i
        wheel.Shape = Enum.PartType.Cylinder
        wheel.Parent = model
        wheel.CFrame = body.CFrame * CFrame.new(offset * scale) * CFrame.Angles(0, 0, math.rad(90))
        weldTo(body, wheel)
    end

    return model, body, 2.3 * scale
end

BUILDERS["Caja"] = function(scale)
    local model = Instance.new("Model"); model.Name = "Caja"
    local box = newPart(Vector3.new(4, 4, 4) * scale, Color3.fromRGB(165, 120, 70), Enum.Material.WoodPlanks)
    box.Name = "Box"; box.Parent = model
    return model, box, 2 * scale
end

BUILDERS["Plataforma"] = function(scale)
    local model = Instance.new("Model"); model.Name = "Plataforma"
    local plat = newPart(Vector3.new(16, 1, 16) * scale, Color3.fromRGB(120, 120, 130), Enum.Material.Concrete)
    plat.Name = "Platform"; plat.Parent = model
    return model, plat, 0.5 * scale
end

BUILDERS["Esfera"] = function(scale)
    local model = Instance.new("Model"); model.Name = "Esfera"
    local ball = newPart(Vector3.new(4, 4, 4) * scale, Color3.fromRGB(60, 140, 220), Enum.Material.Neon)
    ball.Name = "Ball"; ball.Shape = Enum.PartType.Ball; ball.Parent = model
    return model, ball, 2 * scale
end

BUILDERS["Cilindro"] = function(scale)
    local model = Instance.new("Model"); model.Name = "Cilindro"
    local cyl = newPart(Vector3.new(4, 4, 4) * scale, Color3.fromRGB(45, 165, 150))
    cyl.Name = "Cyl"; cyl.Shape = Enum.PartType.Cylinder; cyl.Parent = model
    return model, cyl, 2 * scale
end

BUILDERS["Rampa"] = function(scale)
    local model = Instance.new("Model"); model.Name = "Rampa"
    local wedge = Instance.new("WedgePart")
    wedge.Size = Vector3.new(8, 4, 8) * scale
    wedge.Color = Color3.fromRGB(230, 160, 40)
    wedge.Material = Enum.Material.SmoothPlastic
    wedge.CanCollide = S.PropSpawnerCollide ~= false
    wedge.Anchored = false
    wedge.Name = "Wedge"
    wedge.Parent = model
    return model, wedge, 2 * scale
end

local function spawnKind(kind, position)
    local builder = BUILDERS[kind]
    if not builder then
        notify("Objeto desconocido: " .. tostring(kind), Color3.fromRGB(218, 38, 38))
        return
    end
    local scale = math.clamp(tonumber(S.PropSpawnerScale) or 1, 0.25, 4)
    local ok, model, primary, bottomOffset = pcall(builder, scale)
    if not ok or not model or not primary then
        notify("No se pudo crear el objeto", Color3.fromRGB(218, 38, 38))
        if model then pcall(function() model:Destroy() end) end
        return
    end
    primary.Anchored = S.PropSpawnerAnchored ~= false
    model.PrimaryPart = primary
    model:SetPrimaryPartCFrame(CFrame.new(position + Vector3.new(0, (bottomOffset or 1) + 0.15, 0)))
    model:SetAttribute("NexOsProp", true)
    model.Parent = ensureFolder()
    table.insert(spawnedList, model)
    notify("Spawneado: " .. kind .. " (solo tu lo ves)", Color3.fromRGB(50, 195, 75))
end

local function forwardPosition()
    local hrp = getHRP()
    if not hrp then return Vector3.new(0, 10, 0) end
    return hrp.Position + hrp.CFrame.LookVector * 8
end

local function clearAll()
    for _, m in ipairs(spawnedList) do
        pcall(function() m:Destroy() end)
    end
    table.clear(spawnedList)
    notify("Objetos spawneados borrados", Color3.fromRGB(218, 170, 42))
end

local function undoLast()
    local last = table.remove(spawnedList)
    if last then
        pcall(function() last:Destroy() end)
        notify("Se borro el ultimo objeto", Color3.fromRGB(218, 170, 42))
    else
        notify("No hay nada que borrar", Color3.fromRGB(160, 160, 165))
    end
end

-- Click para spawnear: solo activo mientras el modulo esta encendido.
local inputConn
local function bindInput()
    if inputConn then return end
    inputConn = UserInputService.InputBegan:Connect(function(input, gpe)
        if not S.PropSpawnerActive then return end
        if gpe then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        if UserInputService:GetFocusedTextBox() then return end
        if Utils.isMouseOverHubUI and Utils.isMouseOverHubUI() then return end
        local target = Mouse and Mouse.Hit and Mouse.Hit.Position
        if not target then target = forwardPosition() end
        spawnKind(S.PropSpawnerKind or "Carro", target)
    end)
end
local function unbindInput()
    if inputConn then inputConn:Disconnect(); inputConn = nil end
end

local function cleanup()
    unbindInput()
    clearAll()
    if spawnFolder and spawnFolder.Parent then pcall(function() spawnFolder:Destroy() end) end
    spawnFolder = nil
end
Utils.registerCleanup("PropSpawner", cleanup)

registerModule("World", "Prop Spawner", 580, 50, true, S.PropSpawnerActive, function(v)
    S.PropSpawnerActive = v
    if v then bindInput() else unbindInput() end
    saveConfig()
    notify(
        v and "Click para spawnear activado (solo tu lo ves)" or "Click para spawnear desactivado",
        v and Color3.fromRGB(50, 195, 75) or Color3.fromRGB(160, 160, 165)
    )
end, function(drawer)
    addInfoRowOption(drawer, "Importante", "Solo TU ves estos objetos")
    local idx = 1
    for i, k in ipairs(KIND_ORDER) do
        if k == S.PropSpawnerKind then idx = i; break end
    end
    addDropdownOption(drawer, "Objeto a spawnear", KIND_ORDER, idx, function(_, opt)
        S.PropSpawnerKind = opt
        saveConfig()
    end)
    addSliderOption(drawer, "Escala", 0.5, 3, S.PropSpawnerScale or 1, function(v)
        S.PropSpawnerScale = v
        saveConfig()
    end)
    addToggleOption(drawer, "Fijo en el sitio (Anchored)", S.PropSpawnerAnchored ~= false, function(v)
        S.PropSpawnerAnchored = v
        saveConfig()
    end)
    addToggleOption(drawer, "Choca / se puede pisar (CanCollide)", S.PropSpawnerCollide ~= false, function(v)
        S.PropSpawnerCollide = v
        saveConfig()
    end)
    addButtonOption(drawer, "Spawnear frente a mi", function()
        spawnKind(S.PropSpawnerKind or "Carro", forwardPosition())
    end)
    addButtonOption(drawer, "Borrar el ultimo", undoLast)
    addButtonOption(drawer, "Borrar todos", clearAll)
end, false)

if S.PropSpawnerActive then bindInput() end
