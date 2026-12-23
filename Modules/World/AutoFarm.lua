-- AUTO FARM
-- Busca solo lo que se puede farmear en el juego en el que estas y lo farmea:
--   * NPCs / Mobs : cualquier Humanoid que NO sea un jugador (zombies, bosses, dummies...). Los ataca.
--   * Items / Drops: monedas, orbes, cofres, drops... detectados por TouchInterest / ProximityPrompt /
--     ClickDetector / Tool suelta con nombre o texto de accion de "recoger".
-- Dos formas de llegar al objetivo:
--   * TP to Target : te teletransporta junto al objetivo y te mantiene ahi (con altura opcional).
--   * Bring Target : trae el objetivo hacia ti. Solo se replica si el juego te da ownership del NPC /
--                    item; si no lo tienes, ese objetivo usa TP automaticamente (asi nunca se queda parado).
-- Cada objetivo tiene un tiempo limite: si no muere / no se recoge, se pone en lista negra unos segundos
-- y pasa al siguiente. Nunca apunta a jugadores ni activa prompts de compra (buy / purchase / shop / robux).
local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players or game:GetService("Players")
local LP = Services.LP or Players.LocalPlayer
local RunService = game:GetService("RunService")

local notify = Utils.notify
local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local addDropdownOption = UI.addDropdownOption
local addTextboxOption = UI.addTextboxOption
local addButtonOption = UI.addButtonOption
local addInfoRowOption = UI.addInfoRowOption
local saveConfig = VH.Config.saveConfig

local GREEN = Color3.fromRGB(50, 195, 75)
local RED = Color3.fromRGB(218, 38, 38)
local AMBER = Color3.fromRGB(255, 190, 60)

local TARGET_MODES = {"NPCs / Mobs", "Items / Drops", "Both"}
local METHODS = {"TP to Target", "Bring Target"}

-- Palabras por defecto para detectar items (si el filtro esta vacio).
local ITEM_WORDS = {
    "coin", "cash", "money", "gem", "orb", "drop", "pickup", "collect", "loot", "chest", "crate", "token",
    "fruit", "candy", "egg", "potion", "xp", "soul", "crystal", "flower", "gold", "diamond", "treasure",
    "reward", "gift", "present", "heart", "bolt", "energy", "bounty",
}
-- Textos de ProximityPrompt que indican "recoger" (sin "open"/"get": activaria todas las puertas).
local ACTION_WORDS = {
    "collect", "pick", "take", "grab", "loot", "claim", "harvest", "mine", "chop", "gather",
}
-- Prompts que cuestan dinero: nunca se activan.
local BUY_WORDS = { "buy", "purchase", "shop", "robux", "premium", "gamepass", "game pass", "store", "unlock" }

-- ===== estado =====
local npcs = {}          -- model -> humanoid
local items = {}         -- instancia -> { kind, inst, part }
local blocked = {}       -- clave -> os.clock() hasta el que esta bloqueada
local conns = {}
local scanToken = 0
local cur                -- objetivo actual
local startCF
local farmed = 0
local lastPick = 0
local lastAttack = 0
local lastStatusUpdate = 0
local rows = {}          -- filas de info (Status, Target, Found, Done)
local statusText, targetText = "Idle", "-"

-- ===== utilidades =====
local function rootOf(model)
    if not model then return nil end
    return model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso")
        or model:FindFirstChild("UpperTorso") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
end

