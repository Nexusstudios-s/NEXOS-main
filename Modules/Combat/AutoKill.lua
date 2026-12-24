-- NexOs Auto Kill
-- Busca enemigos (jugadores y, opcional, NPCs), se coloca junto a ellos, los mira y los ataca
-- con tu herramienta hasta que mueren; luego salta al siguiente. Respeta team check y amigos.
--   * Posicion: Behind / Above / Below / Front / Orbit
--   * Ataque: Tool melee (Activate + touch en el Handle), Click (armas a distancia) o ambos
--   * Espera tras llegar (para que el juego te registre) antes de pegar
--   * Elegir objetivo: mas cercano / menos vida / mas vida / solo nombre
--   * Ignora ForceField, aliados, amigos, lista blanca; pausa por vida baja; volver al inicio al apagar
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
local addInfoRowOption = UI.addInfoRowOption
local addSectionHeader = UI.addSectionHeader
local saveConfig = VH.Config.saveConfig
local notify = Utils.notify

local STYLES = { "Behind", "Above", "Below", "Front", "Orbit" }
local PICK = { "Nearest", "Lowest HP", "Highest HP" }
local METHOD = { "Tool melee", "Click (ranged)", "Both" }

local function default(key, value) if S[key] == nil then S[key] = value end end
default("AutoKillStyle", "Behind")
default("AutoKillPick", PICK[1])
default("AutoKillMethod", METHOD[3])
default("AutoKillDistance", 4)
default("AutoKillRange", 500)
default("AutoKillOrbitSpeed", 3)
default("AutoKillAttackRate", 0.1)
default("AutoKillArriveWait", 0.15)
default("AutoKillTimeout", 12)
default("AutoKillMinHP", 0)
default("AutoKillNPCs", false)
default("AutoKillIgnoreFriends", true)
default("AutoKillTeamCheck", true)
default("AutoKillIgnoreFF", true)
default("AutoKillNoclip", true)
default("AutoKillReturn", true)
default("AutoKillAim", true)
default("AutoKillOnly", "")
default("AutoKillTool", "")
default("AutoKillSmooth", false)

local kill = {
    running = false, beat = nil, stepped = nil,
    target = nil, targetSince = 0, arrivedAt = nil,
    blacklist = {}, lastAttack = 0, kills = 0, orbit = 0,
    home = nil, statusRow = nil, lowHpWarned = false, deathConn = nil,
}
VH.AutoKill = kill

local function getChar() return Services.LP and Services.LP.Character end
local function getHum(c) return c and c:FindFirstChildOfClass("Humanoid") end
local function getHRP(c) return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso") or c.PrimaryPart) end
local function modelRoot(m)
    return m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart or m:FindFirstChild("Torso") or m:FindFirstChild("UpperTorso") or m:FindFirstChildWhichIsA("BasePart")
end

local function setStatus(t)
    if kill.statusRow and kill.statusRow.Label and kill.statusRow.Label.Parent then kill.statusRow:SetValue(t) end
end

