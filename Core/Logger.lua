local VH = _G.VoidHub
local Logger = {}

local Services = VH.Services
local State = VH.State

Logger.logCrash = function(context, err, stack)
    local timestamp = os.date("%Y-%m-%d %H:%M:%S")
    local crashHeader = string.format("==================== CRASH LOG [%s] ====================\nContext: %s\nError: %s\nTraceback:\n%s\n=================================================================\n\n", timestamp, tostring(context), tostring(err), tostring(stack or "N/A"))

    warn(string.format("[NexOs CRASH] [%s] Error: %s\nTraceback: %s", tostring(context), tostring(err), tostring(stack or "")))

    pcall(function()
        if writefile then
            local filename = "NexOs_crash.log"
            if isfile and isfile(filename) then
                if appendfile then
                    appendfile(filename, crashHeader)
                else
                    local cur = readfile(filename)
                    writefile(filename, cur .. crashHeader)
                end
            else
                writefile(filename, crashHeader)
            end
        end
    end)
end

local function appendLog(message, kind, timestamp, color)
    local key = kind.Value .. "_" .. message
    local history, index = State.consoleLogs, State.consoleLogsMap
    local entry = index[key]
    if entry then
        entry.count += 1
        if history[#history] ~= entry then
            local position = table.find(history, entry)
            if position then table.remove(history, position) end
            table.insert(history, entry)
        end
    else
        entry = {message = message, messageType = kind, count = 1}
        index[key] = entry
        table.insert(history, entry)
        if #history > 500 then
            local old = table.remove(history, 1)
            index[old.messageType.Value .. "_" .. old.message] = nil
        end
    end
    entry.timestamp = timestamp
    entry.color = color
    if State.activeConsoleFeed then State.activeConsoleFeed:AddEntry() end
end

Logger.logMessage = function(sender, text, color)
    appendLog(string.format("[%s]: %s", sender, text), Enum.MessageType.MessageOutput, os.date("%H:%M:%S"), color)
end

Logger.connectConsoleLogger = function()
    local service = game:GetService("LogService")
    pcall(function()
        for _, log in ipairs(service:GetLogHistory()) do
            local time = log.timestamp
            if time and time > 1e11 then time /= 1000 end
            appendLog(log.message, log.messageType, os.date("%H:%M:%S", time))
        end
    end)
    local con = service.MessageOut:Connect(function(message, kind)
        appendLog(message, kind, os.date("%H:%M:%S"))
    end)
    table.insert(State.S.Connections, con)
end

local lastChats = {}
local function isDuplicateChat(speaker, message)
    local t = tick(); local last = lastChats[speaker]
    if last and last.message == message and (t - last.time) < 0.2 then return true end
    lastChats[speaker] = {message = message, time = t}; return false
end

local function appendToChatLogFile(timestamp, speaker, message)
    pcall(function()
        if writefile and readfile then
            local filename = "utility_hub_chat_logs.txt"
            local logLine = string.format("[%s] [%s]: %s\n", timestamp, speaker, message)
            if isfile(filename) then
                if appendfile then appendfile(filename, logLine)
                else local current = readfile(filename); writefile(filename, current .. logLine) end
            else writefile(filename, logLine) end
        end
    end)
end

Logger.connectChatLogger = function()
    local chatService = game:GetService("TextChatService"); local useModern = false
    local S = State.S
    pcall(function() if chatService.ChatVersion == Enum.ChatVersion.TextChatService then useModern = true end end)

    if useModern then
        pcall(function()
            local modernCon = chatService.MessageReceived:Connect(function(msgObj)
                local speaker = "System"
                if msgObj.TextSource then
                    local p = Services.Players:GetPlayerByUserId(msgObj.TextSource.UserId)
                    if p then speaker = p.DisplayName else speaker = msgObj.TextSource.DisplayName or "System" end
                end
                local text = msgObj.Text
                if isDuplicateChat(speaker, text) then return end
                local timestamp = os.date("%H:%M:%S")
                local log = { Speaker = speaker, Message = text, Timestamp = timestamp, Color = Color3.fromRGB(200, 200, 200) }
                table.insert(S.ChatHistory, log)
                if #S.ChatHistory > 200 then table.remove(S.ChatHistory, 1) end
                if State.activeChatFeed then State.activeChatFeed:AddEntry() end
                appendToChatLogFile(timestamp, speaker, text)
                if S.ToastChatEnabled and speaker ~= Services.LP.DisplayName then
                    if VH.UI and VH.UI.showToast then VH.UI.showToast(speaker .. ": " .. text, State.currentThemeColor) end
                end
            end)
            table.insert(S.Connections, modernCon)
        end)
    else
        pcall(function()
            for _, p in ipairs(Services.Players:GetPlayers()) do
                S.ChatConnections[p] = p.Chatted:Connect(function(msg)
                    local speaker = p.DisplayName
                    if isDuplicateChat(speaker, msg) then return end
                    local timestamp = os.date("%H:%M:%S")
                    local log = { Speaker = speaker, Message = msg, Timestamp = timestamp, Color = Color3.fromRGB(200, 200, 200) }
                    table.insert(S.ChatHistory, log)
                    if #S.ChatHistory > 200 then table.remove(S.ChatHistory, 1) end
                    if State.activeChatFeed then State.activeChatFeed:AddEntry() end
                    appendToChatLogFile(timestamp, speaker, msg)
                    if S.ToastChatEnabled and p ~= Services.LP then
                        if VH.UI and VH.UI.showToast then VH.UI.showToast(speaker .. ": " .. msg, State.currentThemeColor) end
                    end
                end)
            end
            local playerAddedCon = Services.Players.PlayerAdded:Connect(function(p)
                S.ChatConnections[p] = p.Chatted:Connect(function(msg)
                    local speaker = p.DisplayName
                    if isDuplicateChat(speaker, msg) then return end
                    local timestamp = os.date("%H:%M:%S")
                    local log = { Speaker = speaker, Message = msg, Timestamp = timestamp, Color = Color3.fromRGB(200, 200, 200) }
                    table.insert(S.ChatHistory, log)
                    if #S.ChatHistory > 200 then table.remove(S.ChatHistory, 1) end
                    if State.activeChatFeed then State.activeChatFeed:AddEntry() end
                    appendToChatLogFile(timestamp, speaker, msg)
                    if S.ToastChatEnabled and p ~= Services.LP then
                        if VH.UI and VH.UI.showToast then VH.UI.showToast(speaker .. ": " .. msg, State.currentThemeColor) end
                    end
                end)
            end)
            table.insert(S.Connections, playerAddedCon)
        end)
    end
end

VH.Logger = Logger
return Logger