local function parseFilter()
    local words = {}
    local txt = tostring(S.FarmFilter or ""):lower()
    for w in txt:gmatch("[^,;]+") do
        w = w:gsub("^%s+", ""):gsub("%s+$", "")
        if w ~= "" then words[#words + 1] = w end
    end
    return words
end

local function hasAny(str, words)
    str = tostring(str or ""):lower()
    for _, w in ipairs(words) do
        if str:find(w, 1, true) then return true end
    end
    return false
end

local function isPlayerCharacter(inst)
    local model = inst and inst:FindFirstAncestorOfClass("Model")
    while model do
        if Players:GetPlayerFromCharacter(model) then return true end
        model = model.Parent and model.Parent:FindFirstAncestorOfClass("Model") or nil
    end
    return false
end

local function setStatus(text, target)
    statusText = text
    if target ~= nil then targetText = target end
end

-- ===== escaneo (por eventos: no recorre el mapa cada frame) =====
local function considerInstance(inst)
    if inst:IsA("Humanoid") then
        local model = inst.Parent
        if model and model:IsA("Model") and not Players:GetPlayerFromCharacter(model) and model ~= LP.Character then
            npcs[model] = inst
        end
    elseif inst:IsA("TouchTransmitter") then
        local part = inst.Parent
        if part and part:IsA("BasePart") and not isPlayerCharacter(part) then
            items[part] = { kind = "touch", inst = part, part = part }
        end
    elseif inst:IsA("ProximityPrompt") then
        local part = inst.Parent
        if part and part:IsA("Attachment") then part = part.Parent end
        if part and part:IsA("BasePart") and not isPlayerCharacter(part) then
            items[inst] = { kind = "prompt", inst = inst, part = part }
        end
    elseif inst:IsA("ClickDetector") then
        local part = inst.Parent
        if part and part:IsA("BasePart") and not isPlayerCharacter(part) then
            items[inst] = { kind = "click", inst = inst, part = part }
        end
    elseif inst:IsA("Tool") then
        local handle = inst:FindFirstChild("Handle")
        local holder = inst.Parent
        local held = holder and (holder:IsA("Backpack") or (holder:IsA("Model") and holder:FindFirstChildOfClass("Humanoid")))
        if handle and handle:IsA("BasePart") and not held then
            items[inst] = { kind = "tool", inst = inst, part = handle }
        end
    end
end

local function fullScan()
    scanToken += 1
    local token = scanToken
    table.clear(npcs)
    table.clear(items)
    task.spawn(function()
        local descendants = workspace:GetDescendants()
        for i, inst in ipairs(descendants) do
            if token ~= scanToken then return end
            pcall(considerInstance, inst)
            if i % 4000 == 0 then task.wait() end   -- no congela el juego en mapas enormes
        end
    end)
end

-- ===== validacion / seleccion =====
local function isBlocked(key, now)
    local untilT = blocked[key]
    if not untilT then return false end
    if now >= untilT then blocked[key] = nil return false end
    return true
end

local function itemOk(entry, words)
    local inst, part = entry.inst, entry.part
    if not inst.Parent or not part or not part.Parent or not part:IsDescendantOf(workspace) then return false end
    local kind = entry.kind
    local parentName = part.Parent and part.Parent.Name or ""
    if kind == "prompt" then
        if not inst.Enabled then return false end
        local texts = { inst.ActionText, inst.ObjectText, inst.Name, part.Name, parentName }
        for _, t in ipairs(texts) do
            if hasAny(t, BUY_WORDS) then return false end
        end
        if #words > 0 then
            for _, t in ipairs(texts) do if hasAny(t, words) then return true end end
            return false
        end
        return hasAny(inst.ActionText, ACTION_WORDS) or hasAny(inst.ObjectText, ITEM_WORDS)
            or hasAny(part.Name, ITEM_WORDS) or hasAny(parentName, ITEM_WORDS)
    end
    local nameWords = (#words > 0) and words or ITEM_WORDS
    if hasAny(part.Name, nameWords) or hasAny(parentName, nameWords) then
        if kind == "tool" then return true end
        if kind == "click" then return not hasAny(part.Name .. parentName, BUY_WORDS) end
        return true
    end
    return false
end

local function pickTarget(hrp)
    local mode = S.FarmTarget or "NPCs / Mobs"
    local range = tonumber(S.FarmRange) or 500
    local now = os.clock()
    local words = parseFilter()
    local best, bestDist

    if mode ~= "Items / Drops" then
        for model, hum in pairs(npcs) do
            if not model.Parent or not hum.Parent then
                npcs[model] = nil
            elseif hum.Health > 0 and not isBlocked(model, now) then
                local root = rootOf(model)
                if root and (#words == 0 or hasAny(model.Name, words)) then
                    local d = (root.Position - hrp.Position).Magnitude
                    if d <= range and (not bestDist or d < bestDist) then
                        best = { kind = "npc", key = model, model = model, hum = hum, name = model.Name, t0 = now, tries = 0 }
                        bestDist = d
                    end
                end
            end
        end
    end

    if mode ~= "NPCs / Mobs" then
        for key, entry in pairs(items) do
            if not key.Parent then
                items[key] = nil
            elseif not isBlocked(key, now) and itemOk(entry, words) then
                local d = (entry.part.Position - hrp.Position).Magnitude
                if d <= range and (not bestDist or d < bestDist) then
                    best = { kind = "item", key = key, entry = entry, name = entry.part.Name, t0 = now, tries = 0 }
                    bestDist = d
                end
            end
        end
    end
    return best
end

local function targetValid(t)
    if not t then return false end
    if t.kind == "npc" then
        return t.model.Parent ~= nil and t.hum.Parent ~= nil and t.hum.Health > 0 and rootOf(t.model) ~= nil
    end
    return t.key.Parent ~= nil and t.entry.part.Parent ~= nil
end

-- ===== acciones =====
local function ownsNetwork(part)
    if type(isnetworkowner) ~= "function" then return false end
    local ok, res = pcall(isnetworkowner, part)
    return ok and res == true
end

local function touch(a, b)
    if type(firetouchinterest) ~= "function" then return end
    pcall(firetouchinterest, a, b, 0)
    pcall(firetouchinterest, a, b, 1)
end

local function equipTool(char, hum)
    local tool = char:FindFirstChildOfClass("Tool")
    if tool then return tool end
    local backpack = LP:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, t in ipairs(backpack:GetChildren()) do
            if t:IsA("Tool") then
                pcall(function() hum:EquipTool(t) end)
                return t
            end
        end
    end
    return nil
end

local function clickAttack()
    if type(mouse1click) == "function" then
        pcall(mouse1click)
    else
        pcall(function()
            local vu = game:GetService("VirtualUser")
            vu:Button1Down(Vector2.new(0, 0))
            vu:Button1Up(Vector2.new(0, 0))
        end)
    end
end

local function stepNpc(t, char, hrp, hum, now)
    local root = rootOf(t.model)
    if not root then return end
    local dist = tonumber(S.FarmDistance) or 4
    local hover = tonumber(S.FarmHover) or 0
    local method = S.FarmMethod or "TP to Target"

    if method == "Bring Target" and ownsNetwork(root) then
        pcall(function()
            root.CFrame = hrp.CFrame * CFrame.new(0, 0, -dist)
            root.AssemblyLinearVelocity = Vector3.zero
        end)
        setStatus("Bringing + attacking", t.name)
    else
        -- TP (o Bring sin ownership): te pones detras del NPC y lo miras
        local pos = (root.CFrame * CFrame.new(0, hover, dist)).Position
        if (pos - root.Position).Magnitude < 0.5 then pos = root.Position + Vector3.new(0, 0, dist) end
        pcall(function()
            hrp.CFrame = CFrame.lookAt(pos, root.Position)
            hrp.AssemblyLinearVelocity = Vector3.zero
        end)
        setStatus(method == "Bring Target" and "TP (no ownership) + attacking" or "TP + attacking", t.name)
    end

    local delay = (tonumber(S.FarmDelay) or 150) / 1000
    if now - lastAttack >= delay then
        lastAttack = now
        if S.FarmAttack ~= false then
            local tool = equipTool(char, hum)
            if tool then
                pcall(function() tool:Activate() end)
                local handle = tool:FindFirstChild("Handle")
                if handle then
                    touch(handle, root)
                    local head = t.model:FindFirstChild("Head")
                    if head then touch(handle, head) end
                end
            end
        end
        if S.FarmClick == true then clickAttack() end
    end
end

local function stepItem(t, char, hrp, now)
    local entry = t.entry
    local part = entry.part
    local method = S.FarmMethod or "TP to Target"
    if now - (t.lastAct or 0) < 0.25 then
        setStatus("Collecting", t.name)
        return
    end
    t.lastAct = now
    t.tries += 1

    local kind = entry.kind
    if method == "Bring Target" and not part.Anchored and ownsNetwork(part) and kind ~= "prompt" and kind ~= "click" then
        pcall(function()
            part.CFrame = hrp.CFrame * CFrame.new(0, 0, -2)
            part.AssemblyLinearVelocity = Vector3.zero
        end)
        setStatus("Bringing item", t.name)
    else
        pcall(function()
            hrp.CFrame = part.CFrame * CFrame.new(0, 3, 0)
            hrp.AssemblyLinearVelocity = Vector3.zero
        end)
        setStatus("TP to item", t.name)
    end

    if kind == "touch" then
        touch(hrp, part)
    elseif kind == "tool" then
        touch(hrp, part)
    elseif kind == "prompt" then
        local prompt = entry.inst
        pcall(function() prompt.RequiresLineOfSight = false end)
        if type(fireproximityprompt) == "function" then
            pcall(fireproximityprompt, prompt)
        else
            pcall(function()
                prompt:InputHoldBegin()
                task.delay((prompt.HoldDuration or 0) + 0.05, function() pcall(function() prompt:InputHoldEnd() end) end)
            end)
        end
    elseif kind == "click" then
        if type(fireclickdetector) == "function" then pcall(fireclickdetector, entry.inst) end
    end

    if t.tries >= 3 then
        farmed += 1
        blocked[t.key] = now + 6     -- no repetir el mismo item al instante (los que reaparecen)
        cur = nil
    end
end

local function returnToStart()
    local hrp = Utils.getHRP()
    if hrp and startCF and S.FarmReturn ~= false then
        pcall(function()
            hrp.CFrame = startCF
            hrp.AssemblyLinearVelocity = Vector3.zero
        end)
    end
end

local function step()
    if not S.AutoFarm then return end
    local char = LP.Character
    local hrp = Utils.getHRP()
    local hum = Utils.getHum()
    if not (char and hrp and hum) or hum.Health <= 0 then
        cur = nil
        setStatus("Waiting for character...", "-")
        return
    end
    local now = os.clock()

    if cur then
        if not targetValid(cur) then
            -- el NPC murio / el item desaparecio = objetivo completado
            farmed += 1
            cur = nil
        elseif now - cur.t0 > (cur.kind == "npc" and 30 or 10) then
            blocked[cur.key] = now + 30
            setStatus("Target timeout, skipping", cur.name)
            cur = nil
        end
    end

    if not cur then
        if now - lastPick < 0.2 then return end
        lastPick = now
        cur = pickTarget(hrp)
        if not cur then setStatus("Searching for targets...", "-") return end
    end

    if cur.kind == "npc" then
        stepNpc(cur, char, hrp, hum, now)
    else
        stepItem(cur, char, hrp, now)
    end
end

-- ===== info en el drawer =====
local function refreshRows()
    local now = os.clock()
    if now - lastStatusUpdate < 0.4 then return end
    lastStatusUpdate = now
    local npcCount, itemCount = 0, 0
    local words = parseFilter()
    for model, hum in pairs(npcs) do
        if model.Parent and hum.Parent and hum.Health > 0 and (#words == 0 or hasAny(model.Name, words)) then
            npcCount += 1
        end
    end
    for key, entry in pairs(items) do
        if key.Parent and itemOk(entry, words) then itemCount += 1 end
    end
    pcall(function()
        if rows.status then rows.status:SetValue(statusText) end
        if rows.target then rows.target:SetValue(targetText) end
        if rows.found then rows.found:SetValue(string.format("%d NPCs | %d items", npcCount, itemCount)) end
        if rows.done then rows.done:SetValue(tostring(farmed)) end
    end)
end

-- ===== arranque / parada =====
local function disconnectAll()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
end

local function start()
    disconnectAll()
    local hrp = Utils.getHRP()
    startCF = hrp and hrp.CFrame or startCF
    cur = nil
    farmed = 0
    table.clear(blocked)
    fullScan()
    table.insert(conns, workspace.DescendantAdded:Connect(function(inst) pcall(considerInstance, inst) end))
    table.insert(conns, workspace.DescendantRemoving:Connect(function(inst)
        npcs[inst] = nil
        items[inst] = nil
    end))
    table.insert(conns, RunService.Heartbeat:Connect(function()
        local ok, err = pcall(step)
        if not ok then warn("[NEXOS] AutoFarm: " .. tostring(err)) end
        refreshRows()
    end))
    setStatus("Searching for targets...", "-")
end

local function stop(restore)
    disconnectAll()
    scanToken += 1
    cur = nil
    if restore then returnToStart() end
    setStatus("Idle", "-")
    pcall(function()
        if rows.status then rows.status:SetValue("Idle") end
        if rows.target then rows.target:SetValue("-") end
    end)
end

Utils.registerCleanup("AutoFarm", function()
    S.AutoFarm = false
    stop(false)
end)

registerModule("World", "Auto Farm", 580, 50, true, S.AutoFarm, function(v)
    S.AutoFarm = v
    if v then
        start()
        notify("Auto Farm ON - scanning the map...", GREEN)
    else
        stop(true)
        notify("Auto Farm OFF (" .. tostring(farmed) .. " farmed)", AMBER)
    end
    saveConfig()
end, function(drawer)
    addDropdownOption(drawer, "Farm Targets", TARGET_MODES, table.find(TARGET_MODES, S.FarmTarget or "NPCs / Mobs") or 1, function(_, opt)
        S.FarmTarget = opt
        cur = nil
        saveConfig()
    end)
    addDropdownOption(drawer, "Method", METHODS, table.find(METHODS, S.FarmMethod or "TP to Target") or 1, function(_, opt)
        S.FarmMethod = opt
        saveConfig()
    end)
    local tb = addTextboxOption(drawer, "Name Filter (comma separated)", "zombie, boss, coin", function(txt)
        S.FarmFilter = txt
        cur = nil
        saveConfig()
    end)
    if tb and tb.Set then tb.Set(S.FarmFilter or "") end
    addToggleOption(drawer, "Auto Attack (tool)", S.FarmAttack ~= false, function(v) S.FarmAttack = v; saveConfig() end)
    addToggleOption(drawer, "Click Attack (mouse)", S.FarmClick == true, function(v) S.FarmClick = v; saveConfig() end)
    addToggleOption(drawer, "Return to Start on Stop", S.FarmReturn ~= false, function(v) S.FarmReturn = v; saveConfig() end)
    addSliderOption(drawer, "Search Range (studs)", 20, 3000, tonumber(S.FarmRange) or 500, function(v) S.FarmRange = v; saveConfig() end)
    addSliderOption(drawer, "Stay Distance", 2, 20, tonumber(S.FarmDistance) or 4, function(v) S.FarmDistance = v; saveConfig() end)
    addSliderOption(drawer, "Hover Height", 0, 25, tonumber(S.FarmHover) or 0, function(v) S.FarmHover = v; saveConfig() end)
    addSliderOption(drawer, "Attack Delay (ms)", 50, 1000, tonumber(S.FarmDelay) or 150, function(v) S.FarmDelay = v; saveConfig() end)
    addButtonOption(drawer, "Rescan Map", function()
        fullScan()
        cur = nil
        notify("Rescanning map...", AMBER)
    end)
    addButtonOption(drawer, "Clear Blacklist", function()
        table.clear(blocked)
        cur = nil
        notify("Blacklist cleared", GREEN)
    end)
    rows.status = addInfoRowOption(drawer, "Status", statusText)
    rows.target = addInfoRowOption(drawer, "Target", targetText)
    rows.found = addInfoRowOption(drawer, "Found", "-")
    rows.done = addInfoRowOption(drawer, "Farmed", tostring(farmed))
end, false)

if S.AutoFarm then start() end