local function parseList(text)
    local out = {}
    for piece in string.gmatch(string.lower(tostring(text or "")), "[^,]+") do
        piece = piece:gsub("^%s+", ""):gsub("%s+$", "")
        if piece ~= "" then out[#out + 1] = piece end
    end
    return out
end

local function nameMatches(player, model, list)
    local hay = string.lower((player and (player.Name .. " " .. player.DisplayName)) or model.Name)
    for _, k in ipairs(list) do
        if string.find(hay, k, 1, true) then return true end
    end
    return false
end

-- candidatos validos -> { model, player, hum, root }
local function candidates(myPos, range)
    local out = {}
    local only = parseList(S.AutoKillOnly)
    local lp = Services.LP
    local playerChars = {}

    local function consider(model, player)
        local hum = getHum(model)
        local root = modelRoot(model)
        if not hum or not root or hum.Health <= 0 then return end
        if (kill.blacklist[model] or 0) > os.clock() then return end
        if S.AutoKillIgnoreFF and model:FindFirstChildOfClass("ForceField") then return end
        if #only > 0 and not nameMatches(player, model, only) then return end
        if player then
            if S.AutoKillTeamCheck and Utils.isAlly(player) then return end
            if S.AutoKillIgnoreFriends then
                local ok, fr = pcall(Utils.checkFriendship, player.UserId)
                if ok and fr then return end
            end
        else
            if S.AutoKillTeamCheck and Utils.isAlly(nil, model) then return end
        end
        local d = (root.Position - myPos).Magnitude
        if d > range then return end
        out[#out + 1] = { model = model, player = player, hum = hum, root = root, dist = d }
    end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp and p.Character then
            playerChars[p.Character] = true
            consider(p.Character, p)
        end
    end
    if lp.Character then playerChars[lp.Character] = true end

    if S.AutoKillNPCs then
        local now = os.clock()
        if not kill.npcCache or now - (kill.npcAt or 0) > 1 then
            kill.npcAt = now
            local list = {}
            for _, d in ipairs(Workspace:GetDescendants()) do
                if d:IsA("Humanoid") then
                    local m = d.Parent
                    if m and m:IsA("Model") and not playerChars[m] then list[#list + 1] = m end
                end
            end
            kill.npcCache = list
        end
        for _, m in ipairs(kill.npcCache) do
            if m.Parent and not playerChars[m] then consider(m, nil) end
        end
    end
    return out
end

local function choose(list)
    local pick = S.AutoKillPick
    local best
    for _, c in ipairs(list) do
        if not best then best = c
        elseif pick == "Lowest HP" and c.hum.Health < best.hum.Health then best = c
        elseif pick == "Highest HP" and c.hum.Health > best.hum.Health then best = c
        elseif pick == "Nearest" and c.dist < best.dist then best = c end
    end
    return best
end

local function getTool(char, hum)
    local want = string.lower(tostring(S.AutoKillTool or ""))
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

local function attack(char, hum, c)
    local method = S.AutoKillMethod
    local tool = getTool(char, hum)
    if tool and (method == "Tool melee" or method == "Both") then
        pcall(function() tool:Activate() end)
        local handle = tool:FindFirstChild("Handle")
        if handle and type(firetouchinterest) == "function" then
            for _, part in ipairs({ c.root, c.model:FindFirstChild("Head"), c.model:FindFirstChild("UpperTorso") }) do
                if part then
                    pcall(firetouchinterest, handle, part, 0)
                    pcall(firetouchinterest, handle, part, 1)
                end
            end
        end
    elseif tool then
        pcall(function() tool:Activate() end)
    end
    if method == "Click (ranged)" or method == "Both" then
        pcall(function()
            if mouse1click then mouse1click()
            else
                VirtualUser:CaptureController()
                VirtualUser:ClickButton1(Vector2.new(0, 0))
            end
        end)
    end
end

local function spot(c, dt)
    local dist = tonumber(S.AutoKillDistance) or 4
    local style = S.AutoKillStyle
    local tp = c.root.Position
    local flat = Vector3.new(c.root.CFrame.LookVector.X, 0, c.root.CFrame.LookVector.Z)
    if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
    flat = flat.Unit
    local pos
    if style == "Above" then pos = tp + Vector3.new(0, dist, 0)
    elseif style == "Below" then pos = tp - Vector3.new(0, dist, 0)
    elseif style == "Front" then pos = tp + flat * dist
    elseif style == "Orbit" then
        kill.orbit = kill.orbit + dt * (tonumber(S.AutoKillOrbitSpeed) or 3)
        pos = tp + Vector3.new(math.cos(kill.orbit) * dist, 0, math.sin(kill.orbit) * dist)
    else pos = tp - flat * dist end
    return pos, Vector3.new(tp.X, pos.Y, tp.Z)
end

local function finish(c, cooldown)
    kill.blacklist[c.model] = os.clock() + (cooldown or 2)
    kill.target = nil
    kill.arrivedAt = nil
end

local function step(dt)
    local char = getChar()
    local hum = getHum(char)
    local hrp = getHRP(char)
    if not (char and hum and hrp) or hum.Health <= 0 then
        kill.target = nil; kill.arrivedAt = nil
        return
    end
    local now = os.clock()

    local minHP = tonumber(S.AutoKillMinHP) or 0
    if minHP > 0 and (hum.Health / math.max(hum.MaxHealth, 1)) * 100 < minHP then
        if not kill.lowHpWarned then
            kill.lowHpWarned = true
            notify("Auto Kill pausado: vida baja", Color3.fromRGB(241, 196, 15))
        end
        kill.target = nil
        setStatus("Pausado (vida baja)")
        return
    end
    kill.lowHpWarned = false

    local c = kill.target
    if c then
        local alive = c.model.Parent and c.hum.Parent and c.hum.Health > 0 and c.root.Parent
        if not alive then
            kill.kills = kill.kills + 1
            finish(c, 1.5)
            c = nil
        elseif now - kill.targetSince > (tonumber(S.AutoKillTimeout) or 12) then
            finish(c, 8)   -- no muere (invencible / lejos): probar con otro
            c = nil
        elseif S.AutoKillIgnoreFF and c.model:FindFirstChildOfClass("ForceField") then
            finish(c, 3)
            c = nil
        end
    end
    if not c then
        c = choose(candidates(hrp.Position, tonumber(S.AutoKillRange) or 500))
        if not c then setStatus(string.format("Sin objetivos | kills %d", kill.kills)); return end
        kill.target = c
        kill.targetSince = now
        kill.arrivedAt = nil
    end

    local goal, look = spot(c, dt)
    local arrived
    if S.AutoKillSmooth then
        local delta = goal - hrp.Position
        local stepLen = 150 * math.max(dt, 1 / 120)
        if delta.Magnitude <= stepLen then arrived = true; hrp.CFrame = CFrame.new(goal)
        else hrp.CFrame = CFrame.new(hrp.Position + delta.Unit * stepLen) end
    else
        hrp.CFrame = CFrame.new(goal)
        arrived = true
    end
    if (look - goal).Magnitude > 0.05 then
        hrp.CFrame = CFrame.lookAt(hrp.Position, look)
    end
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    if arrived then kill.arrivedAt = kill.arrivedAt or now end

    if S.AutoKillAim then
        local cam = Workspace.CurrentCamera
        if cam then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, c.root.Position) end
    end

    if kill.arrivedAt and now - kill.arrivedAt >= (tonumber(S.AutoKillArriveWait) or 0.15)
        and now - kill.lastAttack >= (tonumber(S.AutoKillAttackRate) or 0.1) then
        kill.lastAttack = now
        attack(char, hum, c)
    end
    local nm = c.player and c.player.DisplayName or c.model.Name
    setStatus(string.format("%s (%d HP) | kills %d", nm, math.floor(c.hum.Health), kill.kills))
end

local function stopKill(restore)
    for _, key in ipairs({ "beat", "stepped" }) do
        if kill[key] then pcall(function() kill[key]:Disconnect() end); kill[key] = nil end
    end
    local was = kill.running
    kill.running = false
    kill.target = nil
    kill.arrivedAt = nil
    if was and restore ~= false and S.AutoKillReturn and kill.home then
        local hrp = getHRP(getChar())
        if hrp then
            hrp.CFrame = kill.home
            hrp.AssemblyLinearVelocity = Vector3.zero
        end
    end
    kill.home = nil
    setStatus("Apagado")
end
Utils.registerCleanup("AutoKill", function() stopKill(false) end)

local function startKill()
    if kill.running then return end
    kill.running = true
    kill.blacklist = {}
    kill.kills = 0
    local hrp = getHRP(getChar())
    kill.home = hrp and hrp.CFrame or nil
    kill.beat = RunService.Heartbeat:Connect(function(dt)
        if not S.AutoKill then return end
        local ok, err = pcall(step, dt)
        if not ok and not kill.warned then
            kill.warned = true
            warn("[NexOs AutoKill] " .. tostring(err))
        end
    end)
    kill.stepped = RunService.Stepped:Connect(function()
        if not (S.AutoKillNoclip and kill.target) then return end
        local char = getChar()
        if not char then return end
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
        end
    end)
end

-- API: ;kill <jugador> fija un objetivo y enciende el modulo
function kill.setOnly(name)
    S.AutoKillOnly = name or ""
    saveConfig()
end
function kill.start()
    local mod = UI.moduleButtons and UI.moduleButtons["Auto Kill"]
    if mod and mod.SetActive then mod.SetActive(true) else S.AutoKill = true; startKill() end
end

registerModule("Combat", "Auto Kill", 20, 50, true, S.AutoKill, function(v)
    S.AutoKill = v
    if v then
        startKill()
        notify("Auto Kill ON", Color3.fromRGB(218, 70, 70))
    else
        stopKill(true)
        notify("Auto Kill OFF", Color3.fromRGB(160, 160, 165))
    end
    saveConfig()
end, function(drawer)
    kill.statusRow = addInfoRowOption(drawer, "Estado", S.AutoKill and "Activo" or "Apagado")

    addSectionHeader(drawer, "Objetivos")
    local only = addTextboxOption(drawer, "Solo estos (coma: nombre1,nombre2)", "vacio = todos los enemigos", function(txt) S.AutoKillOnly = txt; saveConfig() end)
    only.Set(S.AutoKillOnly or "")
    addDropdownOption(drawer, "Elegir objetivo", PICK, table.find(PICK, S.AutoKillPick) or 1, function(_, o) S.AutoKillPick = o; saveConfig() end)
    addSliderOption(drawer, "Rango de busqueda (studs)", 20, 3000, S.AutoKillRange, function(v) S.AutoKillRange = v; saveConfig() end)
    addToggleOption(drawer, "Team check (no mata aliados)", S.AutoKillTeamCheck, function(v) S.AutoKillTeamCheck = v; saveConfig() end)
    addToggleOption(drawer, "Ignorar amigos", S.AutoKillIgnoreFriends, function(v) S.AutoKillIgnoreFriends = v; saveConfig() end)
    addToggleOption(drawer, "Ignorar jugadores con ForceField", S.AutoKillIgnoreFF, function(v) S.AutoKillIgnoreFF = v; saveConfig() end)
    addToggleOption(drawer, "Tambien NPCs / bots", S.AutoKillNPCs, function(v) S.AutoKillNPCs = v; saveConfig() end)

    addSectionHeader(drawer, "Posicion")
    addDropdownOption(drawer, "Estilo", STYLES, table.find(STYLES, S.AutoKillStyle) or 1, function(_, o) S.AutoKillStyle = o; saveConfig() end)
    addSliderOption(drawer, "Distancia (studs)", 2, 15, S.AutoKillDistance, function(v) S.AutoKillDistance = v; saveConfig() end)
    addSliderOption(drawer, "Velocidad de orbita", 1, 12, S.AutoKillOrbitSpeed, function(v) S.AutoKillOrbitSpeed = v; saveConfig() end)
    addToggleOption(drawer, "Movimiento suave (en vez de tp)", S.AutoKillSmooth, function(v) S.AutoKillSmooth = v; saveConfig() end)
    addToggleOption(drawer, "Noclip mientras mata", S.AutoKillNoclip, function(v) S.AutoKillNoclip = v; saveConfig() end)

    addSectionHeader(drawer, "Ataque")
    addDropdownOption(drawer, "Metodo", METHOD, table.find(METHOD, S.AutoKillMethod) or 3, function(_, o) S.AutoKillMethod = o; saveConfig() end)
    local tool = addTextboxOption(drawer, "Herramienta (nombre, vacio = la primera)", "sword", function(txt) S.AutoKillTool = txt; saveConfig() end)
    tool.Set(S.AutoKillTool or "")
    addSliderOption(drawer, "Velocidad de ataque (ms)", 30, 800, math.floor((S.AutoKillAttackRate or 0.1) * 1000), function(v) S.AutoKillAttackRate = v / 1000; saveConfig() end)
    addSliderOption(drawer, "Espera al llegar (ms)", 0, 1500, math.floor((S.AutoKillArriveWait or 0.15) * 1000), function(v) S.AutoKillArriveWait = v / 1000; saveConfig() end)
    addSliderOption(drawer, "Tiempo max por objetivo (s)", 3, 60, S.AutoKillTimeout, function(v) S.AutoKillTimeout = v; saveConfig() end)
    addToggleOption(drawer, "Apuntar camara al objetivo", S.AutoKillAim, function(v) S.AutoKillAim = v; saveConfig() end)

    addSectionHeader(drawer, "Seguridad")
    addSliderOption(drawer, "Pausar si mi vida < (%)", 0, 90, S.AutoKillMinHP, function(v) S.AutoKillMinHP = v; saveConfig() end)
    addToggleOption(drawer, "Volver al inicio al apagar", S.AutoKillReturn, function(v) S.AutoKillReturn = v; saveConfig() end)
end, false)

if S.AutoKill then startKill() end
