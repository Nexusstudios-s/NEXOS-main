local VH = _G.VoidHub
local Services = VH.Services
local Utils = VH.Utils
local UI = VH.UI

local LP = Services.LP

local notify = Utils.notify
local registerModule = UI.registerModule

local issued = {}
local function removeIssued()
    for _, tool in ipairs(issued) do tool:Destroy() end
    table.clear(issued)
end
Utils.registerCleanup("BuildingTools", removeIssued)

registerModule("Player", "Give BTools", 160, 50, false, false, function()
    local backpack = LP:FindFirstChildOfClass("Backpack")
    if not backpack then
        notify("Inventory unavailable", Color3.fromRGB(218, 170, 42))
        return
    end
    removeIssued()
    for i = 1, 4 do
        local tool = Instance.new("HopperBin")
        table.insert(issued, tool)
        tool.BinType = i
        tool.Parent = backpack
    end
    notify("Building tools added", Color3.fromRGB(50, 195, 75))
end)
