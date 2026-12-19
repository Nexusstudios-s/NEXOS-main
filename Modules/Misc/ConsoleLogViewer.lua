local VH = _G.VoidHub
local UI, State = VH.UI, VH.State
local types = Enum.MessageType

UI.registerModule("Misc", "Console Viewer", 720, 50, false, false, nil, function(drawer)
    local groups = {
        [types.MessageOutput] = {"", UI.PALETTE.TextPrimary, "info"},
        [types.MessageInfo] = {"[INFO] ", Color3.fromRGB(110, 194, 245), "info"},
        [types.MessageWarning] = {"[WARN] ", Color3.fromRGB(241, 195, 81), "warn"},
        [types.MessageError] = {"[ERROR] ", Color3.fromRGB(245, 100, 109), "error"}
    }
    local visible = {info = true, warn = true, error = true}
    local feed = UI.historyPanel(drawer, "activeConsoleFeed", function() return State.consoleLogs end, function(log)
        local group = groups[log.messageType]
        if group and visible[group[3]] then return group[1] .. log.message, log.color or group[2] end
    end, function()
        State.consoleLogs = {}
        State.consoleLogsMap = {}
    end, "Filter Console Logs", "Copy Filtered Logs", "Clear Console Log")
    UI.addSectionHeader(drawer, "Message types")
    local function option(label, key)
        UI.addToggleOption(drawer, label, true, function(value)
            visible[key] = value
            feed:Clear()
        end)
    end
    option("Show Prints & Info", "info")
    option("Show Warnings", "warn")
    option("Show Errors", "error")
end, true, 396, 470)
