-- NexOs Photo Mode: oculta TODA la interfaz (menu NexOs, UI del juego, UI de Roblox, nombres,
-- tags, ESP/Highlights) con una tecla configurable. No toca tu personaje ni la camara, asi que
-- Fly, Fly Bypass, Freecam, etc. siguen funcionando normal mientras haces la foto.
-- Opcionalmente activa la Freecam de NexOs (apagada por defecto).
local VH = _G.VoidHub
local Services, State, S, UI, Utils = VH.Services, VH.State, VH.State.S, VH.UI, VH.Utils
local UIS = Services.UserInputService
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local saveConfig = VH.Config.saveConfig
local Workspace = Services.Workspace

local function default(k, v) if S[k] == nil then S[k] = v end end
default("PhotoHideNexOs", true); default("PhotoHideGameUI", true); default("PhotoHideRoblox", true)
default("PhotoHideNames", true); default("PhotoHideESP", true); default("PhotoFreecam", false)

local key = Enum.KeyCode.P
if type(S.PhotoModeKey) == "string" then
    pcall(function() key = Enum.KeyCode[S.PhotoModeKey] or key end)
end

local active = false
local ownsFreecam = false
local hiddenEnabled = {}      -- [Instance] = valor anterior de .Enabled
local coreStates = {}         -- [CoreGuiType] = bool
local nameStates = {}         -- [Humanoid] = DisplayDistanceType anterior
local conns = {}

local NEX_NAMES = {
    NexOsTag = true, NetworkUserTag = true, NexOsSpoofName = true, NexOsItemTag = true, NexOS_ItemTag = true,
}

local function hideInst(inst)
    if hiddenEnabled[inst] ~= nil then return end
    local ok, prev = pcall(function() return inst.Enabled end)
    if not ok then return end
    hiddenEnabled[inst] = prev
    pcall(function() inst.Enabled = false end)
end

local function guiRoots()
    local roots = {}
    local hui
    pcall(function() if gethui then hui = gethui() end end)
    if hui then table.insert(roots, hui) end
    local core = Services.CoreGui
    if core and core ~= hui then table.insert(roots, core) end
    return roots, hui
end

local function isNexGui(inst)
    return inst == _G.NexOs_ScreenGui or (inst:IsA("ScreenGui") and (inst.Name:match("^Nex") or inst.Name:match("^Void") or inst.Name:match("^NexOs")))
end

local function sweepNexOs()
    if S.PhotoHideNexOs and _G.NexOs_ScreenGui then hideInst(_G.NexOs_ScreenGui) end
    local roots, hui = guiRoots()
    for _, root in ipairs(roots) do
        for _, inst in ipairs(root:GetChildren()) do
            if inst:IsA("ScreenGui") then
                -- gethui() es nuestro espacio: se oculta todo; en CoreGui solo lo que sea de NexOs
                if (hui and root == hui and hui ~= Services.CoreGui and not inst.Name:match("^Roblox")) or isNexGui(inst) then
                    if S.PhotoHideNexOs then hideInst(inst) end
                end
            end
        end
        if S.PhotoHideESP then
            for _, inst in ipairs(root:GetDescendants()) do
                if inst:IsA("BillboardGui") or inst:IsA("Highlight") or inst:IsA("SurfaceGui") then hideInst(inst) end
            end
        end
    end
end

local function sweepWorld()
    if not (S.PhotoHideESP or S.PhotoHideNames) then return end
    for _, inst in ipairs(Workspace:GetDescendants()) do
        if inst:IsA("BillboardGui") and (NEX_NAMES[inst.Name] or S.PhotoHideESP) then
            if NEX_NAMES[inst.Name] or S.PhotoHideNames then hideInst(inst) end
        elseif inst:IsA("Highlight") and S.PhotoHideESP then
            hideInst(inst)
        end
    end
end

local function sweepGameUI()
    if not S.PhotoHideGameUI then return end
    local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pg then return end
    for _, g in ipairs(pg:GetChildren()) do
        if g:IsA("ScreenGui") then hideInst(g) end
    end
end

local function sweepNames()
    if not S.PhotoHideNames then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
        if hum and nameStates[hum] == nil then
            nameStates[hum] = hum.DisplayDistanceType
            pcall(function() hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end)
        end
    end
end

local function sweepAll()
    pcall(sweepNexOs); pcall(sweepWorld); pcall(sweepGameUI); pcall(sweepNames)
