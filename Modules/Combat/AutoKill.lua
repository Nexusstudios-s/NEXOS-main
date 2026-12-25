-- NexOs Auto Kill
-- Caza jugadores solo: elige un objetivo (no aliado), se teletransporta junto a el, equipa tu arma y ataca
-- hasta que muera; luego pasa al siguiente. Respeta team check, amigos, whitelist y ForceField.
--   Metodos: Tool + touch (melee: Activate + firetouch a todo su cuerpo), Tool (solo Activate), Ranged (camara + click)
--   Comando en la Command Bar: kill <jugador>  |  kill all  |  unkill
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
local LP = Services.LP

local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local addDropdownOption = UI.addDropdownOption
local addTextboxOption = UI.addTextboxOption
local addSectionHeader = UI.addSectionHeader
local addInfoRowOption = UI.addInfoRowOption
local saveConfig = VH.Config.saveConfig
local notify = Utils.notify

local METHODS = { "Tool + touch", "Tool", "Ranged (camera + click)" }
local SORTS = { "Nearest", "Lowest HP", "Random" }
local STYLES = { "Behind", "Above", "Below", "Front" }

local function default(k, v) if S[k] == nil then S[k] = v end end
default("AutoKillMethod", METHODS[1])
default("AutoKillSort", SORTS[1])
default("AutoKillStyle", "Behind")
default("AutoKillDistance", 3)
default("AutoKillRange", 2000)
default("AutoKillTarget", "")       -- vacio = cualquiera
default("AutoKillWhitelist", "")
default("AutoKillTool", "")
default("AutoKillRate", 0.1)
default("AutoKillWait", 0.08)
default("AutoKillTimeout", 8)
default("AutoKillTeamCheck", true)
default("AutoKillSkipFriends", true)
default("AutoKillSkipForceField", true)
default("AutoKillNoclip", true)
default("AutoKillReturn", false)
default("AutoKillMinHP", 0)

local ak = { running = false, beat = nil, stepped = nil, target = nil, since = 0, arrivedAt = nil,
    lastAttack = 0, kills = 0, home = nil, friends = {}, blocked = {}, statusRow = nil, targetBox = nil }
VH.AutoKill = ak

local function myChar() return LP.Character end
local function hrpOf(c) return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso")) end
local function humOf(c) return c and c:FindFirstChildOfClass("Humanoid") end

local function setStatus(t)
    if ak.statusRow and ak.statusRow.Label and ak.statusRow.Label.Parent then ak.statusRow:SetValue(t) end
end

