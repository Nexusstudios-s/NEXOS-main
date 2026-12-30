-- NexOs Remote Spy: registra los RemoteEvent / RemoteFunction que dispara TU cliente
-- (FireServer / InvokeServer) con sus argumentos, y genera el codigo para repetir la llamada.
-- Sirve para entender como funciona un juego y armar autofarms. Requiere un executor con
-- hookmetamethod / getnamecallmethod.
local VH = _G.VoidHub
local Services, State, S, UI, Utils = VH.Services, VH.State, VH.State.S, VH.UI, VH.Utils
local RunService = Services.RunService
local notify = Utils.notify
local saveConfig = VH.Config.saveConfig

local function default(k, v) if S[k] == nil then S[k] = v end end
default("RemoteSpyActive", false); default("RemoteSpyIgnoreOwn", true)
default("RemoteSpyIgnore", "Heartbeat,Ping,Camera,MouseMove,Position,Look,Cursor"); default("RemoteSpyPaused", false)

local MAX_LOG = 400
local log = {}            -- { id, t, remote, class, method, args (tabla), n, code, short }
local byRemote = {}       -- [remote] = { remote, count, last = entry }
local blocked = setmetatable({}, { __mode = "k" })
local nextId = 0
local dirty = true
local installed, oldNamecall = false, nil
local selected = nil      -- Remote seleccionado en el dropdown
local feed, dropdown, countRow = nil, nil, nil
local lastDropdown
local uiLoop

-- ---------------------------------------------------------------- serializacion
local function isIdent(s) return type(s) == "string" and s:match("^[%a_][%w_]*$") ~= nil end

local function pathOf(inst)
    if inst == game then return "game" end
    local chain = {}
    local cur = inst
    while cur and cur ~= game do table.insert(chain, 1, cur); cur = cur.Parent end
    if not cur then return "nil --[[" .. tostring(inst.Name) .. " (fuera de game)]]" end
    local out = "game"
    for i, o in ipairs(chain) do
        if i == 1 then out = out .. ':GetService("' .. o.ClassName .. '")'
        elseif isIdent(o.Name) then out = out .. "." .. o.Name
        else out = out .. '["' .. tostring(o.Name):gsub('"', '\\"') .. '"]' end
    end
    return out
end

