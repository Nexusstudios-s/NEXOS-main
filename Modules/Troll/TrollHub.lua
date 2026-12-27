-- NexOs Troll (categoria "Troll")
-- Todo esto lo ven los demas jugadores (movimiento fisico / animaciones / chat), sin depender del juego:
--   Orbit Player      : giras alrededor de alguien a la velocidad que quieras
--   Stalker           : Creepy Stare (te paras frente a el mirandolo) / Shadow (pegado detras) / Glitch (tp nervioso)
--   Body Block        : te pones delante de su camino para bloquearlo
--   Mimic Animations  : copias en tiempo real sus animaciones (baile, caminar, emotes)
--   Emote Spam        : bailes y emotes en bucle
--   Chat Spam         : mensajes en bucle (con {name}) al chat de Roblox o al global
--   Haunt Tour / Statue Pose / Fake Ragdoll / Resize Self / Sit-Jump Spam
-- Objetivo en cada modulo: nombre/display, "random" (cambia cada pocos segundos) o vacio = el mas cercano.
local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players
local RunService = Services.RunService
local LP = Services.LP

local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local addDropdownOption = UI.addDropdownOption
local addTextboxOption = UI.addTextboxOption
local addSectionHeader = UI.addSectionHeader
local saveConfig = VH.Config.saveConfig
local notify = Utils.notify

local GREEN = Color3.fromRGB(50, 195, 75)
local RED = Color3.fromRGB(218, 70, 70)
local GRAY = Color3.fromRGB(160, 160, 165)

local function default(k, v) if S[k] == nil then S[k] = v end end
default("TrollOrbitTarget", ""); default("TrollOrbitRadius", 7); default("TrollOrbitSpeed", 3); default("TrollOrbitHeight", 1)
default("TrollStalkTarget", ""); default("TrollStalkMode", "Creepy Stare"); default("TrollStalkDist", 4)
default("TrollBlockTarget", ""); default("TrollBlockDist", 3)
default("TrollMimicTarget", "")
default("TrollEmoteInterval", 4)
default("TrollSpamText", "hola|jajaja|{name} te estoy viendo"); default("TrollSpamInterval", 3.5)
default("TrollSpamGlobal", false); default("TrollSpamTarget", "")

local function hrpOf(c) return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso")) end
local function humOf(c) return c and c:FindFirstChildOfClass("Humanoid") end
local function good(p)
    if not p or p == LP or not p.Parent then return false end
    local c = p.Character
    local h = humOf(c)
    return c ~= nil and h ~= nil and h.Health > 0 and hrpOf(c) ~= nil
end

