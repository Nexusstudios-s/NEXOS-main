-- NexOs Auto Farm v2
-- Detecta lo farmeable del juego y lo farmea solo:
--   * Coleccionables (monedas, gemas, orbes, drops...):
--       - IMANTAR: trae hacia ti todo lo que tenga fisica (Network Owner) y dispara el Touch desde lejos.
--       - IR: lo que esta anclado / no es tuyo -> te teletransporta (instantaneo o suave), ESPERA un momento
--         a que el juego te registre en el sitio y entonces lo recoge.
--   * Mobs / NPCs: tp junto al mob o lo trae, ataca con tu herramienta; opcion de imantar a TODOS los mobs.
--   * Prompts / Cofres: tp, espera, dispara el prompt (respeta HoldDuration si no es instantaneo).
--   * Auto: items y prompts primero, luego mobs.
-- Extras: anti-AFK, pausa por vida baja, filtros por nombre, volver al inicio al apagar, scan.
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
local addSectionHeader = UI.addSectionHeader
local saveConfig = VH.Config.saveConfig
local notify = Utils.notify

local MODES = { "Auto (detect)", "Mobs / NPCs", "Collectables", "Prompts / Chests" }
local COLLECT = { "Hibrido (traer + ir)", "Traer a mi", "Ir al objeto" }
local MOVE = { "Instantaneo", "Suave" }
local STYLES = { "Behind", "Above", "Below", "Front" }
local MOBSORT = { "Nearest", "Lowest HP", "Highest HP" }
local MOBAPP = { "Teleport to target", "Bring target to me" }

local ITEM_KEYWORDS = {
    "coin", "gem", "cash", "money", "orb", "drop", "pickup", "pick_up", "collect", "crystal", "star", "candy",
    "token", "gold", "diamond", "ruby", "emerald", "reward", "loot", "fruit", "egg", "ore", "herb", "bubble",
    "xp", "exp", "essence", "shard", "treasure", "present", "gift", "ticket", "key", "heart", "powerup", "boost",
}
local PROMPT_KEYWORDS = {
    "collect", "open", "pick", "chest", "claim", "harvest", "mine", "loot", "take", "grab", "reward", "gather",
    "coin", "gem", "treasure", "crate", "egg", "fruit", "plant", "dig",
}

local function default(key, value) if S[key] == nil then S[key] = value end end
default("AutoFarmMode", MODES[1])
default("AutoFarmCollect", COLLECT[1])
default("AutoFarmMove", MOVE[1])
default("AutoFarmSpeed", 120)
default("AutoFarmMobApproach", MOBAPP[1])
default("AutoFarmMobSort", MOBSORT[1])
default("AutoFarmStyle", "Behind")
default("AutoFarmDistance", 4)
default("AutoFarmRange", 400)
default("AutoFarmMagnetRange", 150)
default("AutoFarmFilter", "")
default("AutoFarmTool", "")
default("AutoFarmAttackRate", 0.12)
default("AutoFarmArriveWait", 0.3)   -- espera tras llegar, antes de recoger
default("AutoFarmDelay", 0.25)       -- tiempo que se queda recogiendo
default("AutoFarmStay", 1.2)          -- tiempo MINIMO que te quedas en cada cofre/objeto antes de ir al siguiente
default("AutoFarmBetween", 0.35)      -- pausa entre un objetivo y el siguiente
default("AutoFarmRevisit", 4)
default("AutoFarmTimeout", 10)
default("AutoFarmMinHP", 0)
default("AutoFarmTouchAfar", true)
default("AutoFarmMobMagnet", false)
default("AutoFarmNoclip", true)
default("AutoFarmReturn", true)
default("AutoFarmTouch", true)
default("AutoFarmClick", false)
default("AutoFarmAimCamera", false)
default("AutoFarmInstantPrompt", true)
default("AutoFarmAntiAFK", true)

