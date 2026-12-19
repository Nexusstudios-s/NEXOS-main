local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local Utils = VH.Utils
local UI = VH.UI

local setupAutoReinject = Utils.setupAutoReinject
local TeleportService = Services.TeleportService

local LP = Services.LP

local notify = Utils.notify
local registerModule = UI.registerModule

local addButtonOption = UI.addButtonOption
local addInfoRowOption = UI.addInfoRowOption

local teleportToRandom = Utils.teleportToRandom
local teleportToLowestPop = Utils.teleportToLowestPop
local teleportToHighestPop = Utils.teleportToHighestPop

local serverStatsLabels = State.serverStatsLabels

registerModule("Misc", "Server Options", 720, 50, false, false, nil, function(drawer)
    UI.addSectionHeader(drawer, "Current server")
    local rRegion = addInfoRowOption(drawer, "Region Location", "Loading...")
    local rPing = addInfoRowOption(drawer, "Connection Ping", "--")
    local rPlayers = addInfoRowOption(drawer, "Player Count Status", "--")
    local rAge = addInfoRowOption(drawer, "Instance Uptime Age", "--")
    serverStatsLabels.region = rRegion.Label; serverStatsLabels.ping = rPing.Label; serverStatsLabels.players = rPlayers.Label; serverStatsLabels.age = rAge.Label
    addButtonOption(drawer, "Rejoin Instance", function()
        local hasValidJob = type(game.JobId) == "string" and game.JobId ~= ""
        if hasValidJob and Utils.teleportToPlaceInstance then
            Utils.teleportToPlaceInstance(game.PlaceId, game.JobId, {
                notifyText = "Rejoining server instance...",
                delaySeconds = 0.5
            })
        elseif Utils.teleportToPlace then
            Utils.teleportToPlace(game.PlaceId, {
                notifyText = "Rejoining server...",
                delaySeconds = 0.5
            })
        else
            notify("Rejoining server instance...", Color3.fromRGB(218, 170, 42))
            if VH.Config and VH.Config.saveTeleportSession then pcall(VH.Config.saveTeleportSession, "rejoin_fallback", true) end
            setupAutoReinject(true)
            task.delay(0.5, function()
                pcall(function()
                    if hasValidJob then
                        TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
                    else
                        TeleportService:Teleport(game.PlaceId, LP)
                    end
                end)
            end)
        end
    end)
    UI.addSectionHeader(drawer, "Switch server")
    addButtonOption(drawer, "Join Random Server", teleportToRandom)
    addButtonOption(drawer, "Join Lowest Population", teleportToLowestPop)
    addButtonOption(drawer, "Join Highest Population", teleportToHighestPop)
    addButtonOption(drawer, "Copy Server JobId", function()
        local write = setclipboard or writeclipboard or toclipboard
        if not write or not game.JobId or game.JobId == "" then
            notify("Server ID or clipboard unavailable", UI.PALETTE.TextMuted)
            return
        end
        local ok, result = pcall(write, game.JobId)
        if ok and result ~= false then
            notify("Server ID copied", Color3.fromRGB(50, 195, 75))
        else
            notify("Clipboard unavailable", UI.PALETTE.TextMuted)
        end
    end)
end, true, 310, 392)