local picks = {}
local function resolveTarget(key)
    local q = string.lower(tostring(S[key] or ""))
    q = q:gsub("^%s+", ""):gsub("%s+$", "")
    local st = picks[key]
    if not st then st = { p = nil, t = 0 }; picks[key] = st end
    local now = os.clock()
    if q == "random" or q == "all" then
        if not good(st.p) or now - st.t > 8 then
            local list = {}
            for _, p in ipairs(Players:GetPlayers()) do if good(p) then list[#list + 1] = p end end
            st.p = (#list > 0) and list[math.random(1, #list)] or nil
            st.t = now
        end
        return st.p
    end
    if q == "" then
        local myHRP = hrpOf(LP.Character)
        if not myHRP then return nil end
        local best, bd
        for _, p in ipairs(Players:GetPlayers()) do
            if good(p) then
                local d = (hrpOf(p.Character).Position - myHRP.Position).Magnitude
                if not bd or d < bd then best, bd = p, d end
            end
        end
        return best
    end
    local p = Utils.findPlayer(q, false)
    return good(p) and p or nil
end

local function targetBox(drawer, key, label)
    local tb = addTextboxOption(drawer, label or "Objetivo (nombre / random / vacio = mas cercano)", "nombre...", function(txt)
        S[key] = txt or ""
        picks[key] = nil
        saveConfig()
    end)
    tb.Set(S[key] or "")
end

-- ---------------------------------------------------------------- loops
local loops = {}
local function stopLoop(name)
    local l = loops[name]
    if not l then return end
    loops[name] = nil
    for _, c in ipairs(l.conns) do pcall(function() c:Disconnect() end) end
    if l.onStop then pcall(l.onStop) end
end
local function startLoop(name, tick, opts)
    stopLoop(name)
    opts = opts or {}
    local l = { conns = {}, onStop = opts.onStop }
    loops[name] = l
    local state = {}
    table.insert(l.conns, RunService.Heartbeat:Connect(function(dt)
        local ok, err = pcall(tick, dt, state)
        if not ok and not state.warned then state.warned = true; warn("[NexOs Troll:" .. name .. "] " .. tostring(err)) end
    end))
    if opts.noclip then
        table.insert(l.conns, RunService.Stepped:Connect(function()
            local c = LP.Character
            if not c then return end
            for _, part in ipairs(c:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
            end
        end))
    end
    if opts.onStart then pcall(opts.onStart, state) end
end
Utils.registerCleanup("TrollHub", function()
    for name in pairs(loops) do stopLoop(name) end
end)

local function hold(hrp, cf)
    hrp.CFrame = cf
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
end

local function flat(v)
    local f = Vector3.new(v.X, 0, v.Z)
    if f.Magnitude < 0.01 then return Vector3.new(0, 0, -1) end
    return f.Unit
end

local function toggleModule(name, key, startFn, stopFn)
    return function(v)
        S[key] = v
        if v then startFn() else stopFn() end
        saveConfig()
    end
end

-- ---------------------------------------------------------------- Orbit
local function startOrbit()
    startLoop("orbit", function(dt, st)
        if not S.TrollOrbit then return end
        local myHRP = hrpOf(LP.Character)
        local p = resolveTarget("TrollOrbitTarget")
        if not myHRP or not p then return end
        local root = hrpOf(p.Character)
        st.angle = (st.angle or 0) + (tonumber(S.TrollOrbitSpeed) or 3) * dt
        local r = tonumber(S.TrollOrbitRadius) or 7
        local pos = root.Position + Vector3.new(math.cos(st.angle) * r, tonumber(S.TrollOrbitHeight) or 1, math.sin(st.angle) * r)
        hold(myHRP, CFrame.lookAt(pos, root.Position))
    end, { noclip = true })
end
registerModule("Troll", "Orbit Player", 740, 50, true, S.TrollOrbit, toggleModule("Orbit Player", "TrollOrbit", startOrbit, function() stopLoop("orbit") end), function(drawer)
    targetBox(drawer, "TrollOrbitTarget")
    addSliderOption(drawer, "Radio (studs)", 3, 40, S.TrollOrbitRadius, function(v) S.TrollOrbitRadius = v; saveConfig() end)
    addSliderOption(drawer, "Velocidad", 1, 30, S.TrollOrbitSpeed, function(v) S.TrollOrbitSpeed = v; saveConfig() end)
    addSliderOption(drawer, "Altura", -5, 15, S.TrollOrbitHeight, function(v) S.TrollOrbitHeight = v; saveConfig() end)
end, false)

-- ---------------------------------------------------------------- Stalker
local STALK_MODES = { "Creepy Stare", "Shadow", "Glitch" }
local function startStalk()
    startLoop("stalk", function(dt, st)
        if not S.TrollStalk then return end
        local myHRP = hrpOf(LP.Character)
        local p = resolveTarget("TrollStalkTarget")
        if not myHRP or not p then return end
        local root = hrpOf(p.Character)
        local look = flat(root.CFrame.LookVector)
        local dist = tonumber(S.TrollStalkDist) or 4
        local mode = S.TrollStalkMode
        if mode == "Shadow" then
            local pos = root.Position - look * math.max(dist * 0.6, 2)
            hold(myHRP, CFrame.lookAt(pos, pos + look))
        elseif mode == "Glitch" then
            st.t = (st.t or 0) + dt
            if st.t > 0.08 then
                st.t = 0
                local a = math.random() * math.pi * 2
                local pos = root.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * (1.5 + math.random() * dist)
                hold(myHRP, CFrame.lookAt(pos, root.Position))
            end
        else
            local pos = root.Position + look * dist
            hold(myHRP, CFrame.lookAt(pos, root.Position))
        end
    end, { noclip = true })
end
registerModule("Troll", "Stalker", 740, 80, true, S.TrollStalk, toggleModule("Stalker", "TrollStalk", startStalk, function() stopLoop("stalk") end), function(drawer)
    targetBox(drawer, "TrollStalkTarget")
    addDropdownOption(drawer, "Modo", STALK_MODES, table.find(STALK_MODES, S.TrollStalkMode) or 1, function(_, o) S.TrollStalkMode = o; saveConfig() end)
    addSliderOption(drawer, "Distancia (studs)", 2, 20, S.TrollStalkDist, function(v) S.TrollStalkDist = v; saveConfig() end)
end, false)

-- ---------------------------------------------------------------- Body Block
local function startBlock()
    startLoop("block", function()
        if not S.TrollBlock then return end
        local myHRP = hrpOf(LP.Character)
        local p = resolveTarget("TrollBlockTarget")
        if not myHRP or not p then return end
        local root = hrpOf(p.Character)
        local hum = humOf(p.Character)
        local dir = hum.MoveDirection
        if dir.Magnitude < 0.1 then dir = root.CFrame.LookVector end
        dir = flat(dir)
        local pos = root.Position + dir * (tonumber(S.TrollBlockDist) or 3)
        hold(myHRP, CFrame.lookAt(pos, root.Position))
    end)
end
registerModule("Troll", "Body Block", 740, 110, true, S.TrollBlock, toggleModule("Body Block", "TrollBlock", startBlock, function() stopLoop("block") end), function(drawer)
    targetBox(drawer, "TrollBlockTarget")
    addSliderOption(drawer, "Distancia delante (studs)", 2, 10, S.TrollBlockDist, function(v) S.TrollBlockDist = v; saveConfig() end)
end, false)

-- ---------------------------------------------------------------- Mimic
local mimic = { tracks = {}, animate = nil, animateWas = nil }
local function mimicStop()
    stopLoop("mimic")
    for _, tr in pairs(mimic.tracks) do pcall(function() tr:Stop(0.1) end) end
    mimic.tracks = {}
    if mimic.animate and mimic.animate.Parent then pcall(function() mimic.animate.Disabled = mimic.animateWas end) end
    mimic.animate = nil
end
local function startMimic()
    mimicStop()
    local myChar = LP.Character
    local anim = myChar and myChar:FindFirstChild("Animate")
    if anim and anim:IsA("LocalScript") then
        mimic.animate, mimic.animateWas = anim, anim.Disabled
        anim.Disabled = true
    end
    startLoop("mimic", function(dt, st)
        if not S.TrollMimic then return end
        st.t = (st.t or 0) + dt
        if st.t < 0.06 then return end
        st.t = 0
        local c = LP.Character
        local myHum = humOf(c)
        local p = resolveTarget("TrollMimicTarget")
        if not myHum or not p then return end
        local theirHum = humOf(p.Character)
        local theirAnimator = theirHum:FindFirstChildOfClass("Animator")
        local myAnimator = myHum:FindFirstChildOfClass("Animator")
        if not theirAnimator or not myAnimator then return end
        local live = {}
        for _, tr in ipairs(theirAnimator:GetPlayingAnimationTracks()) do
            local id = tr.Animation and tr.Animation.AnimationId
            if id and id ~= "" then
                live[id] = true
                local mine = mimic.tracks[id]
                if not mine then
                    local a = Instance.new("Animation")
                    a.AnimationId = id
                    local ok, loaded = pcall(function() return myAnimator:LoadAnimation(a) end)
                    if ok and loaded then
                        loaded.Priority = Enum.AnimationPriority.Action4
                        loaded.Looped = tr.Looped
                        mimic.tracks[id] = loaded
                        mine = loaded
                    end
                end
                if mine then
                    if not mine.IsPlaying then mine:Play(0.1, math.max(tr.WeightCurrent, 0.01), tr.Speed) end
                    mine:AdjustSpeed(tr.Speed)
                    if math.abs(mine.TimePosition - tr.TimePosition) > 0.25 then pcall(function() mine.TimePosition = tr.TimePosition end) end
                end
            end
        end
        for id, mine in pairs(mimic.tracks) do
            if not live[id] and mine.IsPlaying then mine:Stop(0.15) end
        end
    end)
end
registerModule("Troll", "Mimic Animations", 740, 140, true, S.TrollMimic, toggleModule("Mimic Animations", "TrollMimic", startMimic, mimicStop), function(drawer)
    targetBox(drawer, "TrollMimicTarget")
end, false)

-- ---------------------------------------------------------------- Emote spam
local EMOTES = { "dance", "dance2", "dance3", "laugh", "cheer", "point", "wave" }
local function startEmotes()
    startLoop("emote", function(dt, st)
        if not S.TrollEmote then return end
        st.t = (st.t or 99) + dt
        if st.t < (tonumber(S.TrollEmoteInterval) or 4) then return end
        st.t = 0
        st.i = ((st.i or 0) % #EMOTES) + 1
        local name = EMOTES[st.i]
        local hum = humOf(LP.Character)
        if not hum then return end
        local ok, res = pcall(function() return hum:PlayEmote(name) end)
        if not (ok and res) and VH.ChatBridge and VH.ChatBridge.say then
            VH.ChatBridge.say("/e " .. name)
        end
    end)
end
registerModule("Troll", "Emote Spam", 740, 170, true, S.TrollEmote, toggleModule("Emote Spam", "TrollEmote", startEmotes, function() stopLoop("emote") end), function(drawer)
    addSliderOption(drawer, "Cambiar de emote cada (s)", 1, 30, S.TrollEmoteInterval, function(v) S.TrollEmoteInterval = v; saveConfig() end)
end, false)

-- ---------------------------------------------------------------- Chat spam
local function startSpam()
    startLoop("spam", function(dt, st)
        if not S.TrollSpam then return end
        st.t = (st.t or 99) + dt
        if st.t < (tonumber(S.TrollSpamInterval) or 3.5) then return end
        st.t = 0
        local list = {}
        for piece in string.gmatch(tostring(S.TrollSpamText or ""), "[^|]+") do
            piece = piece:gsub("^%s+", ""):gsub("%s+$", "")
            if piece ~= "" then list[#list + 1] = piece end
        end
        if #list == 0 then return end
        st.i = ((st.i or 0) % #list) + 1
        local text = list[st.i]
        if text:find("{name}", 1, true) then
            local p = resolveTarget("TrollSpamTarget")
            local nm = p and p.DisplayName
            if not nm then
                local all = Players:GetPlayers()
                nm = all[math.random(1, #all)].DisplayName
            end
            text = text:gsub("{name}", nm)
        end
        -- anti-filtro: variacion invisible para que no se bloquee por repeticion
        if st.last == text then text = text .. string.rep(" ", math.random(1, 3)) .. "." end
        st.last = text
        local bridge = VH.ChatBridge
        if not bridge then return end
        if S.TrollSpamGlobal then bridge.sendGlobal(text) else bridge.say(text) end
    end)
end
registerModule("Troll", "Chat Spam", 740, 200, true, S.TrollSpam, toggleModule("Chat Spam", "TrollSpam", function()
    if not VH.ChatBridge then notify("Activa el modulo Chat Bridge para usar Chat Spam", RED) end
    startSpam()
end, function() stopLoop("spam") end), function(drawer)
    local tb = addTextboxOption(drawer, "Mensajes (separados por |  ; {name} = jugador)", "hola|jajaja", function(txt) S.TrollSpamText = txt or ""; saveConfig() end)
    tb.Set(S.TrollSpamText or "")
    targetBox(drawer, "TrollSpamTarget", "Jugador para {name} (vacio = aleatorio)")
    addSliderOption(drawer, "Intervalo (s)", 1, 30, S.TrollSpamInterval, function(v) S.TrollSpamInterval = v; saveConfig() end)
    addToggleOption(drawer, "Enviar al chat GLOBAL del menu", S.TrollSpamGlobal, function(v) S.TrollSpamGlobal = v; saveConfig() end)
end, false)

-- ---------------------------------------------------------------- Haunt Tour
default("TrollHauntDwell", 4); default("TrollHauntStyle", "Behind")
local HAUNT_STYLES = { "Behind", "Front", "Above" }
local function startHaunt()
    startLoop("haunt", function(dt, st)
        if not S.TrollHaunt then return end
        local myHRP = hrpOf(LP.Character)
        if not myHRP then return end
        local now = os.clock()
        if not good(st.p) or now - (st.t or 0) > (tonumber(S.TrollHauntDwell) or 4) then
            local list = {}
            for _, p in ipairs(Players:GetPlayers()) do
                if good(p) and p ~= st.p then list[#list + 1] = p end
            end
            if #list == 0 then return end
            st.p, st.t = list[math.random(1, #list)], now
        end
        local root = hrpOf(st.p.Character)
        local look = flat(root.CFrame.LookVector)
        local style = S.TrollHauntStyle
        if style == "Front" then
            local pos = root.Position + look * 3
            hold(myHRP, CFrame.lookAt(pos, root.Position))
        elseif style == "Above" then
            local pos = root.Position + Vector3.new(0, 6, 0)
            hold(myHRP, CFrame.lookAt(pos, root.Position))
        else
            local pos = root.Position - look * 2.5
            hold(myHRP, CFrame.lookAt(pos, pos + look))
        end
    end, { noclip = true })
end
registerModule("Troll", "Haunt Tour", 740, 230, true, S.TrollHaunt, toggleModule("Haunt Tour", "TrollHaunt", startHaunt, function() stopLoop("haunt") end), function(drawer)
    addDropdownOption(drawer, "Posicion", HAUNT_STYLES, table.find(HAUNT_STYLES, S.TrollHauntStyle) or 1, function(_, o) S.TrollHauntStyle = o; saveConfig() end)
    addSliderOption(drawer, "Segundos con cada jugador", 1, 20, S.TrollHauntDwell, function(v) S.TrollHauntDwell = v; saveConfig() end)
end, false)

-- ---------------------------------------------------------------- Statue Pose
local statue = { animate = nil, was = nil }
local function statueStop()
    stopLoop("statue")
    local hum = humOf(LP.Character)
    local animator = hum and hum:FindFirstChildOfClass("Animator")
    if animator then
        for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do pcall(function() tr:AdjustSpeed(1) end) end
    end
    if statue.animate and statue.animate.Parent then pcall(function() statue.animate.Disabled = statue.was end) end
    statue.animate = nil
end
local function startStatue()
    statueStop()
    local c = LP.Character
    local anim = c and c:FindFirstChild("Animate")
    if anim and anim:IsA("LocalScript") then statue.animate, statue.was = anim, anim.Disabled; anim.Disabled = true end
    startLoop("statue", function(dt, st)
        st.t = (st.t or 0) + dt
        if st.t < 0.1 then return end
        st.t = 0
        local hum = humOf(LP.Character)
        local animator = hum and hum:FindFirstChildOfClass("Animator")
        if not animator then return end
        for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do pcall(function() tr:AdjustSpeed(0) end) end
    end)
end
registerModule("Troll", "Statue Pose", 740, 260, true, S.TrollStatue, toggleModule("Statue Pose", "TrollStatue", startStatue, statueStop), function(drawer)
    UI.addInfoRowOption(drawer, "Info", "Congela tu pose actual")
end, false)

-- ---------------------------------------------------------------- Fake Ragdoll
local ragStates = {}
local function ragStop()
    stopLoop("ragdoll")
    local hum = humOf(LP.Character)
    if hum then
        pcall(function() hum.PlatformStand = false end)
        for st, was in pairs(ragStates) do pcall(function() hum:SetStateEnabled(st, was) end) end
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
    end
    ragStates = {}
end
local function startRagdoll()
    ragStop()
    local hum = humOf(LP.Character)
    local hrp = hrpOf(LP.Character)
    if not hum or not hrp then return end
    for _, st in ipairs({ Enum.HumanoidStateType.GettingUp, Enum.HumanoidStateType.Running, Enum.HumanoidStateType.Landed }) do
        ragStates[st] = hum:GetStateEnabled(st)
        pcall(function() hum:SetStateEnabled(st, false) end)
    end
    pcall(function() hrp.AssemblyLinearVelocity = Vector3.new(math.random(-12, 12), 38, math.random(-12, 12)) end)
    pcall(function() hrp.AssemblyAngularVelocity = Vector3.new(math.random(-8, 8), math.random(-8, 8), math.random(-8, 8)) end)
    startLoop("ragdoll", function(dt, st)
        local h = humOf(LP.Character)
        if not h then return end
        h.PlatformStand = true
        pcall(function() h:ChangeState(Enum.HumanoidStateType.Ragdoll) end)
    end)
end
registerModule("Troll", "Fake Ragdoll", 740, 290, true, S.TrollRagdoll, toggleModule("Fake Ragdoll", "TrollRagdoll", startRagdoll, ragStop), function(drawer)
    UI.addInfoRowOption(drawer, "Info", "Quedas tirado; apaga para levantarte")
end, false)

-- ---------------------------------------------------------------- Resize Self
default("TrollScaleH", 1); default("TrollScaleW", 1); default("TrollScaleD", 1); default("TrollScaleHead", 1)
local SCALE_VALUES = { BodyHeightScale = "TrollScaleH", BodyWidthScale = "TrollScaleW", BodyDepthScale = "TrollScaleD", HeadScale = "TrollScaleHead" }
local scaleOriginal = {}
local function applyScales(restore)
    local hum = humOf(LP.Character)
    if not hum then return end
    for name, key in pairs(SCALE_VALUES) do
        local v = hum:FindFirstChild(name)
        if v and v:IsA("NumberValue") then
            if scaleOriginal[v] == nil then scaleOriginal[v] = v.Value end
            v.Value = restore and scaleOriginal[v] or (tonumber(S[key]) or 1)
        end
    end
end
local function scaleStop()
    stopLoop("scale")
    applyScales(true)
    scaleOriginal = setmetatable({}, { __mode = "k" })
end
local function startScale()
    local hum = humOf(LP.Character)
    if hum and not hum:FindFirstChild("BodyHeightScale") then
        notify("Resize Self: este personaje no tiene valores de escala (R6 o rig custom). No se puede.", RED)
    else
        notify("Resize Self ON (solo lo ves tu: el tamano no se replica a los demas)", Color3.fromRGB(241, 196, 15))
    end
    if hum then pcall(function() hum.AutomaticScalingEnabled = true end) end
    startLoop("scale", function(dt, st)
        st.t = (st.t or 99) + dt
        if st.t < 0.4 then return end
        st.t = 0
        applyScales(false)
    end)
end
local SCALE_PRESETS = {
    ["Gigante"] = { 3, 3, 3, 1 }, ["Diminuto"] = { 0.4, 0.4, 0.4, 1 }, ["Cabezon"] = { 1, 1, 1, 4 },
    ["Panqueque"] = { 0.3, 2.5, 2.5, 1 }, ["Espagueti"] = { 2.5, 0.4, 0.4, 1 }, ["Normal"] = { 1, 1, 1, 1 },
}
local PRESET_NAMES = { "Gigante", "Diminuto", "Cabezon", "Panqueque", "Espagueti", "Normal" }
registerModule("Troll", "Resize Self", 740, 320, true, S.TrollScale, toggleModule("Resize Self", "TrollScale", startScale, scaleStop), function(drawer)
    UI.addInfoRowOption(drawer, "Nota", "R15 y solo lo ves tu")
    addDropdownOption(drawer, "Preset", PRESET_NAMES, 1, function(_, name)
        local p = SCALE_PRESETS[name]
        if not p then return end
        S.TrollScaleH, S.TrollScaleW, S.TrollScaleD, S.TrollScaleHead = p[1], p[2], p[3], p[4]
        saveConfig()
        if S.TrollScale then applyScales(false) else notify("Activa Resize Self para aplicar el preset", GRAY) end
    end)
    addSliderOption(drawer, "Alto (x0.1)", 2, 60, math.floor(S.TrollScaleH * 10), function(v) S.TrollScaleH = v / 10; saveConfig(); if S.TrollScale then applyScales(false) end end)
    addSliderOption(drawer, "Ancho (x0.1)", 2, 60, math.floor(S.TrollScaleW * 10), function(v) S.TrollScaleW = v / 10; saveConfig(); if S.TrollScale then applyScales(false) end end)
    addSliderOption(drawer, "Profundidad (x0.1)", 2, 60, math.floor(S.TrollScaleD * 10), function(v) S.TrollScaleD = v / 10; saveConfig(); if S.TrollScale then applyScales(false) end end)
    addSliderOption(drawer, "Cabeza (x0.1)", 2, 60, math.floor(S.TrollScaleHead * 10), function(v) S.TrollScaleHead = v / 10; saveConfig(); if S.TrollScale then applyScales(false) end end)
end, false)

-- ---------------------------------------------------------------- Sit / Jump spam
default("TrollJitterMode", "Jump Spam"); default("TrollJitterRate", 0.25)
local JITTER_MODES = { "Jump Spam", "Sit Spam", "Both" }
local function startJitter()
    startLoop("jitter", function(dt, st)
        if not S.TrollJitter then return end
        st.t = (st.t or 0) + dt
        if st.t < (tonumber(S.TrollJitterRate) or 0.25) then return end
        st.t = 0
        local hum = humOf(LP.Character)
        if not hum then return end
        local mode = S.TrollJitterMode
        if mode == "Jump Spam" or mode == "Both" then hum.Jump = true end
        if mode == "Sit Spam" or mode == "Both" then hum.Sit = not hum.Sit end
    end)
end
registerModule("Troll", "Sit / Jump Spam", 740, 350, true, S.TrollJitter, toggleModule("Sit / Jump Spam", "TrollJitter", startJitter, function() stopLoop("jitter"); local h = humOf(LP.Character); if h then pcall(function() h.Sit = false end) end end), function(drawer)
    addDropdownOption(drawer, "Modo", JITTER_MODES, table.find(JITTER_MODES, S.TrollJitterMode) or 1, function(_, o) S.TrollJitterMode = o; saveConfig() end)
    addSliderOption(drawer, "Intervalo (ms)", 60, 1000, math.floor(S.TrollJitterRate * 1000), function(v) S.TrollJitterRate = v / 1000; saveConfig() end)
end, false)

-- ---------------------------------------------------------------- Fake Lag (los demas te ven "laguear")
-- Congela tu personaje unos instantes y lo suelta con un tiron; todos los demas ven el rubber-band.
default("TrollLagFreeze", 0.35); default("TrollLagGap", 0.6); default("TrollLagJump", 14)
local function lagStop()
    stopLoop("lag")
    local hrp = hrpOf(LP.Character)
    if hrp then pcall(function() hrp.Anchored = false end) end
end
local function startLag()
    startLoop("lag", function(dt, st)
        local hrp = hrpOf(LP.Character)
        if not hrp then return end
        st.t = (st.t or 0) + dt
        if st.frozen then
            if st.t >= (tonumber(S.TrollLagFreeze) or 0.35) then
                st.frozen = false; st.t = 0
                hrp.Anchored = false
                -- salto hacia delante para que el rubber-band se note
                local look = flat(hrp.CFrame.LookVector)
                hrp.AssemblyLinearVelocity = look * (tonumber(S.TrollLagJump) or 14) * 3
            end
        elseif st.t >= (tonumber(S.TrollLagGap) or 0.6) then
            st.frozen = true; st.t = 0
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.Anchored = true
        end
    end, { onStop = function() local hrp = hrpOf(LP.Character); if hrp then pcall(function() hrp.Anchored = false end) end end })
end
registerModule("Troll", "Fake Lag", 740, 380, true, S.TrollLag, toggleModule("Fake Lag", "TrollLag", startLag, lagStop), function(drawer)
    addSliderOption(drawer, "Congelado (ms)", 100, 1500, math.floor(S.TrollLagFreeze * 1000), function(v) S.TrollLagFreeze = v / 1000; saveConfig() end)
    addSliderOption(drawer, "Tiempo entre lags (ms)", 200, 3000, math.floor(S.TrollLagGap * 1000), function(v) S.TrollLagGap = v / 1000; saveConfig() end)
    addSliderOption(drawer, "Fuerza del tiron", 0, 60, S.TrollLagJump, function(v) S.TrollLagJump = v; saveConfig() end)
end, false)

-- ---------------------------------------------------------------- Rocket (te lanzas al cielo y caes)
default("TrollRocketPower", 220); default("TrollRocketEvery", 4)
local function startRocket()
    startLoop("rocket", function(dt, st)
        local hrp = hrpOf(LP.Character)
        if not hrp then return end
        st.t = (st.t or 0) + dt
        if st.t >= (tonumber(S.TrollRocketEvery) or 4) then
            st.t = 0
            hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, tonumber(S.TrollRocketPower) or 220, hrp.AssemblyLinearVelocity.Z)
        end
    end)
end
registerModule("Troll", "Rocket Launch", 740, 410, true, S.TrollRocket, toggleModule("Rocket Launch", "TrollRocket", startRocket, function() stopLoop("rocket") end), function(drawer)
    addSliderOption(drawer, "Potencia", 60, 600, S.TrollRocketPower, function(v) S.TrollRocketPower = v; saveConfig() end)
    addSliderOption(drawer, "Cada (segundos)", 1, 20, S.TrollRocketEvery, function(v) S.TrollRocketEvery = v; saveConfig() end)
end, false)

-- reanudar los que estaban activos al cargar
if S.TrollOrbit then startOrbit() end
if S.TrollStalk then startStalk() end
if S.TrollBlock then startBlock() end
if S.TrollMimic then startMimic() end
if S.TrollEmote then startEmotes() end
if S.TrollSpam then startSpam() end
if S.TrollHaunt then startHaunt() end
if S.TrollStatue then startStatue() end
if S.TrollRagdoll then startRagdoll() end
if S.TrollScale then startScale() end
if S.TrollJitter then startJitter() end
if S.TrollLag then startLag() end
if S.TrollRocket then startRocket() end
