-- NexOs Auto Farm
-- Detecta por si solo lo que se puede farmear en el juego y lo farmea:
--   * Mobs / NPCs  : te teletransporta detras del mob (o lo TRAE hacia ti si tienes ownership)
--                    y ataca con la herramienta equipada.
--   * Collectables : monedas, gemas, orbes, drops... (por nombre o por TouchInterest) -> tp + touch.
--   * Prompts      : cofres, recolectables, "Collect/Open/Pick up" -> tp + fireproximityprompt.
--   * Auto (detect): usa lo que haya, prioriza items/prompts cercanos y luego mobs.
-- Boton "Scan" para ver que hay en el juego. Volver a la posicion inicial al apagar.
local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players
local RunService = Services.RunService
local Workspace = Services.Workspace
local VirtualUser = Services.VirtualUser

local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local addDropdownOption = UI.addDropdownOption
local addTextboxOption = UI.addTextboxOption
local addButtonOption = UI.addButtonOption
local addInfoRowOption = UI.addInfoRowOption
local saveConfig = VH.Config.saveConfig
local notify = Utils.notify

local MODES = { "Auto (detect)", "Mobs / NPCs", "Collectables", "Prompts / Chests" }
local APPROACH = { "Teleport to target", "Bring target to me" }
local STYLES = { "Behind", "Above", "Below", "Front" }

local ITEM_KEYWORDS = {
    "coin", "gem", "cash", "money", "orb", "drop", "pickup", "pick_up", "collect", "crystal", "star", "candy",
    "token", "gold", "diamond", "ruby", "emerald", "reward", "loot", "fruit", "egg", "ore", "herb", "bubble",
    "xp", "exp", "essence", "shard", "treasure", "present", "gift", "ticket", "key", "heart", "powerup", "boost",
}
local PROMPT_KEYWORDS = {
    "collect", "open", "pick", "chest", "claim", "harvest", "mine", "loot", "take", "grab", "reward", "gather",
    "coin", "gem", "treasure", "crate", "egg", "fruit", "plant", "dig",
}

-- Defaults
local function default(key, value) if S[key] == nil then S[key] = value end end
default("AutoFarmMode", MODES[1])
default("AutoFarmApproach", APPROACH[1])
default("AutoFarmStyle", "Behind")
default("AutoFarmDistance", 4)
default("AutoFarmRange", 400)
default("AutoFarmFilter", "")
default("AutoFarmTool", "")
default("AutoFarmAttackRate", 0.12)
default("AutoFarmDelay", 0.25)
default("AutoFarmTimeout", 10)
default("AutoFarmMinHP", 0)
default("AutoFarmNoclip", true)
default("AutoFarmReturn", true)
default("AutoFarmTouch", true)
default("AutoFarmClick", false)
default("AutoFarmAimCamera", false)
default("AutoFarmInstantPrompt", true)

local farm = {
    running = false,
    beat = nil,
    stepped = nil,
    home = nil,
    target = nil,           -- { kind, key, inst, part, model, hum, root }
    targetSince = 0,
    blacklist = {},         -- [key] = expira
    npcs = {}, items = {}, prompts = {},
    scanning = false,
    lastScan = 0,
    lastAttack = 0,
    lastSim = 0,
    lastStatus = 0,
    kills = 0,
    collected = 0,
    scanLabel = nil,
    statusRow = nil,
    filterBox = nil,
    lowHpWarned = false,
}
VH.AutoFarm = farm

local scanWorld
local function parseList(text)
    local out = {}
    for piece in string.gmatch(string.lower(tostring(text or "")), "[^,]+") do
        piece = piece:gsub("^%s+", ""):gsub("%s+$", "")
        if piece ~= "" then out[#out + 1] = piece end
    end
    return out
end

local function matchAny(name, list)
    name = string.lower(name or "")
    for _, k in ipairs(list) do
        if string.find(name, k, 1, true) then return true end
    end
    return false
end

local function getChar() return Services.LP and Services.LP.Character end
local function getHum(char) return char and char:FindFirstChildOfClass("Humanoid") end
local function getHRP(char)
    return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char.PrimaryPart)
