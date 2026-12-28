-- NexOs Avatar Assets: ponte gorros, accesorios, camisas, pantalones y gráficos por ID de catálogo.
-- Se cargan en TU cliente (game:GetObjects / InsertService): los ves tú; el resto del servidor solo
-- los ve si el juego replica los cambios del cliente (la mayoría NO lo hace).
local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI
local LP = Services.LP
local notify = Utils.notify
local saveConfig = VH.Config.saveConfig

if S.AvatarAssetIds == nil then S.AvatarAssetIds = "" end   -- IDs separados por coma (se reaplican al reaparecer)

local CLOTHING = { Shirt = true, Pants = true, ShirtGraphic = true }
local applied = {}     -- [id] = { instances = {...} }
local backups = {}     -- [ClassName] = instancia original quitada (para restaurar)
local generation = 0

local function getChar() return LP.Character end

local function fetchObjects(id)
    local uri = "rbxassetid://" .. id
    local ok, objs = pcall(function() return game:GetObjects(uri) end)
    if ok and objs and #objs > 0 then return objs end
    local ok2, model = pcall(function() return game:GetService("InsertService"):LoadAsset(tonumber(id)) end)
    if ok2 and model then
        local kids = model:GetChildren()
        for _, k in ipairs(kids) do k.Parent = nil end
        pcall(function() model:Destroy() end)
        if #kids > 0 then return kids end
    end
    return nil
end

local function installInstance(char, hum, obj, record)
    if obj:IsA("Accessory") then
        local acc = obj
        local ok = pcall(function() hum:AddAccessory(acc) end)
        if not ok then acc.Parent = char end
        table.insert(record, acc)
        return true
    elseif CLOTHING[obj.ClassName] then
        for _, old in ipairs(char:GetChildren()) do
            if old.ClassName == obj.ClassName then
                if not backups[obj.ClassName] then
                    backups[obj.ClassName] = old
                    old.Parent = nil
                else
                    old:Destroy()
                end
            end
        end
        obj.Parent = char
        table.insert(record, obj)
        return true
    elseif obj:IsA("CharacterMesh") or obj:IsA("BodyColors") then
        for _, old in ipairs(char:GetChildren()) do
            if old.ClassName == obj.ClassName and obj:IsA("BodyColors") then old:Destroy() end
        end
        obj.Parent = char
        table.insert(record, obj)
        return true
    end
    return false
end

local function installTree(char, hum, obj, record)
    if installInstance(char, hum, obj, record) then return true end
    local any = false
    for _, d in ipairs(obj:GetDescendants()) do
        if d:IsA("Accessory") or CLOTHING[d.ClassName] or d:IsA("CharacterMesh") or d:IsA("BodyColors") then
            local clone = d:Clone()
            if installInstance(char, hum, clone, record) then any = true end
        end
    end
    return any
end

local function removeId(id)
    local entry = applied[id]
    applied[id] = nil
    if not entry then return end
    for _, inst in ipairs(entry.instances) do pcall(function() inst:Destroy() end) end
    -- restaura la ropa original si ya no queda ninguna del mismo tipo
    local char = getChar()
    if char then
        for class, original in pairs(backups) do
            local stillThere = false
            for _, e in pairs(applied) do
                for _, inst in ipairs(e.instances) do
                    if inst.ClassName == class and inst.Parent then stillThere = true end
                end
            end
            if not stillThere then
                backups[class] = nil
                if original and not original.Parent then original.Parent = char end
            end
        end
    end
end

local function saveIds()
    local ids = {}
    for id in pairs(applied) do table.insert(ids, id) end
    table.sort(ids)
    S.AvatarAssetIds = table.concat(ids, ",")
    saveConfig()
end

local function equip(id, silent)
    id = tostring(id or ""):match("%d+")
    if not id then notify("Pon un ID de catalogo valido (solo numeros)", Color3.fromRGB(235, 170, 90)); return end
    if applied[id] then if not silent then notify("Ese asset ya esta puesto", Color3.fromRGB(235, 170, 90)) end return end
    local gen = generation
    task.spawn(function()
        local char = getChar()
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not char or not hum then return end
        local objs = fetchObjects(id)
        if gen ~= generation or getChar() ~= char then
            if objs then for _, o in ipairs(objs) do pcall(function() o:Destroy() end) end end
            return
        end
        if not objs then
            if not silent then notify("No se pudo cargar el asset " .. id .. " (el juego/ID no lo permite)", Color3.fromRGB(218, 38, 38)) end
            return
        end
        local record, any = {}, false
        for _, obj in ipairs(objs) do
            if installTree(char, hum, obj, record) then any = true end
            if not obj.Parent or not table.find(record, obj) then pcall(function() obj:Destroy() end) end
        end
        if any then
            applied[id] = { instances = record }
            saveIds()
            if not silent then notify("Asset " .. id .. " puesto (lo ves tu)", Color3.fromRGB(50, 195, 75)) end
        else
            if not silent then notify("El asset " .. id .. " no es ropa ni accesorio (usa el ID del gorro/camisa/pantalon)", Color3.fromRGB(235, 170, 90)) end
        end
    end)
end

local function removeAll()
    generation = generation + 1
    for id in pairs(table.clone(applied)) do removeId(id) end
    S.AvatarAssetIds = ""
    saveConfig()
end

local function reapplySaved()
    local csv = tostring(S.AvatarAssetIds or "")
    if csv == "" then return end
    table.clear(applied)
    table.clear(backups)
    for id in csv:gmatch("%d+") do equip(id, true) end
end

-- al reaparecer se vuelven a poner
LP.CharacterAdded:Connect(function(char)
    table.clear(applied)
    table.clear(backups)
    generation = generation + 1
    char:WaitForChild("Humanoid", 10)
    task.wait(1)
    reapplySaved()
end)
Utils.registerCleanup("AvatarAssets", function() generation = generation + 1; for id in pairs(table.clone(applied)) do removeId(id) end end)

local pendingText = ""
UI.registerModule("Player", "Avatar Assets", 300, 100, false, false, nil, function(drawer)
    UI.addSectionHeader(drawer, "Gorros, accesorios y ropa")
    UI.addTextboxOption(drawer, "ID del catalogo (Enter para poner)", "ej: 1028606  (varios con coma)", function(txt)
        pendingText = tostring(txt or "")
        for id in pendingText:gmatch("%d+") do equip(id) end
    end, "")
    UI.addButtonOption(drawer, "Quitar todos los assets", function()
        removeAll()
        notify("Assets quitados", Color3.fromRGB(50, 195, 75))
    end)
    local info = UI.addInfoRowOption(drawer, "Puestos", tostring(S.AvatarAssetIds ~= "" and S.AvatarAssetIds or "ninguno"))
    task.spawn(function()
        while drawer and drawer.Parent do
            task.wait(1)
            local ids = {}
            for id in pairs(applied) do table.insert(ids, id) end
            info:SetValue(#ids > 0 and table.concat(ids, ", ") or "ninguno")
        end
    end)
end, false)

task.defer(function() if getChar() then task.wait(1); reapplySaved() end end)