local function parseList(text)
    local out = {}
    for piece in string.gmatch(string.lower(tostring(text or "")), "[^,]+") do
        piece = piece:gsub("^%s+", ""):gsub("%s+$", "")
        if piece ~= "" then out[#out + 1] = piece end
    end
    return out
end

local function isFriend(p)
    local cached = ak.friends[p.UserId]
    if cached ~= nil then return cached end
    ak.friends[p.UserId] = false
    task.spawn(function()
        local ok, res = pcall(function() return LP:IsFriendsWith(p.UserId) end)
        ak.friends[p.UserId] = ok and res == true
    end)
    return false
end

local function nameMatches(p, list)
    local n, d = string.lower(p.Name), string.lower(p.DisplayName)
    for _, q in ipairs(list) do
        if n:find(q, 1, true) or d:find(q, 1, true) then return true end
    end
    return false
end

local function valid(p, myPos, now, wl, only)
    if p == LP then return false end
    local c = p.Character
    local h, r = humOf(c), hrpOf(c)
    if not c or not h or not r or h.Health <= 0 then return false end
    if (ak.blocked[p] or 0) > now then return false end
    if (r.Position - myPos).Magnitude > (tonumber(S.AutoKillRange) or 2000) then return false end
    if S.AutoKillTeamCheck and Utils.isAlly(p) then return false end
    if S.AutoKillSkipFriends and isFriend(p) then return false end
    if S.AutoKillSkipForceField and c:FindFirstChildOfClass("ForceField") then return false end
    if #wl > 0 and nameMatches(p, wl) then return false end
    if #only > 0 and not nameMatches(p, only) then return false end
    return true
end

local function pick(myPos, now)
    local wl = parseList(S.AutoKillWhitelist)
    local only = parseList(S.AutoKillTarget)
    if #only == 1 and only[1] == "all" then only = {} end
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if valid(p, myPos, now, wl, only) then list[#list + 1] = p end
    end
    if #list == 0 then return nil end
    local sort = S.AutoKillSort
    if sort == "Random" then return list[math.random(1, #list)] end
    local best, bestV
    for _, p in ipairs(list) do
        local v
        if sort == "Lowest HP" then v = humOf(p.Character).Health
        else v = (hrpOf(p.Character).Position - myPos).Magnitude end
        if not bestV or v < bestV then best, bestV = p, v end
    end
    return best
end

local function getTool(char, hum)
    local want = string.lower(tostring(S.AutoKillTool or ""))
    local function ok(t) return want == "" or string.find(string.lower(t.Name), want, 1, true) ~= nil end
    for _, t in ipairs(char:GetChildren()) do
        if t:IsA("Tool") and ok(t) then return t end
    end
    local bp = LP:FindFirstChildOfClass("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and ok(t) then
                pcall(function() hum:EquipTool(t) end)
                return t
            end
        end
    end
end

local function spot(root)
    local dist = tonumber(S.AutoKillDistance) or 3
    local tp = root.Position
    local flat = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
    if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
    flat = flat.Unit
    local style, pos = S.AutoKillStyle
    if style == "Above" then pos = tp + Vector3.new(0, dist + 1, 0)
    elseif style == "Below" then pos = tp - Vector3.new(0, dist + 1, 0)
    elseif style == "Front" then pos = tp + flat * dist
    else pos = tp - flat * dist end
    return pos, Vector3.new(tp.X, pos.Y, tp.Z)
end

local function attack(char, hum, victim)
    local method = S.AutoKillMethod
    local tool = getTool(char, hum)
    if tool then pcall(function() tool:Activate() end) end
    if method == "Tool + touch" and tool and type(firetouchinterest) == "function" then
        local handle = tool:FindFirstChild("Handle")
        if handle then
            for _, part in ipairs(victim:GetChildren()) do
                if part:IsA("BasePart") then
                    pcall(firetouchinterest, handle, part, 0)
                    pcall(firetouchinterest, handle, part, 1)
                end
            end
        end
    end
    if method == "Ranged (camera + click)" or not tool then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton1(Vector2.new(0, 0))
        end)
    end
end

local function release(blockSecs)
    if ak.target and blockSecs then ak.blocked[ak.target] = os.clock() + blockSecs end
    ak.target, ak.arrivedAt = nil, nil
end

local function step()
    local char = myChar()
    local hum, hrp = humOf(char), hrpOf(char)
    if not char or not hum or not hrp or hum.Health <= 0 then release(); return end
    local now = os.clock()

    local minHP = tonumber(S.AutoKillMinHP) or 0
    if minHP > 0 and hum.Health / math.max(hum.MaxHealth, 1) * 100 < minHP then
        release(); setStatus("Pausado (vida baja)"); return
    end

    local t = ak.target
    if t then
        local c = t.Character
        local h, r = humOf(c), hrpOf(c)
        if not t.Parent or not h or not r or h.Health <= 0 then
            if h and h.Health <= 0 then ak.kills = ak.kills + 1 end
            release(1.5); t = nil
        elseif now - ak.since > (tonumber(S.AutoKillTimeout) or 8)
            or (S.AutoKillSkipForceField and c:FindFirstChildOfClass("ForceField"))
            or (S.AutoKillTeamCheck and Utils.isAlly(t)) then
            release(10); t = nil
        end
    end
    if not t then
        t = pick(hrp.Position, now)
        if not t then setStatus("Sin objetivos (kills " .. ak.kills .. ")"); return end
        ak.target, ak.since, ak.arrivedAt = t, now, nil
    end

    local c = t.Character
    local root = hrpOf(c)
    local pos, look = spot(root)
    hrp.CFrame = CFrame.lookAt(pos, look + Vector3.new(0, 0, 0.001))
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    ak.arrivedAt = ak.arrivedAt or now

    if S.AutoKillMethod == "Ranged (camera + click)" then
        local cam = Workspace.CurrentCamera
        local head = c:FindFirstChild("Head") or root
        if cam then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, head.Position) end
    end
    if now - ak.arrivedAt >= (tonumber(S.AutoKillWait) or 0.08) and now - ak.lastAttack >= (tonumber(S.AutoKillRate) or 0.1) then
        ak.lastAttack = now
        attack(char, hum, c)
    end
    setStatus(string.format("%s | kills %d", t.DisplayName, ak.kills))
end

local function stop(restore)
    for _, k in ipairs({ "beat", "stepped" }) do
        if ak[k] then pcall(function() ak[k]:Disconnect() end); ak[k] = nil end
    end
    local was = ak.running
    ak.running, ak.target, ak.arrivedAt = false, nil, nil
    if was and restore ~= false and S.AutoKillReturn and ak.home then
        local hrp = hrpOf(myChar())
        if hrp then hrp.CFrame = ak.home; hrp.AssemblyLinearVelocity = Vector3.zero end
    end
    ak.home = nil
    setStatus("Apagado")
end
Utils.registerCleanup("AutoKill", function() stop(false) end)

local function start()
    if ak.running then return end
    ak.running = true
    ak.blocked, ak.kills = {}, 0
    local hrp = hrpOf(myChar())
    ak.home = hrp and hrp.CFrame or nil
    ak.beat = RunService.Heartbeat:Connect(function()
        if not S.AutoKill then return end
        local ok, err = pcall(step)
        if not ok and not ak.warned then ak.warned = true; warn("[NexOs AutoKill] " .. tostring(err)) end
    end)
    ak.stepped = RunService.Stepped:Connect(function()
        if not (S.AutoKillNoclip and ak.target) then return end
        local c = myChar()
        if not c then return end
        for _, part in ipairs(c:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
        end
    end)
end

-- API para la Command Bar
ak.kill = function(name)
    name = tostring(name or "")
    S.AutoKillTarget = (name == "all") and "" or name
    if ak.targetBox then ak.targetBox.Set(S.AutoKillTarget) end
    saveConfig()
    local mod = UI.moduleButtons["Auto Kill"]
    if mod and mod.SetActive then mod.SetActive(true) else S.AutoKill = true; start() end
end
ak.stop = function()
    local mod = UI.moduleButtons["Auto Kill"]
    if mod and mod.SetActive then mod.SetActive(false) else S.AutoKill = false; stop(true) end
end

registerModule("Combat", "Auto Kill", 160, 50, true, S.AutoKill, function(v)
    S.AutoKill = v
    if v then
        start()
        notify("Auto Kill ON", Color3.fromRGB(50, 195, 75))
    else
        stop(true)
        notify("Auto Kill OFF", Color3.fromRGB(218, 70, 70))
    end
    saveConfig()
end, function(drawer)
    ak.statusRow = addInfoRowOption(drawer, "Estado", S.AutoKill and "Activo" or "Apagado")
    addSectionHeader(drawer, "Objetivos")
    ak.targetBox = addTextboxOption(drawer, "Solo este jugador (vacio / all = todos)", "nombre...", function(txt) S.AutoKillTarget = txt or ""; release(); saveConfig() end)
    ak.targetBox.Set(S.AutoKillTarget or "")
    local wl = addTextboxOption(drawer, "Whitelist (coma: amigo1,amigo2)", "nombres...", function(txt) S.AutoKillWhitelist = txt or ""; saveConfig() end)
    wl.Set(S.AutoKillWhitelist or "")
    addDropdownOption(drawer, "Elegir objetivo", SORTS, table.find(SORTS, S.AutoKillSort) or 1, function(_, o) S.AutoKillSort = o; saveConfig() end)
    addToggleOption(drawer, "Team check (no matar aliados)", S.AutoKillTeamCheck, function(v) S.AutoKillTeamCheck = v; saveConfig() end)
    addToggleOption(drawer, "No atacar amigos de Roblox", S.AutoKillSkipFriends, function(v) S.AutoKillSkipFriends = v; saveConfig() end)
    addToggleOption(drawer, "Saltar jugadores con ForceField", S.AutoKillSkipForceField, function(v) S.AutoKillSkipForceField = v; saveConfig() end)
    addSliderOption(drawer, "Rango de busqueda (studs)", 50, 5000, S.AutoKillRange, function(v) S.AutoKillRange = v; saveConfig() end)

    addSectionHeader(drawer, "Ataque")
    addDropdownOption(drawer, "Metodo", METHODS, table.find(METHODS, S.AutoKillMethod) or 1, function(_, o) S.AutoKillMethod = o; saveConfig() end)
    local tb = addTextboxOption(drawer, "Herramienta (vacio = la primera)", "sword", function(txt) S.AutoKillTool = txt or ""; saveConfig() end)
    tb.Set(S.AutoKillTool or "")
    addDropdownOption(drawer, "Posicion vs objetivo", STYLES, table.find(STYLES, S.AutoKillStyle) or 1, function(_, o) S.AutoKillStyle = o; saveConfig() end)
    addSliderOption(drawer, "Distancia (studs)", 1, 12, S.AutoKillDistance, function(v) S.AutoKillDistance = v; saveConfig() end)
    addSliderOption(drawer, "Velocidad de ataque (ms)", 30, 800, math.floor((S.AutoKillRate or 0.1) * 1000), function(v) S.AutoKillRate = v / 1000; saveConfig() end)
    addSliderOption(drawer, "Espera al llegar (ms)", 0, 1000, math.floor((S.AutoKillWait or 0.08) * 1000), function(v) S.AutoKillWait = v / 1000; saveConfig() end)
    addSliderOption(drawer, "Tiempo max por objetivo (s)", 2, 30, S.AutoKillTimeout, function(v) S.AutoKillTimeout = v; saveConfig() end)

    addSectionHeader(drawer, "Seguridad")
    addSliderOption(drawer, "Pausar si mi vida < (%)", 0, 90, S.AutoKillMinHP, function(v) S.AutoKillMinHP = v; saveConfig() end)
    addToggleOption(drawer, "Noclip mientras ataca", S.AutoKillNoclip, function(v) S.AutoKillNoclip = v; saveConfig() end)
    addToggleOption(drawer, "Volver al inicio al apagar", S.AutoKillReturn, function(v) S.AutoKillReturn = v; saveConfig() end)
end, false)

if S.AutoKill then start() end