end
local function modelRoot(model)
    return model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso") or model:FindFirstChildWhichIsA("BasePart")
end

local function owned(part)
    if type(isnetworkowner) ~= "function" then return true end
    local ok, res = pcall(isnetworkowner, part)
    return ok and res == true
end

local function boostSimulation()
    local lp = Services.LP
    pcall(function() if sethiddenproperty then sethiddenproperty(lp, "SimulationRadius", 1e9) end end)
    pcall(function() lp.MaximumSimulationRadius = 1e9 end)
end

----------------------------------------------------------------------
-- Escaneo del mundo
----------------------------------------------------------------------
scanWorld = function(done)
    if farm.scanning then return end
    farm.scanning = true
    task.spawn(function()
        local npcs, items, prompts = {}, {}, {}
        local lp = Services.LP
        local playerChars = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then playerChars[p.Character] = true end
        end
        local custom = parseList(S.AutoFarmFilter)
        local itemKeys = (#custom > 0) and custom or ITEM_KEYWORDS
        local promptKeys = (#custom > 0) and custom or PROMPT_KEYWORDS
        local seen = {}
        local terrain = Workspace:FindFirstChildOfClass("Terrain")
        local n = 0

        for _, d in ipairs(Workspace:GetDescendants()) do
            n = n + 1
            if n % 3000 == 0 then task.wait() end

            if d:IsA("Humanoid") then
                local m = d.Parent
                if m and m:IsA("Model") and not playerChars[m] and m ~= (lp and lp.Character) and d.Health > 0 then
                    local ok = (#custom == 0) or matchAny(m.Name, custom)
                    if ok and not Utils.isAlly(nil, m) then
                        local root = modelRoot(m)
                        if root then npcs[#npcs + 1] = { kind = "mob", key = m, model = m, hum = d, root = root } end
                    end
                end
            elseif d:IsA("ProximityPrompt") then
                local par = d.Parent
                if par and par:IsA("Attachment") then par = par.Parent end
                if par and par:IsA("BasePart") and d.Enabled then
                    local holder = par:FindFirstAncestorOfClass("Model")
                    if not (holder and (playerChars[holder] or holder:FindFirstChildOfClass("Humanoid"))) then
                        local text = (d.ObjectText or "") .. " " .. (d.ActionText or "") .. " " .. d.Name .. " " .. par.Name .. " " .. (par.Parent and par.Parent.Name or "")
                        if matchAny(text, promptKeys) then
                            prompts[#prompts + 1] = { kind = "prompt", key = d, inst = d, part = par }
                        end
                    end
                end
            elseif d:IsA("BasePart") and d ~= terrain then
                local nm = d.Name
                local pn = d.Parent and d.Parent.Name or ""
                if (matchAny(nm, itemKeys) or matchAny(pn, itemKeys)) and d.Size.Magnitude < 80 then
                    local holder = d:FindFirstAncestorOfClass("Model")
                    local bad = holder and (playerChars[holder] or holder:FindFirstChildOfClass("Humanoid"))
                    if not bad then
                        local key = d
                        if d.Parent and d.Parent:IsA("Model") and #d.Parent:GetChildren() <= 12 then key = d.Parent end
                        if not seen[key] then
                            seen[key] = true
                            items[#items + 1] = { kind = "item", key = key, inst = key, part = d }
                        end
                    end
                end
            end
        end

        farm.npcs, farm.items, farm.prompts = npcs, items, prompts
        farm.lastScan = os.clock()
        farm.scanning = false
        if done then pcall(done, npcs, items, prompts) end
    end)
end

----------------------------------------------------------------------
-- Seleccion de objetivo
----------------------------------------------------------------------
local function entryPos(e)
    if e.kind == "mob" then
        if not e.model.Parent or not e.hum.Parent or e.hum.Health <= 0 then return nil end
        if not e.root.Parent then
            e.root = modelRoot(e.model)
            if not e.root then return nil end
        end
        return e.root.Position
    end
    if not e.part or not e.part.Parent then return nil end
    if e.kind == "prompt" and (not e.inst.Parent or not e.inst.Enabled) then return nil end
    return e.part.Position
end

local function nearest(list, myPos, range, now)
    local best, bestD = nil, range
    for i = #list, 1, -1 do
        local e = list[i]
        local pos = entryPos(e)
        if not pos then
            table.remove(list, i)
        elseif (farm.blacklist[e.key] or 0) < now then
            local d = (pos - myPos).Magnitude
            if d <= bestD then best, bestD = e, d end
        end
    end
    return best
end

local function pickTarget(myPos, now)
    local mode = S.AutoFarmMode
    local range = tonumber(S.AutoFarmRange) or 400
    if mode == "Mobs / NPCs" then
        return nearest(farm.npcs, myPos, range, now)
    elseif mode == "Collectables" then
        return nearest(farm.items, myPos, range, now)
    elseif mode == "Prompts / Chests" then
        return nearest(farm.prompts, myPos, range, now)
    end
    -- Auto: items y prompts primero (son rapidos), luego mobs
    return nearest(farm.items, myPos, range, now)
        or nearest(farm.prompts, myPos, range, now)
        or nearest(farm.npcs, myPos, range, now)
end

----------------------------------------------------------------------
-- Acciones
----------------------------------------------------------------------
local function getTool(char, hum)
    local want = string.lower(tostring(S.AutoFarmTool or ""))
    local function ok(t) return want == "" or string.find(string.lower(t.Name), want, 1, true) ~= nil end
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") and ok(t) then return t end
    end
    local bp = Services.LP:FindFirstChildOfClass("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and ok(t) then
                pcall(function() hum:EquipTool(t) end)
                return t
            end
        end
    end
    return nil
end

local function attack(char, hum, e)
    local tool = getTool(char, hum)
    if tool then
        pcall(function() tool:Activate() end)
        if S.AutoFarmTouch and type(firetouchinterest) == "function" then
            local handle = tool:FindFirstChild("Handle")
            if handle then
                local head = e.model:FindFirstChild("Head")
                for _, part in ipairs({ e.root, head }) do
                    if part then
                        pcall(firetouchinterest, handle, part, 0)
                        pcall(firetouchinterest, handle, part, 1)
                    end
                end
            end
        end
    end
    if S.AutoFarmClick then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton1(Vector2.new(0, 0))
        end)
    end
end

local function placeNear(myHRP, root)
    local dist = tonumber(S.AutoFarmDistance) or 4
    local style = S.AutoFarmStyle
    local tp = root.Position
    local flatLook = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
    if flatLook.Magnitude < 0.01 then flatLook = Vector3.new(0, 0, -1) end
    flatLook = flatLook.Unit
    local pos
    if style == "Above" then
        pos = tp + Vector3.new(0, dist, 0)
    elseif style == "Below" then
        pos = tp - Vector3.new(0, dist, 0)
    elseif style == "Front" then
        pos = tp + flatLook * dist
    else
        pos = tp - flatLook * dist
    end
    local lookAt = Vector3.new(tp.X, pos.Y, tp.Z)
    if (lookAt - pos).Magnitude < 0.05 then lookAt = pos + flatLook end
    myHRP.CFrame = CFrame.lookAt(pos, lookAt)
    myHRP.AssemblyLinearVelocity = Vector3.zero
    myHRP.AssemblyAngularVelocity = Vector3.zero
end

local function finishTarget(e, cooldown)
    farm.blacklist[e.key] = os.clock() + (cooldown or 3)
    farm.target = nil
end

local function setStatus(text)
    if farm.statusRow and farm.statusRow.Label and farm.statusRow.Label.Parent then
        farm.statusRow:SetValue(text)
    end
end

local function step()
    local char = getChar()
    local hum = getHum(char)
    local hrp = getHRP(char)
    if not char or not hum or not hrp or hum.Health <= 0 then
        farm.target = nil
        return
    end
    local now = os.clock()

    -- pausa por vida baja
    local minHP = tonumber(S.AutoFarmMinHP) or 0
    if minHP > 0 and (hum.Health / math.max(hum.MaxHealth, 1)) * 100 < minHP then
        if not farm.lowHpWarned then
            farm.lowHpWarned = true
            notify("Auto Farm pausado: vida baja", Color3.fromRGB(241, 196, 15))
        end
        farm.target = nil
        return
    end
    farm.lowHpWarned = false

    if now - farm.lastScan > 2 and not farm.scanning then scanWorld() end
    if now - farm.lastSim > 2 then farm.lastSim = now; boostSimulation() end

    local e = farm.target
    if e then
        local pos = entryPos(e)
        if not pos or (now - farm.targetSince) > (tonumber(S.AutoFarmTimeout) or 10) then
            if e.kind == "mob" and (not pos) then farm.kills = farm.kills + 1 end
            finishTarget(e, pos and 20 or 3)
            e = nil
        end
    end
    if not e then
        e = pickTarget(hrp.Position, now)
        if not e then
            setStatus("Buscando objetivos...")
            return
        end
        farm.target = e
        farm.targetSince = now
        farm.targetArrived = nil
    end

    if e.kind == "mob" then
        local root = e.root
        if S.AutoFarmApproach == "Bring target to me" and owned(root) then
            local d = tonumber(S.AutoFarmDistance) or 4
            root.CFrame = hrp.CFrame * CFrame.new(0, 0, -math.max(d, 3))
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        else
            placeNear(hrp, root)
        end
        if S.AutoFarmAimCamera then
            local cam = Workspace.CurrentCamera
            if cam then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, root.Position) end
        end
        if now - farm.lastAttack >= (tonumber(S.AutoFarmAttackRate) or 0.12) then
            farm.lastAttack = now
            attack(char, hum, e)
        end
        setStatus(string.format("Mob: %s | kills %d", e.model.Name, farm.kills))

    elseif e.kind == "item" then
        local part = e.part
        local bring = S.AutoFarmApproach == "Bring target to me" and not part.Anchored and owned(part)
        if bring then
            part.CFrame = hrp.CFrame
        else
            hrp.CFrame = CFrame.new(part.Position + Vector3.new(0, 2, 0))
            hrp.AssemblyLinearVelocity = Vector3.zero
        end
        if type(firetouchinterest) == "function" then
            local list = { part }
            if e.inst:IsA("Model") then
                for _, d in ipairs(e.inst:GetChildren()) do
                    if d:IsA("BasePart") and d ~= part then list[#list + 1] = d end
                end
            end
            for _, p in ipairs(list) do
                pcall(firetouchinterest, hrp, p, 0)
                pcall(firetouchinterest, hrp, p, 1)
            end
        end
        if not farm.targetArrived then farm.targetArrived = now end
        if now - farm.targetArrived >= (tonumber(S.AutoFarmDelay) or 0.25) then
            farm.collected = farm.collected + 1
            farm.targetArrived = nil
            finishTarget(e, 3)
        end
        setStatus(string.format("Item: %s | recogidos %d", tostring(e.part.Name), farm.collected))

    elseif e.kind == "prompt" then
        local part = e.part
        hrp.CFrame = CFrame.new(part.Position + Vector3.new(0, 2.5, 0))
        hrp.AssemblyLinearVelocity = Vector3.zero
        local prompt = e.inst
        if S.AutoFarmInstantPrompt then pcall(function() prompt.HoldDuration = 0 end) end
        if not farm.targetArrived then
            farm.targetArrived = now
        else
            local fired = false
            if type(fireproximityprompt) == "function" then
                fired = pcall(fireproximityprompt, prompt)
            end
            if not fired then
                pcall(function() prompt:InputHoldBegin() end)
                task.delay(math.max(prompt.HoldDuration, 0.05) + 0.05, function() pcall(function() prompt:InputHoldEnd() end) end)
            end
            if now - farm.targetArrived >= math.max(tonumber(S.AutoFarmDelay) or 0.25, 0.2) then
                farm.collected = farm.collected + 1
                farm.targetArrived = nil
                finishTarget(e, 6)
            end
        end
        setStatus(string.format("Prompt: %s | recogidos %d", tostring(prompt.ObjectText ~= "" and prompt.ObjectText or part.Name), farm.collected))
    end
end

----------------------------------------------------------------------
-- Start / Stop
----------------------------------------------------------------------
local function stopFarm(restore)
    if farm.beat then pcall(function() farm.beat:Disconnect() end); farm.beat = nil end
    if farm.stepped then pcall(function() farm.stepped:Disconnect() end); farm.stepped = nil end
    local wasRunning = farm.running
    farm.running = false
    farm.target = nil
    farm.targetArrived = nil
    if wasRunning and restore ~= false and S.AutoFarmReturn and farm.home then
        local hrp = getHRP(getChar())
        if hrp then
            hrp.CFrame = farm.home
            hrp.AssemblyLinearVelocity = Vector3.zero
        end
    end
    farm.home = nil
    setStatus("Apagado")
end
Utils.registerCleanup("AutoFarm", function() stopFarm(false) end)

local function startFarm()
    if farm.running then return end
    farm.running = true
    farm.blacklist = {}
    farm.kills, farm.collected = 0, 0
    local hrp = getHRP(getChar())
    farm.home = hrp and hrp.CFrame or nil
    boostSimulation()
    scanWorld()

    farm.beat = RunService.Heartbeat:Connect(function()
        if not S.AutoFarm then return end
        local ok, err = pcall(step)
        if not ok and not farm.warned then
            farm.warned = true
            warn("[NexOs AutoFarm] " .. tostring(err))
        end
    end)
    farm.stepped = RunService.Stepped:Connect(function()
        if not (S.AutoFarmNoclip and farm.target) then return end
        local char = getChar()
        if not char then return end
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
        end
    end)
end

----------------------------------------------------------------------
-- UI
----------------------------------------------------------------------
local function summarize(npcs, items, prompts)
    local function top(list, nameOf)
        local counts, order = {}, {}
        for _, e in ipairs(list) do
            local n = nameOf(e)
            if not counts[n] then counts[n] = 0; order[#order + 1] = n end
            counts[n] = counts[n] + 1
        end
        table.sort(order, function(a, b) return counts[a] > counts[b] end)
        local out = {}
        for i = 1, math.min(3, #order) do out[#out + 1] = order[i] .. " x" .. counts[order[i]] end
        return table.concat(out, ", ")
    end
    return string.format("Mobs: %d (%s)\nItems: %d (%s)\nPrompts: %d (%s)",
        #npcs, top(npcs, function(e) return e.model.Name end),
        #items, top(items, function(e) return e.part.Name end),
        #prompts, top(prompts, function(e) return e.part.Name end))
end

farm.scan = scanWorld

registerModule("World", "Auto Farm", 580, 50, true, S.AutoFarm, function(v)
    S.AutoFarm = v
    if v then
        startFarm()
        notify("Auto Farm ON", Color3.fromRGB(50, 195, 75))
    else
        stopFarm(true)
        notify("Auto Farm OFF", Color3.fromRGB(218, 70, 70))
    end
    saveConfig()
end, function(drawer)
    farm.statusRow = addInfoRowOption(drawer, "Estado", S.AutoFarm and "Activo" or "Apagado")
    addDropdownOption(drawer, "Modo", MODES, table.find(MODES, S.AutoFarmMode) or 1, function(_, opt) S.AutoFarmMode = opt; saveConfig() end)
    addDropdownOption(drawer, "Acercamiento", APPROACH, table.find(APPROACH, S.AutoFarmApproach) or 1, function(_, opt) S.AutoFarmApproach = opt; saveConfig() end)
    addDropdownOption(drawer, "Posicion vs mob", STYLES, table.find(STYLES, S.AutoFarmStyle) or 1, function(_, opt) S.AutoFarmStyle = opt; saveConfig() end)
    farm.filterBox = addTextboxOption(drawer, "Filtro de nombre (coma: goblin,coin)", "vacio = automatico", function(txt)
        S.AutoFarmFilter = txt; saveConfig(); farm.lastScan = 0
    end)
    farm.filterBox.Set(S.AutoFarmFilter or "")
    local toolBox = addTextboxOption(drawer, "Herramienta (nombre, vacio = la primera)", "sword", function(txt) S.AutoFarmTool = txt; saveConfig() end)
    toolBox.Set(S.AutoFarmTool or "")
    addSliderOption(drawer, "Rango de busqueda (studs)", 20, 3000, S.AutoFarmRange, function(v) S.AutoFarmRange = v; saveConfig() end)
    addSliderOption(drawer, "Distancia al mob (studs)", 2, 15, S.AutoFarmDistance, function(v) S.AutoFarmDistance = v; saveConfig() end)
    addSliderOption(drawer, "Espera por item (ms)", 50, 1500, math.floor((S.AutoFarmDelay or 0.25) * 1000), function(v) S.AutoFarmDelay = v / 1000; saveConfig() end)
    addSliderOption(drawer, "Velocidad de ataque (ms)", 30, 800, math.floor((S.AutoFarmAttackRate or 0.12) * 1000), function(v) S.AutoFarmAttackRate = v / 1000; saveConfig() end)
    addSliderOption(drawer, "Tiempo max por objetivo (s)", 3, 40, S.AutoFarmTimeout, function(v) S.AutoFarmTimeout = v; saveConfig() end)
    addSliderOption(drawer, "Pausar si vida < (%)", 0, 90, S.AutoFarmMinHP, function(v) S.AutoFarmMinHP = v; saveConfig() end)
    addToggleOption(drawer, "Noclip mientras farmea", S.AutoFarmNoclip, function(v) S.AutoFarmNoclip = v; saveConfig() end)
    addToggleOption(drawer, "Volver al inicio al apagar", S.AutoFarmReturn, function(v) S.AutoFarmReturn = v; saveConfig() end)
    addToggleOption(drawer, "Golpe por touch (melee)", S.AutoFarmTouch, function(v) S.AutoFarmTouch = v; saveConfig() end)
    addToggleOption(drawer, "Click virtual extra", S.AutoFarmClick, function(v) S.AutoFarmClick = v; saveConfig() end)
    addToggleOption(drawer, "Apuntar camara al mob (armas a distancia)", S.AutoFarmAimCamera, function(v) S.AutoFarmAimCamera = v; saveConfig() end)
    addToggleOption(drawer, "Prompts instantaneos (HoldDuration 0)", S.AutoFarmInstantPrompt, function(v) S.AutoFarmInstantPrompt = v; saveConfig() end)

    local scanRow = addInfoRowOption(drawer, "Ultimo scan", "-")
    farm.scanLabel = scanRow
    addButtonOption(drawer, "Scan: que se puede farmear aqui?", function()
        notify("Escaneando el juego...", Color3.fromRGB(100, 170, 255))
        scanWorld(function(npcs, items, prompts)
            local text = summarize(npcs, items, prompts)
            scanRow:SetValue(string.format("%d mobs / %d items / %d prompts", #npcs, #items, #prompts))
            notify(text, Color3.fromRGB(50, 195, 75))
        end)
    end)
    addButtonOption(drawer, "Usar el nombre del mob mas cercano como filtro", function()
        local hrp = getHRP(getChar())
        if not hrp then return end
        local e = nearest(farm.npcs, hrp.Position, math.huge, os.clock())
        if not e then notify("No hay mobs escaneados. Pulsa Scan primero.", Color3.fromRGB(241, 196, 15)); return end
        S.AutoFarmFilter = e.model.Name
        if farm.filterBox then farm.filterBox.Set(e.model.Name) end
        saveConfig()
        notify("Filtro: " .. e.model.Name, Color3.fromRGB(50, 195, 75))
    end)
end, false)

if S.AutoFarm then startFarm() end
