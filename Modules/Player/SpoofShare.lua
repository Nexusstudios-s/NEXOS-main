-- NexOs Spoof Share: comparte tu nombre falso (UI Name Spoof) con los demas usuarios del menu
-- que esten en tu servidor. Ellos lo ven sobre tu cabeza en lugar de tu nombre real.
-- (Quien no tiene el menu sigue viendo tu nombre real: el servidor de Roblox no se puede cambiar.)
-- Requiere correr Supabase/supabase_names.sql una vez en el SQL Editor de Supabase.
local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI
local LP = Services.LP
local Players = Services.Players or game:GetService("Players")
local HttpService = game:GetService("HttpService")
local saveConfig = VH.Config.saveConfig

local SUPABASE_URL = "https://pokoeanuojxpuaujnmzh.supabase.co"
local SUPABASE_KEY = "sb_publishable_0GpwqGwukNbNYKhVkZupeg_1Df5frWm"
local TABLE = "nx_names"
local KEEPALIVE, STALE = 25, 100
local BILL = "NexOsSpoofName"

if S.ShareSpoofName == nil then S.ShareSpoofName = true end

local httpRequest = request or http_request or (syn and syn.request) or (http and http.request)

local function rest(method, path, body, prefer)
    if not httpRequest then return nil end
    local headers = { apikey = SUPABASE_KEY }
    if prefer then headers.Prefer = prefer end
    local args = { Url = SUPABASE_URL .. "/rest/v1/" .. path, Method = method, Headers = headers, Timeout = 10 }
    if body then
        headers["Content-Type"] = "application/json"
        args.Body = HttpService:JSONEncode(body)
    end
    local ok, res = pcall(httpRequest, args)
    if not ok or type(res) ~= "table" then return nil end
    local code = tonumber(res.StatusCode or res.Status or res.status_code) or 0
    if code < 200 or code >= 300 then
        if not State._spoofShareWarned then
            State._spoofShareWarned = true
            warn("[SpoofShare] Supabase respondio " .. tostring(code) .. " (corre Supabase/supabase_names.sql en el SQL Editor)")
        end
        return nil
    end
    return res.Body or res.body or true
end

local function myFakeName()
    if not (S.RandomizeUIText and S.ShareSpoofName ~= false) then return nil end
    local t = tostring(S.CustomUIText or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if t == "" then t = "Guest" end
    return t:sub(1, 30)
end

local lastSent, lastPush = nil, 0
local function push(force)
    if State.networkPaused then return end
    local name = myFakeName()
    local sig = name or "\0off"
    if not force and sig == lastSent and os.clock() - lastPush < KEEPALIVE then return end
    if name == nil and lastSent == "\0off" and not force then return end
    lastSent, lastPush = sig, os.clock()
    task.spawn(function()
        rest("POST", TABLE .. "?on_conflict=username", {
            username = LP.Name, job_id = game.JobId, active = name ~= nil, fake_name = name or "",
        }, "resolution=merge-duplicates,return=minimal")
    end)
end

-- ------------------------------------------------------------ dibujar los nombres de otros
local shown = {}   -- [username] = { bill, hum, prevDisplay, name }

local function clearFor(username)
    local e = shown[username]
    shown[username] = nil
    if not e then return end
    pcall(function() if e.bill then e.bill:Destroy() end end)
    pcall(function() if e.hum and e.hum.Parent and e.prevDisplay then e.hum.DisplayDistanceType = e.prevDisplay end end)
end

local function build(head, text)
    local bill = Instance.new("BillboardGui")
    bill.Name = BILL
    bill.Adornee = head
    bill.Size = UDim2.fromOffset(200, 26)
    bill.StudsOffsetWorldSpace = Vector3.new(0, 2.35, 0)
    bill.AlwaysOnTop = false
    bill.MaxDistance = 100
    bill.LightInfluence = 0
    bill.ResetOnSpawn = false
    local lbl = Instance.new("TextLabel")
    lbl.Name = "Name"
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.fromScale(1, 1)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 16
    lbl.TextColor3 = Color3.new(1, 1, 1)
    lbl.TextStrokeTransparency = 0.5
    lbl.Text = text
    lbl.Parent = bill
    bill.Parent = head
    return bill
end

local function show(username, text)
    local plr = Players:FindFirstChild(username)
    local char = plr and plr.Character
    local head = char and char:FindFirstChild("Head")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not head or not hum then return end
    local e = shown[username]
    if e and e.bill and e.bill.Parent == head then
        if e.name ~= text then e.name = text; local l = e.bill:FindFirstChild("Name"); if l then l.Text = text end end
        return
    end
    clearFor(username)
    local prev = hum.DisplayDistanceType
    pcall(function() hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end)   -- oculta el nombre real (solo en TU pantalla)
    shown[username] = { bill = build(head, text), hum = hum, prevDisplay = prev, name = text }
end

local function isoAgo(sec) return os.date("!%Y-%m-%dT%H:%M:%SZ", os.time() - sec) end

local function poll()
    if State.networkPaused then return end
    local body = rest("GET", string.format("%s?job_id=eq.%s&active=eq.true&updated_at=gt.%s&select=username,fake_name&limit=50",
        TABLE, game.JobId, isoAgo(STALE)))
    if type(body) ~= "string" then return end
    local ok, rows = pcall(HttpService.JSONDecode, HttpService, body)
    if not ok or type(rows) ~= "table" then return end
    local seen = {}
    for _, row in ipairs(rows) do
        local u, n = row.username, row.fake_name
        if type(u) == "string" and u ~= LP.Name and type(n) == "string" and n ~= "" then
            seen[u] = true
            show(u, n:sub(1, 30))
        end
    end
    for u in pairs(table.clone(shown)) do if not seen[u] then clearFor(u) end end
end

-- repara tras reaparecer (cuando el personaje cambia, el billboard se pierde)
task.spawn(function()
    local t = 0
    while State.uiRunning ~= false do
        task.wait(1)
        t = t + 1
        for u, e in pairs(table.clone(shown)) do
            local plr = Players:FindFirstChild(u)
            local head = plr and plr.Character and plr.Character:FindFirstChild("Head")
            if not plr or not head or not e.bill or e.bill.Parent ~= head then
                local name = e.name
                clearFor(u)
                if plr and head then show(u, name) end
            end
        end
        if S.ShareSpoofName ~= false or lastSent ~= "\0off" then push(false) end
        if t % 4 == 0 and S.ShareSpoofName ~= false then pcall(poll) end
    end
end)

Utils.registerCleanup("SpoofShare", function()
    for u in pairs(table.clone(shown)) do clearFor(u) end
    lastSent = nil
    push(true)   -- marca inactivo
end)

UI.registerModule("Player", "Share Name Spoof", 300, 150, true, S.ShareSpoofName ~= false, function(v)
    S.ShareSpoofName = v
    if not v then for u in pairs(table.clone(shown)) do clearFor(u) end end
    push(true)
    saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "Comparte tu nombre falso")
    local info = UI.addInfoRowOption(drawer, "Quien lo ve", "usuarios con NexOs")
    if info and info.SetColor then info:SetColor(Color3.fromRGB(255, 208, 64)) end
    UI.addInfoRowOption(drawer, "Requisito", "UI Name Spoof activo")
end, false)

task.defer(function() push(true) end)