end

local function setCore(hide)
    if hide then
        for _, t in ipairs(Enum.CoreGuiType:GetEnumItems()) do
            if t ~= Enum.CoreGuiType.All then
                local ok, v = pcall(function() return StarterGui:GetCoreGuiEnabled(t) end)
                if ok then coreStates[t] = v end
            end
        end
        pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end)
    else
        for t, v in pairs(coreStates) do pcall(function() StarterGui:SetCoreGuiEnabled(t, v) end) end
        table.clear(coreStates)
    end
end

local function setPhoto(value)
    value = value == true
    if value == active then return end
    active = value
    State.PhotoModeActive = active
    S.PhotoMode = active

    if active then
        if S.PhotoHideRoblox then setCore(true) end
        sweepAll()
        -- lo que aparezca nuevo mientras dura la foto tambien se oculta
        table.insert(conns, Workspace.DescendantAdded:Connect(function(inst)
            if inst:IsA("BillboardGui") or inst:IsA("Highlight") then task.defer(function() if active then sweepWorld() end end) end
        end))
        local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if pg then table.insert(conns, pg.ChildAdded:Connect(function() task.defer(function() if active then sweepGameUI() end end) end)) end
        task.spawn(function()
            while active do
                task.wait(0.6)
                if active then sweepAll() end
            end
        end)
        if S.PhotoFreecam and not State.isFreecam and Utils.enableFreecam then
            ownsFreecam = pcall(Utils.enableFreecam)
        end
    else
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        table.clear(conns)
        for inst, prev in pairs(hiddenEnabled) do
            pcall(function() if inst.Parent then inst.Enabled = prev end end)
        end
        table.clear(hiddenEnabled)
        for hum, prev in pairs(nameStates) do
            pcall(function() if hum.Parent then hum.DisplayDistanceType = prev end end)
        end
        table.clear(nameStates)
        setCore(false)
        if ownsFreecam and State.isFreecam and Utils.disableFreecam then pcall(Utils.disableFreecam) end
        ownsFreecam = false
    end
end

local function toggleFromKey()
    local btn = UI.moduleButtons and UI.moduleButtons["Photo Mode"]
    if btn and btn.SetActive then btn.SetActive(not active) else setPhoto(not active) end
end

UI.registerModule("Render", "Photo Mode", 480, 50, true, false, function(v)
    setPhoto(v)
    saveConfig()
end, function(drawer)
    UI.addKeybindOption(drawer, "Tecla Modo Foto (activar / salir)", key, function(newKey)
        key = newKey or Enum.KeyCode.Unknown
        S.PhotoModeKey = key.Name
        saveConfig()
    end)
    UI.addSectionHeader(drawer, "Que se oculta")
    UI.addToggleOption(drawer, "Menu y paneles de NexOs", S.PhotoHideNexOs, function(v) S.PhotoHideNexOs = v; saveConfig() end)
    UI.addToggleOption(drawer, "UI del juego (PlayerGui)", S.PhotoHideGameUI, function(v) S.PhotoHideGameUI = v; saveConfig() end)
    UI.addToggleOption(drawer, "UI de Roblox (chat, lista, barra)", S.PhotoHideRoblox, function(v) S.PhotoHideRoblox = v; saveConfig() end)
    UI.addToggleOption(drawer, "Nombres y tags sobre las cabezas", S.PhotoHideNames, function(v) S.PhotoHideNames = v; saveConfig() end)
    UI.addToggleOption(drawer, "ESP / Highlights / Items ESP", S.PhotoHideESP, function(v) S.PhotoHideESP = v; saveConfig() end)
    UI.addSectionHeader(drawer, "Camara")
    UI.addToggleOption(drawer, "Usar Freecam al entrar (apagado = sigues volando)", S.PhotoFreecam == true, function(v) S.PhotoFreecam = v; saveConfig() end)
    UI.addInfoRowOption(drawer, "Salir", "tu tecla de Modo Foto")
end)

local keyConn = UIS.InputBegan:Connect(function(input, processed)
    if processed or UIS:GetFocusedTextBox() then return end
    if key ~= Enum.KeyCode.Unknown and input.KeyCode == key then toggleFromKey() end
end)

Utils.registerCleanup("PhotoMode", function()
    pcall(function() keyConn:Disconnect() end)
    if active then setPhoto(false) end
end)
