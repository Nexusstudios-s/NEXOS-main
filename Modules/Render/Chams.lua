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
        highlight:Destroy()
    end
end

function VH.clearChams()
    for player in pairs(State.chamsByPlayer) do VH.releaseChams(player) end
    State.chamsActive = false
end
VH.Utils.registerCleanup("Chams", VH.clearChams)

local registerModule = UI.registerModule

local addDropdownOption = UI.addDropdownOption

local saveConfig = VH.Config.saveConfig

registerModule("Render", "Chams", 440, 50, true, S.Chams, function(v)
    S.Chams = v
    if not v then VH.clearChams() end
    saveConfig()
end, function(drawer)
    addDropdownOption(drawer, "Chams Color", {"Team Color", "Red", "Green", "Blue", "Yellow", "Cyan", "White"}, table.find({"Team Color", "Red", "Green", "Blue", "Yellow", "Cyan", "White"}, S.ChamsColor) or 1, function(_, opt) S.ChamsColor = opt; saveConfig() end)
end, false)
