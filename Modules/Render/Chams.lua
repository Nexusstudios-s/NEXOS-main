local VH = _G.VoidHub
local State = VH.State
local S = State.S
local UI = VH.UI

-- Keep references to the highlights created by this session only.
State.chamsByPlayer = {}
function VH.releaseChams(player)
    local highlight = State.chamsByPlayer[player]
    if highlight then
        State.chamsByPlayer[player] = nil
        pcall(function() highlight:Destroy() end)
    end
end

-- Carpeta oculta (gethui / CoreGui) donde viven los Highlights: el juego no puede verla ni borrarla.
function VH.getChamsParent()
    if State.chamsParent and State.chamsParent.Parent then return State.chamsParent end
    local host
    if type(gethui) == "function" then
        local ok, res = pcall(gethui)
        if ok and res then host = res end
    end
    host = host or game:GetService("CoreGui")
    local folder = host:FindFirstChild("VoidChamsHost")
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = "VoidChamsHost"
        folder.Parent = host
    end
    State.chamsParent = folder
    return folder
end

function VH.clearChams()
    for player in pairs(State.chamsByPlayer) do VH.releaseChams(player) end
    State.chamsActive = false
    State.chamsChar = {}
    if State.chamsParent then pcall(function() State.chamsParent:Destroy() end); State.chamsParent = nil end
end
VH.Utils.registerCleanup("Chams", VH.clearChams)

local registerModule = UI.registerModule

local addDropdownOption = UI.addDropdownOption
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption

local saveConfig = VH.Config.saveConfig

registerModule("Render", "Chams", 440, 50, true, S.Chams, function(v)
    S.Chams = v
    if not v then VH.clearChams() end
    saveConfig()
end, function(drawer)
    addToggleOption(drawer, "Chams Team Check (hide allies)", S.ChamsTeamCheck == true, function(v) S.ChamsTeamCheck = v; saveConfig() end)
    addSliderOption(drawer, "Fill Transparency %", 0, 100, tonumber(S.ChamsFillTransparency) or 50, function(v) S.ChamsFillTransparency = v; saveConfig() end)
    addDropdownOption(drawer, "Chams Color", {"Team Color", "Red", "Green", "Blue", "Yellow", "Cyan", "White"}, table.find({"Team Color", "Red", "Green", "Blue", "Yellow", "Cyan", "White"}, S.ChamsColor) or 1, function(_, opt) S.ChamsColor = opt; saveConfig() end)
end, false)