local farm = {
    running = false, beat = nil, stepped = nil, idled = nil,
    home = nil, target = nil, arrivedAt = nil, targetSince = 0,
    blacklist = {}, touchedAt = setmetatable({}, { __mode = "k" }),
    npcs = {}, items = {}, prompts = {},
    scanning = false, lastScan = 0, lastAttack = 0, lastSim = 0,
    kills = 0, collected = 0,
    statusRow = nil, filterBox = nil, lowHpWarned = false,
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

local function canPull(part)
    return part and part.Parent and not part.Anchored and owned(part)
end

local function boostSimulation()
    local lp = Services.LP
    pcall(function() if sethiddenproperty then sethiddenproperty(lp, "SimulationRadius", 1e9) end end)
    pcall(function() lp.MaximumSimulationRadius = 1e9 end)
end

local function setStatus(text)
    if farm.statusRow and farm.statusRow.Label and farm.statusRow.Label.Parent then
        farm.statusRow:SetValue(text)
    end
end

----------------------------------------------------------------------
-- Escaneo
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
                local pn = d.Parent and d.Parent.Name or ""
                if (matchAny(d.Name, itemKeys) or matchAny(pn, itemKeys)) and d.Size.Magnitude < 80 then
                    local holder = d:FindFirstAncestorOfClass("Model")
                    local bad = holder and (playerChars[holder] or holder:FindFirstChildOfClass("Humanoid"))
                    if not bad then
                        local key = d
                        if d.Parent and d.Parent:IsA("Model") and #d.Parent:GetChildren() <= 12 then key = d.Parent end
                        if not seen[key] then
                            seen[key] = true
                            items[#items + 1] = { kind = "item", key = key, inst = key, part = d, t0 = d.Transparency }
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
farm.scan = scanWorld

----------------------------------------------------------------------
-- Objetivos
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

local function consumed(e)
    if not e.part or not e.part.Parent then return true end
    if e.inst and e.inst ~= e.part and not e.inst.Parent then return true end
    if e.kind == "item" and e.part.Transparency >= 0.95 and (e.t0 or 0) < 0.95 then return true end
    return false
end

local function nearest(list, myPos, range, now, accept)
    local best, bestD = nil, range
    for i = #list, 1, -1 do
        local e = list[i]
        local pos = entryPos(e)
        if not pos then
            table.remove(list, i)
        elseif (farm.blacklist[e.key] or 0) < now and (not accept or accept(e)) then
            local d = (pos - myPos).Magnitude
            if d <= bestD then best, bestD = e, d end
        end
    end
    return best
end

local function pickMob(myPos, now, range)
    local sort = S.AutoFarmMobSort
    if sort == "Nearest" then return nearest(farm.npcs, myPos, range, now) end
    local best, bestV
    for i = #farm.npcs, 1, -1 do
        local e = farm.npcs[i]
        local pos = entryPos(e)
        if not pos then
            table.remove(farm.npcs, i)
        elseif (farm.blacklist[e.key] or 0) < now and (pos - myPos).Magnitude <= range then
            local hp = e.hum.Health
            if not bestV or (sort == "Lowest HP" and hp < bestV) or (sort == "Highest HP" and hp > bestV) then
                best, bestV = e, hp
            end
        end
    end
    return best
end

local function itemAccept(e)
    -- en "Traer a mi" solo se persiguen cosas que NO se pueden traer si el usuario lo pide; aqui: nada que perseguir
    local mode = S.AutoFarmCollect
    if mode == "Traer a mi" then return false end
    if mode == "Hibrido (traer + ir)" then return not canPull(e.part) end
    return true
end

local function pickTarget(myPos, now)
    local mode = S.AutoFarmMode
    local range = tonumber(S.AutoFarmRange) or 400
    if mode == "Mobs / NPCs" then return pickMob(myPos, now, range)
    elseif mode == "Collectables" then return nearest(farm.items, myPos, range, now, itemAccept)
    elseif mode == "Prompts / Chests" then return nearest(farm.prompts, myPos, range, now) end
    return nearest(farm.items, myPos, range, now, itemAccept)
        or nearest(farm.prompts, myPos, range, now)
        or pickMob(myPos, now, range)
end

----------------------------------------------------------------------
-- Movimiento / acciones
----------------------------------------------------------------------
-- Devuelve true cuando ya llegaste. Instantaneo = tp directo; Suave = a X studs/s
local function moveTo(hrp, goal, dt)
    local rot = hrp.CFrame.Rotation
    if S.AutoFarmMove ~= "Suave" then
        hrp.CFrame = CFrame.new(goal) * rot
        hrp.AssemblyLinearVelocity = Vector3.zero
        return true
    end
    local delta = goal - hrp.Position
    local dist = delta.Magnitude
    local stepLen = (tonumber(S.AutoFarmSpeed) or 120) * math.max(dt, 1 / 120)
    if dist <= stepLen then
        hrp.CFrame = CFrame.new(goal) * rot
        hrp.AssemblyLinearVelocity = Vector3.zero
        return true
    end
    hrp.CFrame = CFrame.new(hrp.Position + delta.Unit * stepLen) * rot
    hrp.AssemblyLinearVelocity = Vector3.zero
    return false
end

local function fireTouch(hrp, entry)
    if type(firetouchinterest) ~= "function" then return end
    local list = { entry.part }
    if entry.inst and entry.inst:IsA("Model") then
        for _, d in ipairs(entry.inst:GetChildren()) do
            if d:IsA("BasePart") and d ~= entry.part then list[#list + 1] = d end
        end
    end
    for _, p in ipairs(list) do
        pcall(firetouchinterest, hrp, p, 0)
        pcall(firetouchinterest, hrp, p, 1)
    end
end

-- Imanta objetos cercanos hacia ti y toca desde lejos
local function magnetPass(hrp, now)
    local mode = S.AutoFarmMode
    if mode == "Mobs / NPCs" or mode == "Prompts / Chests" then return end
    local cm = S.AutoFarmCollect
    local doPull = (cm == "Traer a mi" or cm == "Hibrido (traer + ir)")
    local doAfar = S.AutoFarmTouchAfar
    if not doPull and not doAfar then return end
    local range = tonumber(S.AutoFarmMagnetRange) or 150
    local myPos = hrp.Position
    local count = 0
    for i = #farm.items, 1, -1 do
        local e = farm.items[i]
        local pos = entryPos(e)
        if not pos then
            table.remove(farm.items, i)
        elseif (farm.blacklist[e.key] or 0) < now and (pos - myPos).Magnitude <= range then
            count = count + 1
            if count > 60 then break end
            if doPull and canPull(e.part) then
                local goal = CFrame.new(myPos + Vector3.new(0, 1.5, 0))
                if e.inst:IsA("Model") then pcall(function() e.inst:PivotTo(goal) end)
                else e.part.CFrame = goal; e.part.AssemblyLinearVelocity = Vector3.zero end
            end
            if doAfar then
                local last = farm.touchedAt[e.key] or 0
                if now - last > 0.35 then
                    farm.touchedAt[e.key] = now
                    fireTouch(hrp, e)
                end
            end
            if consumed(e) then
                farm.collected = farm.collected + 1
                farm.blacklist[e.key] = now + (tonumber(S.AutoFarmRevisit) or 4)
            end
        end
    end
end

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

local function hitMob(tool, e)
    if S.AutoFarmTouch and type(firetouchinterest) == "function" then
        local handle = tool and tool:FindFirstChild("Handle")
        if handle then
            for _, part in ipairs({ e.root, e.model:FindFirstChild("Head") }) do
                if part then
                    pcall(firetouchinterest, handle, part, 0)
                    pcall(firetouchinterest, handle, part, 1)
                end
            end
        end
    end
end

local function attack(char, hum, e)
    local tool = getTool(char, hum)
    if tool then
        pcall(function() tool:Activate() end)
        hitMob(tool, e)
        if S.AutoFarmMobMagnet then
            for _, other in ipairs(farm.npcs) do
                if other ~= e and other.hum.Parent and other.hum.Health > 0 and other.root.Parent
                    and (other.root.Position - e.root.Position).Magnitude < 25 then
                    hitMob(tool, other)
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

local function mobSpot(root)
    local dist = tonumber(S.AutoFarmDistance) or 4
    local style = S.AutoFarmStyle
    local tp = root.Position
    local flat = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
    if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
    flat = flat.Unit
    local pos
    if style == "Above" then pos = tp + Vector3.new(0, dist, 0)
    elseif style == "Below" then pos = tp - Vector3.new(0, dist, 0)
    elseif style == "Front" then pos = tp + flat * dist
    else pos = tp - flat * dist end
    return pos, Vector3.new(tp.X, pos.Y, tp.Z)
end

local function finishTarget(e, cooldown)
    farm.blacklist[e.key] = os.clock() + (cooldown or 3)
    farm.target = nil
    farm.arrivedAt = nil
    farm.holdPos = nil
    farm.nextAt = os.clock() + (tonumber(S.AutoFarmBetween) or 0.35)
end

----------------------------------------------------------------------
-- Paso principal
----------------------------------------------------------------------
local function step(dt)
    local char = getChar()
    local hum = getHum(char)
    local hrp = getHRP(char)
    if not char or not hum or not hrp or hum.Health <= 0 then
        farm.target = nil; farm.arrivedAt = nil
        return
    end
    local now = os.clock()

    local minHP = tonumber(S.AutoFarmMinHP) or 0
    if minHP > 0 and (hum.Health / math.max(hum.MaxHealth, 1)) * 100 < minHP then
        if not farm.lowHpWarned then
            farm.lowHpWarned = true
            notify("Auto Farm pausado: vida baja", Color3.fromRGB(241, 196, 15))
        end
        farm.target = nil
        setStatus("Pausado (vida baja)")
        return
    end
    farm.lowHpWarned = false

    if now - farm.lastScan > 2 and not farm.scanning then scanWorld() end
    if now - farm.lastSim > 2 then farm.lastSim = now; boostSimulation() end

    magnetPass(hrp, now)

    local e = farm.target
    -- Quedarse un rato en cada cofre/objeto: aunque el juego lo borre o lo marque como recogido al
    -- instante, no saltes al siguiente hasta cumplir el tiempo minimo (AutoFarmStay).
    if e and e.kind ~= "mob" and farm.arrivedAt then
        local stay = tonumber(S.AutoFarmStay) or 1.2
        if now - farm.arrivedAt < stay and (not entryPos(e) or consumed(e)) then
            if farm.holdPos then moveTo(hrp, farm.holdPos, dt) end
            setStatus(string.format("Recogiendo... %.1fs", stay - (now - farm.arrivedAt)))
            return
        end
    end
    if e then
        local pos = entryPos(e)
        if not pos or consumed(e) or (now - farm.targetSince) > (tonumber(S.AutoFarmTimeout) or 10) then
            if e.kind == "mob" and not pos then farm.kills = farm.kills + 1 end
            if e.kind ~= "mob" and (not pos or consumed(e)) then farm.collected = farm.collected + 1 end
            finishTarget(e, pos and 20 or (tonumber(S.AutoFarmRevisit) or 4))
            e = nil
        end
    end
    if not e then
        if farm.nextAt and now < farm.nextAt then return end
        e = pickTarget(hrp.Position, now)
        if not e then
            setStatus(string.format("Buscando... (items %d / mobs %d)", #farm.items, #farm.npcs))
            return
        end
        farm.target = e
        farm.targetSince = now
        farm.arrivedAt = nil
        if e.kind == "item" then e.t0 = e.part.Transparency end
    end

    local arriveWait = tonumber(S.AutoFarmArriveWait) or 0.3

    if e.kind == "mob" then
        local root = e.root
        local bring = S.AutoFarmMobApproach == "Bring target to me" and owned(root)
        if bring then
            local d = math.max(tonumber(S.AutoFarmDistance) or 4, 3)
            local cf = hrp.CFrame * CFrame.new(0, 0, -d)
            root.CFrame = cf
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
            if S.AutoFarmMobMagnet then
                for _, other in ipairs(farm.npcs) do
                    if other ~= e and other.root.Parent and other.hum.Health > 0 and owned(other.root)
                        and (other.root.Position - hrp.Position).Magnitude <= (tonumber(S.AutoFarmMagnetRange) or 150) then
                        other.root.CFrame = cf
                        other.root.AssemblyLinearVelocity = Vector3.zero
                    end
                end
            end
            farm.arrivedAt = farm.arrivedAt or now
        else
            local goal, look = mobSpot(root)
            if moveTo(hrp, goal, dt) then
                hrp.CFrame = CFrame.lookAt(hrp.Position, look + Vector3.new(0, 0, 0.001))
                farm.arrivedAt = farm.arrivedAt or now
            end
        end
        if S.AutoFarmAimCamera then
            local cam = Workspace.CurrentCamera
            if cam then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, root.Position) end
        end
        if farm.arrivedAt and now - farm.arrivedAt >= math.min(arriveWait, 0.4)
            and now - farm.lastAttack >= (tonumber(S.AutoFarmAttackRate) or 0.12) then
            farm.lastAttack = now
            attack(char, hum, e)
        end
        setStatus(string.format("Mob: %s | kills %d", e.model.Name, farm.kills))

    elseif e.kind == "item" then
        local part = e.part
        if canPull(part) and S.AutoFarmCollect ~= "Ir al objeto" then
            local goal = CFrame.new(hrp.Position + Vector3.new(0, 1.5, 0))
            if e.inst:IsA("Model") then pcall(function() e.inst:PivotTo(goal) end) else part.CFrame = goal end
            farm.arrivedAt = farm.arrivedAt or now
        else
            local goal = part.Position + Vector3.new(0, 2, 0)
            if moveTo(hrp, goal, dt) then
                farm.arrivedAt = farm.arrivedAt or now
                farm.holdPos = goal
            end
        end
        -- ESPERA a que el juego te registre en el sitio, luego recoge
        if farm.arrivedAt and now - farm.arrivedAt >= arriveWait then
            fireTouch(hrp, e)
            if now - farm.arrivedAt >= math.max(arriveWait + (tonumber(S.AutoFarmDelay) or 0.25), tonumber(S.AutoFarmStay) or 1.2) then
                farm.collected = farm.collected + 1
                finishTarget(e, tonumber(S.AutoFarmRevisit) or 4)
            end
        end
        setStatus(string.format("Item: %s | recogidos %d", tostring(part.Name), farm.collected))

    elseif e.kind == "prompt" then
        local part = e.part
        local prompt = e.inst
        local pgoal = part.Position + Vector3.new(0, 2.5, 0)
        if moveTo(hrp, pgoal, dt) then
            farm.arrivedAt = farm.arrivedAt or now
            farm.holdPos = pgoal
        end
        if S.AutoFarmInstantPrompt then pcall(function() prompt.HoldDuration = 0 end) end
        if farm.arrivedAt and now - farm.arrivedAt >= math.max(arriveWait, 0.15) then
            if now - (farm.touchedAt[prompt] or 0) > 0.3 then
                farm.touchedAt[prompt] = now
                local fired = false
                if type(fireproximityprompt) == "function" then
                    fired = pcall(fireproximityprompt, prompt)
                end
                if not fired then
                    pcall(function() prompt:InputHoldBegin() end)
                    task.delay(math.max(prompt.HoldDuration, 0.05) + 0.05, function() pcall(function() prompt:InputHoldEnd() end) end)
                end
            end
            local hold = S.AutoFarmInstantPrompt and 0 or (prompt.HoldDuration or 0)
            if now - farm.arrivedAt >= math.max(arriveWait + math.max(tonumber(S.AutoFarmDelay) or 0.25, hold + 0.2), tonumber(S.AutoFarmStay) or 1.2) then
                farm.collected = farm.collected + 1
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
    for _, key in ipairs({ "beat", "stepped", "idled" }) do
        if farm[key] then pcall(function() farm[key]:Disconnect() end); farm[key] = nil end
    end
    local wasRunning = farm.running
    farm.running = false
    farm.target = nil
    farm.arrivedAt = nil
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

    farm.beat = RunService.Heartbeat:Connect(function(dt)
        if not S.AutoFarm then return end
        local ok, err = pcall(step, dt)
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
    farm.idled = Services.LP.Idled:Connect(function()
        if S.AutoFarmAntiAFK then
            pcall(function()
                VirtualUser:CaptureController()
                VirtualUser:ClickButton2(Vector2.new(0, 0))
            end)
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

local function slider(drawer, label, min, max, key, scaleMs)
    local cur = S[key]
    if scaleMs then cur = math.floor((cur or 0) * 1000) end
    addSliderOption(drawer, label, min, max, cur, function(v)
        S[key] = scaleMs and (v / 1000) or v
        saveConfig()
    end)
end

local function dropdown(drawer, label, list, key)
    addDropdownOption(drawer, label, list, table.find(list, S[key]) or 1, function(_, opt) S[key] = opt; saveConfig() end)
end

local function toggle(drawer, label, key)
    addToggleOption(drawer, label, S[key], function(v) S[key] = v; saveConfig() end)
end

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

    addSectionHeader(drawer, "General")
    dropdown(drawer, "Modo", MODES, "AutoFarmMode")
    farm.filterBox = addTextboxOption(drawer, "Filtro de nombre (coma: goblin,coin)", "vacio = automatico", function(txt)
        S.AutoFarmFilter = txt; saveConfig(); farm.lastScan = 0
    end)
    farm.filterBox.Set(S.AutoFarmFilter or "")
    slider(drawer, "Rango de busqueda (studs)", 20, 3000, "AutoFarmRange")
    slider(drawer, "Tiempo max por objetivo (s)", 3, 40, "AutoFarmTimeout")
    slider(drawer, "Pausar si vida < (%)", 0, 90, "AutoFarmMinHP")

    addSectionHeader(drawer, "Recoleccion (items)")
    dropdown(drawer, "Como recoger", COLLECT, "AutoFarmCollect")
    slider(drawer, "Rango del iman (studs)", 20, 1000, "AutoFarmMagnetRange")
    toggle(drawer, "Tocar desde lejos (firetouch)", "AutoFarmTouchAfar")
    slider(drawer, "Espera al llegar, antes de recoger (ms)", 0, 2000, "AutoFarmArriveWait", true)
    slider(drawer, "Tiempo recogiendo (ms)", 50, 2000, "AutoFarmDelay", true)
    slider(drawer, "Quedarse en cada cofre/objeto, minimo (ms)", 0, 6000, "AutoFarmStay", true)
    slider(drawer, "Pausa entre objetivos (ms)", 0, 3000, "AutoFarmBetween", true)
    slider(drawer, "Revisitar item tras (s)", 1, 30, "AutoFarmRevisit")

    addSectionHeader(drawer, "Movimiento")
    dropdown(drawer, "Tipo de teletransporte", MOVE, "AutoFarmMove")
    slider(drawer, "Velocidad suave (studs/s)", 20, 400, "AutoFarmSpeed")
    toggle(drawer, "Noclip mientras farmea", "AutoFarmNoclip")
    toggle(drawer, "Volver al inicio al apagar", "AutoFarmReturn")
    toggle(drawer, "Anti-AFK", "AutoFarmAntiAFK")

    addSectionHeader(drawer, "Mobs / combate")
    dropdown(drawer, "Acercamiento al mob", MOBAPP, "AutoFarmMobApproach")
    dropdown(drawer, "Elegir mob", MOBSORT, "AutoFarmMobSort")
    dropdown(drawer, "Posicion vs mob", STYLES, "AutoFarmStyle")
    slider(drawer, "Distancia al mob (studs)", 2, 15, "AutoFarmDistance")
    local toolBox = addTextboxOption(drawer, "Herramienta (nombre, vacio = la primera)", "sword", function(txt) S.AutoFarmTool = txt; saveConfig() end)
    toolBox.Set(S.AutoFarmTool or "")
    slider(drawer, "Velocidad de ataque (ms)", 30, 800, "AutoFarmAttackRate", true)
    toggle(drawer, "Imantar TODOS los mobs cercanos", "AutoFarmMobMagnet")
    toggle(drawer, "Golpe por touch (melee)", "AutoFarmTouch")
    toggle(drawer, "Click virtual extra", "AutoFarmClick")
    toggle(drawer, "Apuntar camara al mob (armas a distancia)", "AutoFarmAimCamera")

    addSectionHeader(drawer, "Prompts / cofres")
    toggle(drawer, "Prompts instantaneos (HoldDuration 0)", "AutoFarmInstantPrompt")

    addSectionHeader(drawer, "Herramientas")
    local scanRow = addInfoRowOption(drawer, "Ultimo scan", "-")
    addButtonOption(drawer, "Scan: que se puede farmear aqui?", function()
        notify("Escaneando el juego...", Color3.fromRGB(100, 170, 255))
        scanWorld(function(npcs, items, prompts)
            scanRow:SetValue(string.format("%d mobs / %d items / %d prompts", #npcs, #items, #prompts))
            notify(summarize(npcs, items, prompts), Color3.fromRGB(50, 195, 75))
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
    addButtonOption(drawer, "Usar el nombre del item mas cercano como filtro", function()
        local hrp = getHRP(getChar())
        if not hrp then return end
        local e = nearest(farm.items, hrp.Position, math.huge, os.clock())
        if not e then notify("No hay items escaneados. Pulsa Scan primero.", Color3.fromRGB(241, 196, 15)); return end
        S.AutoFarmFilter = e.part.Name
        if farm.filterBox then farm.filterBox.Set(e.part.Name) end
        saveConfig()
        notify("Filtro: " .. e.part.Name, Color3.fromRGB(50, 195, 75))
    end)
    addButtonOption(drawer, "Limpiar filtro", function()
        S.AutoFarmFilter = ""
        if farm.filterBox then farm.filterBox.Set("") end
        farm.lastScan = 0
        saveConfig()
    end)
end, false)

if S.AutoFarm then startFarm() end