local function ser(v, depth)
    depth = depth or 0
    local t = typeof(v)
    if t == "string" then
        local s = v
        if #s > 200 then s = s:sub(1, 200) .. "..." end
        return string.format("%q", s)
    elseif t == "number" then
        if v ~= v then return "0/0" end
        if v == math.huge then return "math.huge" elseif v == -math.huge then return "-math.huge" end
        return tostring(v)
    elseif t == "boolean" or t == "nil" then return tostring(v)
    elseif t == "Instance" then return pathOf(v)
    elseif t == "Vector3" then return string.format("Vector3.new(%s, %s, %s)", v.X, v.Y, v.Z)
    elseif t == "Vector2" then return string.format("Vector2.new(%s, %s)", v.X, v.Y)
    elseif t == "CFrame" then
        local c = { v:GetComponents() }
        for i = 1, #c do c[i] = tostring(c[i]) end
        return "CFrame.new(" .. table.concat(c, ", ") .. ")"
    elseif t == "Color3" then return string.format("Color3.new(%s, %s, %s)", v.R, v.G, v.B)
    elseif t == "UDim2" then return string.format("UDim2.new(%s, %s, %s, %s)", v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset)
    elseif t == "EnumItem" then return tostring(v)
    elseif t == "BrickColor" then return 'BrickColor.new("' .. v.Name .. '")'
    elseif t == "table" then
        if depth >= 3 then return "{...}" end
        local parts, n = {}, 0
        for k, val in pairs(v) do
            n = n + 1
            if n > 25 then parts[#parts + 1] = "..."; break end
            if type(k) == "number" and k == #parts + 1 then parts[#parts + 1] = ser(val, depth + 1)
            elseif isIdent(k) then parts[#parts + 1] = k .. " = " .. ser(val, depth + 1)
            else parts[#parts + 1] = "[" .. ser(k, depth + 1) .. "] = " .. ser(val, depth + 1) end
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    elseif t == "function" then return "function() end --[[function]]"
    end
    return "nil --[[" .. t .. "]]"
end

local function buildEntry(remote, method, args, n)
    nextId = nextId + 1
    local parts = {}
    for i = 1, n do parts[i] = ser(args[i]) end
    local code = string.format("local args = {%s}\n%s:%s(table.unpack(args, 1, %d))", table.concat(parts, ", "), pathOf(remote), method, n)
    local shortArgs = table.concat(parts, ", ")
    if #shortArgs > 90 then shortArgs = shortArgs:sub(1, 90) .. "..." end
    return {
        id = nextId, t = os.date("%H:%M:%S"), remote = remote, class = remote.ClassName,
        method = method, n = n, code = code, short = shortArgs,
    }
end

local function ignored(remote)
    local name = remote.Name:lower()
    for w in tostring(S.RemoteSpyIgnore or ""):gmatch("[^,]+") do
        w = w:lower():gsub("^%s+", ""):gsub("%s+$", "")
        if w ~= "" and name:find(w, 1, true) then return true end
    end
    return false
end

local function record(remote, method, args, n)
    if S.RemoteSpyPaused or ignored(remote) then return end
    local entry = buildEntry(remote, method, args, n)
    log[#log + 1] = entry
    if #log > MAX_LOG then table.remove(log, 1) end
    local g = byRemote[remote]
    if not g then g = { remote = remote, count = 0 }; byRemote[remote] = g end
    g.count = g.count + 1
    g.last = entry
    dirty = true
end

-- ---------------------------------------------------------------- hook
local function install()
    if installed then return true end
    if not (hookmetamethod and getnamecallmethod) then return false end
    local wrap = newcclosure or function(f) return f end
    local ok = pcall(function()
        oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
            local method = getnamecallmethod()
            if S.RemoteSpyActive and (method == "FireServer" or method == "InvokeServer") and typeof(self) == "Instance"
                and (self:IsA("RemoteEvent") or self:IsA("RemoteFunction") or self:IsA("UnreliableRemoteEvent")) then
                local own = checkcaller and checkcaller()
                if not (own and S.RemoteSpyIgnoreOwn) then
                    local args = { ... }
                    local n = select("#", ...)
                    local remote = self
                    task.defer(function() pcall(record, remote, method, args, n) end)
                end
                if blocked[self] then return nil end
            end
            return oldNamecall(self, ...)
        end))
    end)
    installed = ok
    return ok
end

-- ---------------------------------------------------------------- UI helpers
local function copy(text)
    local fn = setclipboard or toclipboard or (syn and syn.write_clipboard)
    if fn then pcall(fn, text); notify("Codigo copiado al portapapeles", Color3.fromRGB(50, 195, 75))
    else notify("Tu executor no soporta portapapeles", Color3.fromRGB(235, 169, 75)) end
end

local function uniqueNames()
    local list, seen = {}, {}
    for remote, g in pairs(byRemote) do
        if remote.Parent then
            local label = string.format("%s  (x%d)", remote.Name, g.count)
            if blocked[remote] then label = label .. "  [bloqueado]" end
            list[#list + 1] = { label = label, remote = remote, count = g.count }
        end
    end
    table.sort(list, function(a, b) return a.count > b.count end)
    local labels = {}
    for i = 1, math.min(#list, 40) do labels[#labels + 1] = list[i].label; seen[list[i].label] = list[i].remote end
    return labels, seen
end

local labelToRemote = {}
lastDropdown = 0

local function refreshUI()
    if not dirty then return end
    dirty = false
    if feed and feed.Row and feed.Row.Parent then
        local lines, colors = {}, {}
        local from = math.max(1, #log - 80)
        for i = from, #log do
            local e = log[i]
            local arrow = e.method == "InvokeServer" and "⇄" or "▲"
            lines[#lines + 1] = string.format("#%d [%s] %s %s(%s)", e.id, e.t, arrow, e.remote.Name, e.short)
            colors[#colors + 1] = blocked[e.remote] and Color3.fromRGB(235, 90, 90)
                or (e.method == "InvokeServer" and Color3.fromRGB(255, 190, 110) or Color3.fromRGB(150, 200, 255))
        end
        if #lines == 0 then lines[1] = "Sin llamadas todavia. Activa el modulo y juega."; colors[1] = Color3.fromRGB(160, 160, 170) end
        pcall(function() feed:Replace(lines, colors, false) end)
    end
    if dropdown and os.clock() - lastDropdown > 3 then
        lastDropdown = os.clock()
        local labels, map = uniqueNames()
        labelToRemote = map
        if #labels > 0 then
            pcall(function() dropdown.SetOptions(labels) end)
        end
    end
    if countRow then pcall(function() countRow:SetValue(#log .. " llamadas / " .. (function() local c = 0 for _ in pairs(byRemote) do c = c + 1 end return c end)() .. " remotes") end) end
end

local function selectedRemote() return selected end

-- ---------------------------------------------------------------- modulo
UI.registerModule("Misc", "Remote Spy", 470, 400, true, S.RemoteSpyActive == true, function(v)
    if v and not install() then
        notify("Tu executor no soporta hookmetamethod: Remote Spy no puede activarse", Color3.fromRGB(218, 38, 38))
        S.RemoteSpyActive = false
        local btn = UI.moduleButtons and UI.moduleButtons["Remote Spy"]
        if btn and btn.SetActive then task.defer(function() pcall(btn.SetActive, false) end) end
        return
    end
    S.RemoteSpyActive = v
    saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "REGISTRO (ultimas llamadas)")
    feed = UI.addScrollFeedOption(drawer, 210)
    countRow = UI.addInfoRowOption(drawer, "Total", "0 llamadas")
    UI.addToggleOption(drawer, "Pausar registro", S.RemoteSpyPaused == true, function(v) S.RemoteSpyPaused = v; saveConfig() end)
    UI.addToggleOption(drawer, "Ignorar llamadas de NexOs (checkcaller)", S.RemoteSpyIgnoreOwn ~= false, function(v) S.RemoteSpyIgnoreOwn = v; saveConfig() end)
    UI.addTextboxOption(drawer, "Ignorar remotes cuyo nombre contenga (coma)", "ej: ping, camera", function(v)
        S.RemoteSpyIgnore = tostring(v or ""); saveConfig()
    end, S.RemoteSpyIgnore or "")

    UI.addSectionHeader(drawer, "REMOTE SELECCIONADO")
    dropdown = UI.addDropdownOption(drawer, "Remote", { "(ninguno aun)" }, 1, function(_, label)
        selected = labelToRemote[label]
    end)
    UI.addButtonOption(drawer, "Copiar codigo de su ultima llamada", function()
        local r = selectedRemote()
        local g = r and byRemote[r]
        if not g or not g.last then notify("Selecciona un remote primero", Color3.fromRGB(235, 169, 75)); return end
        copy(g.last.code)
    end)
    UI.addButtonOption(drawer, "Bloquear / desbloquear este remote", function()
        local r = selectedRemote()
        if not r then notify("Selecciona un remote primero", Color3.fromRGB(235, 169, 75)); return end
        blocked[r] = not blocked[r] or nil
        dirty = true
        notify((blocked[r] and "Bloqueado: " or "Desbloqueado: ") .. r.Name, blocked[r] and Color3.fromRGB(235, 90, 90) or Color3.fromRGB(50, 195, 75))
    end)
    UI.addButtonOption(drawer, "Repetir su ultima llamada", function()
        local r = selectedRemote()
        local g = r and byRemote[r]
        if not g or not g.last then notify("Selecciona un remote primero", Color3.fromRGB(235, 169, 75)); return end
        local e = g.last
        -- se reconstruye desde el codigo guardado ejecutandolo (solo valores serializables)
        local fn = loadstring and loadstring(e.code)
        if fn then pcall(fn) else notify("Tu executor no soporta loadstring", Color3.fromRGB(235, 169, 75)) end
    end)
    UI.addTextboxOption(drawer, "Copiar llamada por numero (#)", "ej: 12", function(v)
        local id = tonumber(tostring(v):match("%d+"))
        for _, e in ipairs(log) do if e.id == id then copy(e.code) return end end
        notify("No existe esa llamada", Color3.fromRGB(235, 169, 75))
    end)
    UI.addButtonOption(drawer, "Limpiar registro", function()
        table.clear(log); table.clear(byRemote); selected = nil; dirty = true
        notify("Registro limpiado", Color3.fromRGB(50, 195, 75))
    end)
    dirty = true
end)

task.spawn(function()
    while State.uiRunning ~= false do
        task.wait(0.6)
        pcall(refreshUI)
    end
end)

Utils.registerCleanup("RemoteSpy", function() S.RemoteSpyActive = false end)
if S.RemoteSpyActive == true then task.defer(install) end
